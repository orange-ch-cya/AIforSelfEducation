#!/usr/bin/env python3
"""仓库不变量检查（纯标准库，CI 与本地共用）。

用法：python3 tools/ci_check.py

只查「仓库结构」这一类机器能判的硬不变量，不查内容质量（那是 tools/qa.py 的活）。
四组检查，输出 ✓/✗ 清单，任一失败 exit 1：

  1. 必需文件存在
     README.md CONTRIBUTING.md AGENTS.md FRAMEWORK.md LICENSE CODEOWNERS
     sources/registry.jsonl
     （LICENSE 允许 LICENSE/LICENSE.md/LICENSE.txt；CODEOWNERS 允许 GitHub 认的
       CODEOWNERS/.github/CODEOWNERS/docs/CODEOWNERS）
  2. 禁用路径没有被 git 跟踪
     vendor/（本地二进制）、output/（构建产物）、server/.env、server/ssh/
  3. sources/registry.jsonl 每行 JSON 合法；带 snapshot 的条目 sha256 对得上
  4. content/**/*.typ 里的 #include / #import 相对路径都能找到文件

失败时只报问题，不自动修；CI 里跑这个就是为了在合并前挡住这些低级错误。
"""
from __future__ import annotations

import hashlib
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

REQUIRED = [
    "README.md",
    "CONTRIBUTING.md",
    "AGENTS.md",
    "FRAMEWORK.md",
    "LICENSE",
    "CODEOWNERS",
    "sources/registry.jsonl",
]
LICENSE_CANDIDATES = ("LICENSE", "LICENSE.md", "LICENSE.txt")
CODEOWNERS_CANDIDATES = ("CODEOWNERS", ".github/CODEOWNERS", "docs/CODEOWNERS")

# (路径前缀, 为什么禁用)；以 / 结尾按目录前缀匹配，否则精确匹配该文件本身
FORBIDDEN_TRACKED = (
    ("vendor/", "本地二进制由 tools/install.sh 获取，不入库"),
    ("output/", "构建产物不入库"),
    ("server/.env", "服务器环境变量不入库（只提交 .env.example）"),
    ("server/ssh/", "服务器私钥/凭证不入库"),
)

IMPORT_LINE = re.compile(r'#\s*(include|import)\s*\(?\s*"([^"]+)"')
SHA256_RE = re.compile(r"^[0-9a-f]{64}$")
SRC_ID_RE = re.compile(r"^src-\d{4}$")

failures: list[str] = []


def good(msg: str) -> None:
    print(f"  ✓ {msg}")


def bad(msg: str) -> None:
    failures.append(msg)
    print(f"  ✗ {msg}")


def warn(msg: str) -> None:
    print(f"  ⚠ {msg}")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def first_existing(candidates: tuple[str, ...]) -> str | None:
    for rel in candidates:
        if (ROOT / rel).is_file():
            return rel
    return None


# ---------------------------------------------------------------------------
# 1. 必需文件
# ---------------------------------------------------------------------------
def check_required_files() -> None:
    print("[1/4] 必需文件")
    for rel in REQUIRED:
        label = rel
        if rel == "LICENSE":
            found = first_existing(LICENSE_CANDIDATES)
            if found is None:
                bad("LICENSE 缺失（LICENSE / LICENSE.md / LICENSE.txt 都不存在）")
                continue
            label = found
        elif rel == "CODEOWNERS":
            found = first_existing(CODEOWNERS_CANDIDATES)
            if found is None:
                bad("CODEOWNERS 缺失（CODEOWNERS / .github/CODEOWNERS / docs/CODEOWNERS 都不存在）")
                continue
            label = found
        path = ROOT / label
        if not path.is_file():
            bad(f"{label} 缺失")
        elif path.stat().st_size == 0:
            bad(f"{label} 是空文件")
        else:
            good(label)


# ---------------------------------------------------------------------------
# 2. 禁用路径未被跟踪
# ---------------------------------------------------------------------------
def check_forbidden_tracked() -> None:
    print("[2/4] 禁用路径未被 git 跟踪")
    try:
        proc = subprocess.run(
            ["git", "-C", str(ROOT), "ls-files", "-z"],
            capture_output=True,
            text=True,
            check=True,
        )
    except (OSError, subprocess.CalledProcessError) as exc:
        err = getattr(exc, "stderr", "") or str(exc)
        bad(f"无法读取 git 索引（{err.strip()[:200]}）；本检查必须在 git checkout 里跑")
        return

    tracked = [p for p in proc.stdout.split("\0") if p]
    hits: list[str] = []
    for path in tracked:
        for prefix, why in FORBIDDEN_TRACKED:
            if prefix.endswith("/"):
                matched = path.startswith(prefix)
            else:
                matched = path == prefix or path.startswith(prefix + "/")
            if matched:
                hits.append(f"{path}（{why}）")
    if hits:
        for hit in hits:
            bad(f"被跟踪的禁用路径：{hit}")
        bad("从索引移除：git rm --cached <路径>；本地文件保留，靠 .gitignore 挡住")
    else:
        good(f"git 跟踪的 {len(tracked)} 个文件中无 vendor/、output/、server/.env、server/ssh/")


