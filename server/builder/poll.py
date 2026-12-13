#!/usr/bin/env python3
"""常驻构建守护：只读仓库 + 快照构建 + 原子发布。

服务器上的部署克隆 /srv/ai-learn 以**只读**方式挂载为 /srv/repo；git fetch 由宿主
的 systemd 服务 ai-learn-sync.service 完成。本程序只轮询 origin/<branch> 的引用
变化，检测到新提交后用 `git archive` 导出快照，在隔离目录里跑 tools/qa.py 与
tools/build.py，**成功之后**才把产物原子替换到预览目录；失败保留上一版成功产物。

环境变量：
  REPO_DIR       只读仓库路径，默认 /srv/repo
  OUT_DIR        发布目录（nginx 根），默认 /srv/out
  BRANCHES       轮询分支，逗号分隔，默认 main
  POLL_SECONDS   轮询间隔（秒），默认 30
  TYPST_BIN      可选，传给 tools/build.py --typst（容器内通常不需要）
  QA_TIMEOUT     QA 超时（秒），默认 300
  BUILD_TIMEOUT  构建超时（秒），默认 1800

产物：
  OUT_DIR/status.json      构建状态（healthcheck.sh 与首页都读它）
  OUT_DIR/index.html       分支概览页
  OUT_DIR/<branch>/...     构建产物（PDF 镜像 content/ 目录结构）
  OUT_DIR/.prev/<branch>/  上一版成功产物（回滚用）

用法：
  python3 poll.py                  # 常驻轮询
  python3 poll.py --once           # 只跑一轮（测试 / 手动触发）
  python3 poll.py --once --force   # 忽略提交基线，强制重建当前分支
"""

from __future__ import annotations

import argparse
import fcntl
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import time
import traceback
from contextlib import contextmanager
from datetime import datetime
from pathlib import Path
from urllib.parse import quote

PY = sys.executable
SHA_RE = re.compile(r"^[0-9a-f]{7,64}$")
PAGE_RE = re.compile(rb"/Type\s*/Page\b(?!s)")


def log(message: str) -> None:
    print(message, flush=True)


def _int_env(name: str, default: int) -> int:
    raw = os.environ.get(name, "").strip()
    if not raw:
        return default
    try:
        value = int(raw)
    except ValueError:
        log(f"⚠ 环境变量 {name}={raw!r} 不是整数，改用默认值 {default}")
        return default
    return value if value > 0 else default


REPO = Path(os.environ.get("REPO_DIR", "/srv/repo"))
OUT = Path(os.environ.get("OUT_DIR", "/srv/out"))
BRANCHES = [b.strip() for b in os.environ.get("BRANCHES", "main").split(",") if b.strip()]
POLL_SECONDS = _int_env("POLL_SECONDS", 30)
TYPST_BIN = os.environ.get("TYPST_BIN", "").strip()
QA_TIMEOUT = _int_env("QA_TIMEOUT", 300)
BUILD_TIMEOUT = _int_env("BUILD_TIMEOUT", 1800)

STATE_FILE = OUT / "status.json"
SYNC_EPOCH_FILE = OUT / ".sync" / "last_fetch_epoch"

STATE: dict = {}
warned_missing: set[str] = set()


class BuildError(Exception):
    """单次构建失败：保留上一版成功产物。"""


class FatalError(Exception):
    """环境级故障（仓库不可用等）：本轮不构建。"""


# ---------------------------------------------------------------------------
# 小工具
# ---------------------------------------------------------------------------
def now() -> datetime:
    return datetime.now().astimezone()


def iso(stamp: datetime) -> str:
    return stamp.isoformat(timespec="seconds")


def fmt_epoch(epoch: int | None) -> str | None:
    if not epoch:
        return None
    return iso(datetime.fromtimestamp(epoch).astimezone())


