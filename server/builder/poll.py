#!/usr/bin/env python3
"""常驻构建守护。

轮询远端分支，有新提交就编译 content/ 下的正文，把 PDF 和状态发布到 OUT_DIR。
供 nginx 直接静态托管；不做鉴权（只在内网/Tailscale 里用）。

环境变量：
  REPO_URL      必填，git 地址（建议 ssh，配合只读 deploy key）
  BRANCHES      逗号分隔，默认 main
  POLL_SECONDS  轮询间隔，默认 300
  WORK_DIR      克隆目录，默认 /srv/work
  OUT_DIR       发布目录，默认 /srv/out
  TYPST_BIN     默认 typst
  FONT_PATHS    额外字体目录，冒号分隔

状态文件：OUT_DIR/status.json（每次循环覆盖），OUT_DIR/index.html（预览首页）
"""
import json
import os
import shutil
import subprocess
import sys
import time
import traceback
from datetime import datetime, timezone
from pathlib import Path

REPO_URL = os.environ.get("REPO_URL") or sys.exit("缺少环境变量 REPO_URL")
BRANCHES = [b.strip() for b in os.environ.get("BRANCHES", "main").split(",") if b.strip()]
POLL = int(os.environ.get("POLL_SECONDS", "300"))
WORK = Path(os.environ.get("WORK_DIR", "/srv/work"))
OUT = Path(os.environ.get("OUT_DIR", "/srv/out"))
TYPST = os.environ.get("TYPST_BIN", "typst")
FONT_PATHS = [p for p in os.environ.get("FONT_PATHS", "").split(":") if p]
STAMP = "%Y-%m-%d %H:%M:%S"

work_type = "clone"
state = {"last_run": None, "branches": {}}


def now() -> str:
    return datetime.now(timezone.utc).astimezone().strftime(STAMP)


def log(msg: str) -> None:
    print(f"[{now()}] {msg}", flush=True)


def run(cmd: list[str], cwd: Path | None = None, check: bool = True) -> subprocess.CompletedProcess:
    r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=900)
    if check and r.returncode != 0:
        raise RuntimeError(f"{' '.join(cmd)} 失败 (rc={r.returncode})\n{r.stdout}\n{r.stderr}")
    return r


def ensure_clone() -> None:
    if (WORK / ".git").exists():
        return
    WORK.parent.mkdir(parents=True, exist_ok=True)
    log(f"首次克隆 {REPO_URL}")
    run(["git", "clone", "--no-single-branch", "--depth", "1", REPO_URL, str(WORK)])


def fetch() -> None:
    if not (WORK / ".git").exists():
        ensure_clone()
    run(["git", "-C", str(WORK), "fetch", "--depth", "1", "origin", *BRANCHES])


def branch_sha(branch: str) -> str:
    r = run(["git", "-C", str(WORK), "rev-parse", f"refs/remotes/origin/{branch}"], check=False)
    return r.stdout.strip() if r.returncode == 0 else ""


def checkout(branch: str) -> None:
    run(["git", "-C", str(WORK), "checkout", "-f", "-B", f"build-{branch}",
         f"refs/remotes/origin/{branch}"])
    run(["git", "-C", str(WORK), "clean", "-fdx"])


def content_files() -> list[Path]:
    root = WORK / "content"
    if not root.is_dir():
        return []
    return sorted(p for p in root.rglob("*.typ") if not p.name.startswith("_"))


def build_branch(branch: str, sha: str) -> dict:
    dest = OUT / branch
    shutil.rmtree(dest, ignore_errors=True)
    dest.mkdir(parents=True, exist_ok=True)

    files = content_files()
    result = {
        "branch": branch, "commit": sha[:12], "built_at": now(),
        "ok": True, "error": None, "files": [],
    }
    if not files:
        result["ok"] = False
        result["error"] = "content/ 下没有正文"
        return result

    for f in files:
        rel = f.relative_to(WORK / "content")
        pdf = dest / rel.with_suffix(".pdf")
        pdf.parent.mkdir(parents=True, exist_ok=True)
        cmd = [TYPST, "compile", "--root", str(WORK)]
        for p in FONT_PATHS:
            cmd += ["--font-path", p]
        cmd += [str(f), str(pdf)]
        r = run(cmd, check=False)
        item = {"file": str(rel), "pdf": f"{branch}/{pdf.relative_to(dest).with_suffix('.pdf')}"}
        if r.returncode != 0:
            result["ok"] = False
            result["error"] = (result["error"] or "") + f"\n{rel}:\n{r.stderr.strip()[:2000]}"
            item["ok"] = False
            item["log"] = r.stderr.strip()[:2000]
        else:
            item["ok"] = True
            item["kb"] = pdf.stat().st_size // 1024
        result["files"].append(item)
    return result


def write_status() -> None:
    state["last_run"] = now()
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "status.json").write_text(
        json.dumps(state, ensure_ascii=False, indent=2), encoding="utf-8")
    rows = []
    for b, st in state["branches"].items():
        cls = "ok" if st.get("ok") else "bad"
        links = " ".join(
            f'<a href="{f["pdf"]}">{f["file"]}</a>' for f in st.get("files", []) if f.get("ok"))
        err = "" if st.get("ok") else f'<pre class="bad">{st.get("error") or ""}</pre>'
        rows.append(
            f'<tr class="{cls}"><td>{b}</td><td><code>{st.get("commit", "")}</code></td>'
            f'<td>{st.get("built_at", "")}</td><td>{links}</td></tr>'
            f'<tr><td colspan="4">{err}</td></tr>')
    html = f"""<!doctype html><html lang="zh"><meta charset="utf-8">
<title>AI 教材预览</title>
<style>
body{{font:15px/1.6 system-ui,sans-serif;margin:2rem;color:#222}}
table{{border-collapse:collapse}}td,th{{border:1px solid #ddd;padding:.4rem .8rem;text-align:left}}
tr.ok{{background:#f6fff2}}tr.bad{{background:#fff2f2}}
pre{{white-space:pre-wrap;font-size:12px;margin:.2rem 0}}
a{{color:#8c5e22}}
</style>
<h1>AI 教材预览</h1>
<p>最后构建：{state["last_run"]}（UTC 时间）</p>
<table><tr><th>分支</th><th>提交</th><th>构建时间</th><th>PDF</th></tr>
{''.join(rows)}
</table>
<p>机器可读状态：<a href="status.json">status.json</a></p>
</html>"""
    (OUT / "index.html").write_text(html, encoding="utf-8")


def cycle() -> None:
    fetch()
    for branch in BRANCHES:
        sha = branch_sha(branch)
        if not sha:
            log(f"分支不存在：{branch}")
            continue
        prev = state["branches"].get(branch, {}).get("commit")
        if prev == sha[:12]:
            continue
        log(f"{branch} 有新提交 {sha[:12]}，开始构建")
        try:
            checkout(branch)
            st = build_branch(branch, sha)
        except Exception as exc:  # noqa: BLE001
            st = {"branch": branch, "commit": sha[:12], "built_at": now(),
                  "ok": False, "error": f"{exc}", "files": []}
            log(f"{branch} 构建异常：{exc}")
        state["branches"][branch] = st
        log(f"{branch} → {'成功' if st['ok'] else '失败'}")
    write_status()


def main() -> None:
    log(f"启动：{REPO_URL} 分支={BRANCHES} 间隔={POLL}s 输出={OUT}")
    while True:
        try:
            cycle()
        except Exception:  # noqa: BLE001
            log("循环异常：\n" + traceback.format_exc())
        time.sleep(POLL)


if __name__ == "__main__":
    main()