# ---------------------------------------------------------------------------
# 3. registry.jsonl 与快照 sha256
# ---------------------------------------------------------------------------
def check_registry() -> None:
    print("[3/4] sources/registry.jsonl 与快照")
    path = ROOT / "sources" / "registry.jsonl"
    if not path.is_file():
        bad("sources/registry.jsonl 不存在")
        return
    try:
        text = path.read_text(encoding="utf-8")
    except OSError as exc:
        bad(f"sources/registry.jsonl 读取失败：{exc}")
        return

    lines = [(no, line) for no, line in enumerate(text.splitlines(), 1) if line.strip()]
    if not lines:
        bad("sources/registry.jsonl 为空；G1 要求至少 15 条登记")
        return

    before = len(failures)
    sources_root = (ROOT / "sources").resolve()
    ids: dict[str, int] = {}
    checked_snapshots = 0
    url_only = 0

    for lineno, line in lines:
        where = f"registry.jsonl:{lineno}"
        try:
            row = json.loads(line)
        except json.JSONDecodeError as exc:
            bad(f"{where}: JSON 非法（第 {exc.colno} 列：{exc.msg}）")
            continue
        if not isinstance(row, dict):
            bad(f"{where}: 顶层必须是 JSON 对象")
            continue

        rid = row.get("id")
        if not rid:
            bad(f"{where}: 缺 id")
        else:
            rid = str(rid)
            if rid in ids:
                bad(f"{where}: id 重复 {rid!r}（首次出现在第 {ids[rid]} 行）")
            else:
                ids[rid] = lineno
            if not SRC_ID_RE.match(rid):
                bad(f"{where}: id 格式应为 src-NNNN，实为 {rid!r}")

        for field in ("title", "url", "fetched_at", "sha256", "kind"):
            if not row.get(field):
                bad(f"{where}: 缺字段 {field}")

        digest = row.get("sha256")
        digest = str(digest) if digest else ""
        if digest and not SHA256_RE.match(digest):
            bad(f"{where}: sha256 应为 64 位小写十六进制")

        snapshot = row.get("snapshot")
        if not snapshot:
            url_only += 1
            continue
        snapshot_path = (sources_root / str(snapshot)).resolve()
        try:
            snapshot_path.relative_to(sources_root)
        except ValueError:
            bad(f"{where}: snapshot 越出 sources/：{snapshot!r}")
            continue
        if not snapshot_path.is_file():
            bad(f"{where}: 快照不存在 sources/{snapshot}")
            continue
        if not digest:
            continue
        actual = sha256_file(snapshot_path)
        if actual != digest:
            bad(
                f"{where}: 快照 sha256 不匹配 sources/{snapshot}"
                f"（期望 {digest[:12]}…，实际 {actual[:12]}…）"
            )
        else:
            checked_snapshots += 1

    if url_only:
        warn(f"{url_only} 条只有 URL 没有 snapshot，本次跳过快照校验")

    if len(failures) == before:
        extra = f"，{checked_snapshots} 个快照 sha256 通过" if checked_snapshots else ""
        good(f"{len(lines)} 条登记 / {len(ids)} 个 id 全部合法{extra}")


# ---------------------------------------------------------------------------
# 4. content 里的 include/import 相对路径
# ---------------------------------------------------------------------------
def check_content_imports() -> None:
    print("[4/4] content/**/*.typ 的 include/import 相对路径")
    content = ROOT / "content"
    typ_files = sorted(content.rglob("*.typ")) if content.is_dir() else []
    if not typ_files:
        good("content/ 下暂无 .typ，跳过（该目录允许为空，正文进度由 qa.py 管）")
        return

    before = len(failures)
    total = 0
    for path in typ_files:
        rel = path.relative_to(ROOT)
        try:
            src = path.read_text(encoding="utf-8")
        except OSError as exc:
            bad(f"{rel}: 读取失败（{exc}）")
            continue
        for match in IMPORT_LINE.finditer(src):
            kind, target = match.group(1), match.group(2)
            if target.startswith("@"):  # Typst 包，如 @preview/cetz:0.3.1
                continue
            total += 1
            if not (path.parent / target).resolve().exists():
                bad(f"{rel}: #{kind} \"{target}\" 指向的文件不存在")

    if len(failures) == before:
        good(f"{len(typ_files)} 个 .typ 文件里的 {total} 个 include/import 路径均可解析")


def main() -> int:
    print("== 仓库不变量检查（tools/ci_check.py）==\n")
    check_required_files()
    print()
    check_forbidden_tracked()
    print()
    check_registry()
    print()
    check_content_imports()
    print()

    if failures:
        print(f"✗ {len(failures)} 个问题，ci_check 失败（exit 1）")
        return 1
    print("✓ 全部通过")
    return 0


if __name__ == "__main__":
    sys.exit(main())