def tail(text: str | None, limit: int = 4000) -> str:
    """截断长输出，保留头尾，便于在 status.json / 日志里诊断。"""
    text = (text or "").strip()
    if not text:
        return "（无输出）"
    if len(text) <= limit:
        return text
    half = limit // 2
    return text[:half] + "\n…（已截断）…\n" + text[-half:]


def indent(text: str, prefix: str = "    ") -> str:
    return "\n".join(prefix + line for line in text.splitlines())


def atomic_write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_name(f".{path.name}.tmp")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def remove_path(path: Path) -> None:
    if not (path.exists() or path.is_symlink()):
        return
    if path.is_dir() and not path.is_symlink():
        shutil.rmtree(path)
    else:
        path.unlink()


def run_cmd(cmd: list[str], *, cwd: Path | None = None, timeout: int = 300):
    env = dict(os.environ)
    env.setdefault("PYTHONIOENCODING", "utf-8")
    try:
        return subprocess.run(
            [str(part) for part in cmd],
            cwd=cwd,
            env=env,
            capture_output=True,
            text=True,
            encoding="utf-8",
            errors="replace",
            timeout=timeout,
        )
    except subprocess.TimeoutExpired:
        raise BuildError(f"命令超时（{timeout}s）：{' '.join(str(p) for p in cmd)}")


def git(*args: str, timeout: int = 120):
    return run_cmd(["git", "-C", str(REPO), *args], timeout=timeout)


# ---------------------------------------------------------------------------
# 状态文件
# ---------------------------------------------------------------------------
def read_sync_epoch() -> int | None:
    try:
        value = int(SYNC_EPOCH_FILE.read_text(encoding="utf-8").strip())
    except (OSError, ValueError):
        return None
    return value if value > 0 else None


def load_state() -> dict:
    state = {
        "updated_at": None,
        "updated_epoch": None,
        "last_sync": {"at": None, "epoch": None},
        "branches": {},
    }
    try:
        data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
    except FileNotFoundError:
        return state
    except (OSError, ValueError) as exc:
        log(f"⚠ 读取 {STATE_FILE} 失败，按空状态继续：{exc}")
        return state
    if not isinstance(data, dict):
        return state
    branches = data.get("branches")
    if isinstance(branches, dict):
        state["branches"] = {
            str(name): value for name, value in branches.items() if isinstance(value, dict)
        }
    for key in ("updated_at", "updated_epoch"):
        if key in data:
            state[key] = data[key]
    sync = data.get("last_sync")
    if isinstance(sync, dict):
        state["last_sync"] = {"at": sync.get("at"), "epoch": sync.get("epoch")}
    return state


def render_index(state: dict) -> str:
    rows: list[str] = []
    for branch, entry in sorted(state["branches"].items()):
        ok = bool(entry.get("ok"))
        badge = "✅ 成功" if ok else "❌ 失败"
        badge_class = "ok" if ok else "bad"
        commit = html.escape(str(entry.get("commit_short") or "—"))
        built_at = html.escape(str(entry.get("built_at") or "—"))
        pages = entry.get("pages")
        pages_text = "—" if pages is None else str(pages)
        files = entry.get("files") or []
        links = "<br>".join(
            f'<a href="{html.escape(quote(str(item.get("pdf", "")), safe="/"))}">'
            f'{html.escape(str(item.get("file", "")))}</a>'
            f'（{item.get("pages") if item.get("pages") is not None else "?"} 页）'
            for item in files
        ) or "—"
        last = entry.get("last_success") or {}
        if last.get("commit_short"):
            last_pages = last.get("pages")
            last_text = (
                f'{html.escape(str(last.get("commit_short")))}'
                f'（{html.escape(str(last.get("built_at") or ""))}'
                f'，{last_pages if last_pages is not None else "?"} 页）'
            )
        else:
            last_text = "—"
        note = ""
        if entry.get("note"):
            note += f'<div class="note">{html.escape(str(entry["note"]))}</div>'
        if entry.get("error"):
            note += f'<pre class="err">{html.escape(str(entry["error"]))}</pre>'
        rows.append(
            "<tr>"
            f'<td><b>{html.escape(branch)}</b><div class="muted">commit {commit}</div></td>'
            f'<td class="{badge_class}">{badge}</td>'
            f"<td>{pages_text}</td>"
            f"<td>{built_at}</td>"
            f"<td>{links}{note}</td>"
            f"<td>{last_text}</td>"
            "</tr>"
        )
    if not rows:
        rows.append('<tr><td colspan="6" class="muted">还没有构建记录（等待第一次构建）。</td></tr>')

    sync = state.get("last_sync") or {}
    sync_text = html.escape(str(sync.get("at") or "—"))
    updated_text = html.escape(str(state.get("updated_at") or "—"))
    head = """<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>AI 教材预览</title>
<style>
body{font-family:-apple-system,"Segoe UI","Noto Sans CJK SC",sans-serif;margin:2rem;color:#1f2328;line-height:1.5}
h1{font-size:1.4rem;margin:0 0 .5rem}
.muted{color:#57606a;font-size:.85rem}
table{border-collapse:collapse;width:100%;margin-top:1.2rem}
th,td{border:1px solid #d0d7de;padding:.5rem .6rem;vertical-align:top;text-align:left;font-size:.9rem}
th{background:#f6f8fa}
.ok{color:#1a7f37;font-weight:600}
.bad{color:#cf222e;font-weight:600}
.note{margin-top:.4rem;color:#57606a;font-size:.8rem}
pre.err{white-space:pre-wrap;background:#fff5f5;border:1px solid #ffcecb;padding:.5rem;margin-top:.5rem;font-size:.78rem;max-height:18rem;overflow:auto}
a{color:#0969da}
</style>
</head>
<body>
"""
    return (
        head
        + "<h1>AI 教材预览</h1>\n"
        + f'<p class="muted">最后检查：{updated_text} ｜ 仓库同步：{sync_text} ｜ '
        + f'分支：{html.escape(", ".join(BRANCHES))}</p>\n'
        + "<table>\n<thead><tr><th>分支 / commit</th><th>状态</th><th>页数</th>"
        + "<th>构建时间</th><th>正文 PDF</th><th>上一成功版本</th></tr></thead>\n<tbody>\n"
        + "\n".join(rows)
        + "\n</tbody></table>\n"
        + '<p class="muted">构建失败时自动保留上一版成功产物；回滚见 server/README.md。</p>\n'
        + "</body></html>\n"
    )


def write_status(state: dict) -> None:
    stamp = now()
    state["updated_at"] = iso(stamp)
    state["updated_epoch"] = int(stamp.timestamp())
    sync_epoch = read_sync_epoch()
    state["last_sync"] = {"epoch": sync_epoch, "at": fmt_epoch(sync_epoch)}
    state_text = json.dumps(state, ensure_ascii=False, indent=2) + "\n"
    atomic_write(STATE_FILE, state_text)
    atomic_write(OUT / "index.html", render_index(state))


# ---------------------------------------------------------------------------
# 构建
# ---------------------------------------------------------------------------
def resolve_ref(branch: str) -> str | None:
    for ref in (f"refs/remotes/origin/{branch}", f"refs/heads/{branch}"):
        result = git("rev-parse", "--verify", "--quiet", ref)
        if result.returncode == 0:
            sha = result.stdout.strip()
            if SHA_RE.match(sha):
                return sha
    return None


def ensure_repo() -> None:
    result = git("rev-parse", "--git-dir")
    if result.returncode != 0:
        raise FatalError(
            f"仓库不可用：{REPO}\n{tail(result.stdout + result.stderr)}\n"
            "检查宿主是否已 clone 到 /srv/ai-learn 并只读挂载到容器（见 server/README.md）。"
        )


def snapshot(sha: str, workdir: Path) -> Path:
    """用 git archive 导出该提交的干净快照（不依赖工作区、不需要写权限）。"""
    workdir.mkdir(parents=True, exist_ok=True)
    tar_path = workdir / "src.tar"
    archive = run_cmd(
        ["git", "-C", str(REPO), "archive", "--format=tar", "-o", str(tar_path), sha],
        timeout=300,
    )
    if archive.returncode != 0:
        raise BuildError(
            f"git archive 导出快照失败（{sha[:12]}）：\n{tail(archive.stdout + archive.stderr)}"
        )
    src = workdir / "src"
    src.mkdir()
    try:
        with tarfile.open(tar_path) as tar:
            try:
                tar.extractall(src, filter="data")  # Python 3.12+
            except TypeError:  # 老版本 Python 没有 filter 参数
                tar.extractall(src)
    except (OSError, tarfile.TarError) as exc:
        raise BuildError(f"解包快照失败：{exc}")
    finally:
        tar_path.unlink(missing_ok=True)
    return src


def content_files(src: Path) -> list[Path]:
    content = src / "content"
    if not content.is_dir():
        return []
    return sorted(p for p in content.rglob("*.typ") if not p.name.startswith("_"))


def pdf_pages(path: Path) -> int | None:
    try:
        data = path.read_bytes()
    except OSError:
        return None
    pages = len(PAGE_RE.findall(data))
    return pages or None


def collect_pdfs(staging: Path, branch: str) -> tuple[list[dict], int | None]:
    files: list[dict] = []
    pages_total = 0
    pages_unknown = False
    for pdf in sorted(staging.rglob("*.pdf")):
        pages = pdf_pages(pdf)
        rel = pdf.relative_to(staging)
        files.append(
            {
                "file": rel.with_suffix(".typ").as_posix(),
                "pdf": f"{branch}/{rel.as_posix()}",
                "pages": pages,
                "kb": round(pdf.stat().st_size / 1024, 1),
            }
        )
        if pages is None:
            pages_unknown = True
        else:
            pages_total += pages
    return files, (None if pages_unknown else pages_total)


def build_snapshot(branch: str, sha: str) -> dict:
    """在隔离目录里完成 QA + 构建，返回结果；成功时把暂存目录留在结果里。"""
    started = time.time()
    workdir = OUT / ".work" / f"{branch}-{sha[:12]}-{os.getpid()}"
    staging = OUT / ".staging" / f"{branch}-{sha[:12]}-{os.getpid()}"
    result: dict = {
        "ok": False,
        "pages": None,
        "files": [],
        "note": None,
        "error": None,
        "duration_s": 0.0,
        "_staging": None,
    }
    try:
        src = snapshot(sha, workdir)
        files = content_files(src)
        if not files:
            staging.mkdir(parents=True, exist_ok=True)
            result.update(
                ok=True,
                pages=0,
                files=[],
                note="content/ 下没有正文（下划线草稿不计入），发布空预览",
                _staging=str(staging),
            )
            return result

        # qa.py 的「构建产物」规则要求 output/ 下已有 PDF，所以先构建、再 QA；
        # 全部通过才把 output/ 移进暂存目录（发布前仍可整体丢弃）。
        out_dir = src / "output"
        cmd = [PY, "tools/build.py", "--out", str(out_dir)]
        if TYPST_BIN:
            cmd += ["--typst", TYPST_BIN]
        build = run_cmd(cmd, cwd=src, timeout=BUILD_TIMEOUT)
        qa = run_cmd([PY, "tools/qa.py"], cwd=src, timeout=QA_TIMEOUT)
        if build.returncode != 0 or qa.returncode != 0:
            problems: list[str] = []
            if build.returncode != 0:
                problems.append(
                    f"构建未通过（退出码 {build.returncode}）：\n{tail(build.stdout + build.stderr)}"
                )
            if qa.returncode != 0:
                problems.append(
                    f"QA 未通过（退出码 {qa.returncode}）：\n{tail(qa.stdout + qa.stderr)}"
                )
            raise BuildError("\n\n".join(problems))

        pdfs, pages = collect_pdfs(out_dir, branch)
        if not pdfs:
            raise BuildError(f"构建没有产出 PDF（content/ 下有 {len(files)} 篇正文）")
        staging.parent.mkdir(parents=True, exist_ok=True)
        os.replace(out_dir, staging)
        result.update(ok=True, pages=pages, files=pdfs, _staging=str(staging))
        return result
    except BuildError as exc:
        result["error"] = str(exc)
        return result
    except Exception as exc:  # 未预料的错误也不能让主循环挂掉
        result["error"] = f"构建异常：{exc}\n{traceback.format_exc(limit=4)}"
        return result
    finally:
        result["duration_s"] = round(time.time() - started, 1)
        shutil.rmtree(workdir, ignore_errors=True)
        if not result["ok"]:
            shutil.rmtree(staging, ignore_errors=True)


def publish(branch: str, staging: Path) -> None:
    """原子替换：旧产物先移到 .prev/<branch>，再把暂存目录 rename 成正式目录。"""
    target = OUT / branch
    prev = OUT / ".prev" / branch
    prev.parent.mkdir(parents=True, exist_ok=True)
    moved_prev = False
    if target.exists() or target.is_symlink():
        remove_path(prev)
        os.replace(target, prev)  # 同一文件系统内重命名，瞬时完成
        moved_prev = True
    try:
        os.replace(staging, target)
    except OSError:
        if moved_prev and prev.exists() and not target.exists():
            os.replace(prev, target)  # 尽力恢复上一版
        raise


def update_state(branch: str, sha: str, result: dict) -> None:
    stamp = now()
    epoch = int(stamp.timestamp())
    entry = {
        "commit": sha,
        "commit_short": sha[:12],
        "built_at": iso(stamp),
        "built_epoch": epoch,
        "ok": bool(result["ok"]),
        "pages": result.get("pages"),
        "files": result.get("files") or [],
        "note": result.get("note"),
        "error": result.get("error"),
        "duration_s": result.get("duration_s"),
    }
    previous = STATE["branches"].get(branch) or {}
    previous_success = previous.get("last_success")
    if entry["ok"]:
        entry["last_success"] = {
            "commit": sha,
            "commit_short": sha[:12],
            "built_at": entry["built_at"],
            "built_epoch": epoch,
            "pages": entry["pages"],
        }
    elif previous_success:
        entry["last_success"] = previous_success
    STATE["branches"][branch] = entry


def build_and_publish(branch: str, sha: str, previous_commit: str | None) -> bool:
    baseline = previous_commit[:12] if previous_commit else "无"
    log(f"[{branch}] 发现新提交 {sha[:12]}（基线 {baseline}），开始构建")
    result = build_snapshot(branch, sha)
    staging_raw = result.pop("_staging", None)
    staging = Path(staging_raw) if staging_raw else None

    if result["ok"] and staging is not None:
        try:
            publish(branch, staging)
        except OSError as exc:
            result["ok"] = False
            result["error"] = f"发布失败（原子替换出错）：{exc}"
        else:
            log(f"[{branch}] 已发布 → {OUT / branch}/")
    elif result["ok"]:
        result["ok"] = False
        result["error"] = "内部错误：构建成功但没有暂存目录"

    if not result["ok"]:
        if staging is not None:
            remove_path(staging)
        last = (STATE["branches"].get(branch) or {}).get("last_success") or {}
        last_short = last.get("commit_short") or "无"
        error_text = str(result.get("error") or "未知错误")
        log(f"[{branch}] 构建失败，保留上一版成功产物（{last_short}）：{error_text.splitlines()[0]}")
        log(indent(error_text))
    elif result.get("note"):
        log(f"[{branch}] {result['note']}")
    else:
        log(
            f"[{branch}] 构建成功：{len(result.get('files') or [])} 篇 / "
            f"{result.get('pages')} 页，用时 {result.get('duration_s')}s"
        )

    update_state(branch, sha, result)
    write_status(STATE)
    return bool(result["ok"])


def run_cycle(force: bool, verbose: bool) -> bool:
    ensure_repo()
    failures = 0
    attempted = 0
    for branch in BRANCHES:
        sha = resolve_ref(branch)
        if sha is None:
            failures += 1
            if branch not in warned_missing:
                warned_missing.add(branch)
                log(f"[{branch}] 找不到引用 refs/remotes/origin/{branch}（宿主同步是否正常？）")
            elif verbose:
                log(f"[{branch}] 仍然找不到引用，跳过")
            continue
        warned_missing.discard(branch)

        previous_commit = (STATE["branches"].get(branch) or {}).get("commit")
        if sha == previous_commit and not force:
            if verbose:
                log(f"[{branch}] 无变化（{sha[:12]}），跳过")
            continue
        attempted += 1
        if not build_and_publish(branch, sha, previous_commit):
            failures += 1

    write_status(STATE)  # 心跳 + 刷新仓库同步时间
    if verbose:
        log(f"完成：检查 {len(BRANCHES)} 个分支，构建 {attempted} 次，失败 {failures} 次")
    return failures == 0


# ---------------------------------------------------------------------------
# 主循环
# ---------------------------------------------------------------------------
@contextmanager
def build_lock():
    """同一 OUT_DIR 只允许一个构建在跑（防止 exec 手动触发与主循环打架）。"""
    OUT.mkdir(parents=True, exist_ok=True)
    lock_path = OUT / ".lock"
    with open(lock_path, "w", encoding="utf-8") as handle:
        try:
            fcntl.flock(handle, fcntl.LOCK_EX)
        except OSError as exc:
            raise FatalError(f"无法获取构建锁 {lock_path}：{exc}")
        try:
            yield
        finally:
            fcntl.flock(handle, fcntl.LOCK_UN)


def cleanup_temp() -> None:
    """清掉上次异常退出留下的暂存目录（持有锁时调用，安全）。"""
    for name in (".staging", ".work"):
        path = OUT / name
        if path.exists():
            shutil.rmtree(path, ignore_errors=True)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="AI 教材预览构建守护（只读仓库模式）")
    parser.add_argument("--once", action="store_true", help="只检查/构建一轮后退出（测试、手动触发）")
    parser.add_argument("--force", action="store_true", help="忽略提交基线，强制重建当前分支")
    args = parser.parse_args(argv)

    global STATE
    try:
        OUT.mkdir(parents=True, exist_ok=True)
    except OSError as exc:
        print(f"✗ 无法创建发布目录 {OUT}：{exc}", file=sys.stderr)
        return 2

    STATE = load_state()
    log(
        f"构建守护启动：仓库={REPO} 输出={OUT} "
        f"分支={','.join(BRANCHES) or '(空)'} 轮询={POLL_SECONDS}s"
    )
    log(f"只读模式：{REPO} 由宿主同步服务更新，本进程不执行 git fetch/clone")

    fatal = False
    with build_lock():
        cleanup_temp()
        try:
            ok = run_cycle(force=args.force, verbose=args.once)
        except FatalError as exc:
            fatal = True
            ok = False
            log(f"✗ {exc}")
        except Exception:
            ok = False
            log("✗ 本轮异常：\n" + traceback.format_exc())

    if args.once:
        return 2 if fatal else (0 if ok else 1)

    try:
        while True:
            time.sleep(POLL_SECONDS)
            with build_lock():
                try:
                    run_cycle(force=False, verbose=False)
                except FatalError as exc:
                    log(f"✗ {exc}")
                except Exception:
                    log("✗ 本轮异常：\n" + traceback.format_exc())
    except KeyboardInterrupt:
        log("收到中断，构建守护退出")
        return 0


if __name__ == "__main__":
    sys.exit(main())
