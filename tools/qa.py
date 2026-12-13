#!/usr/bin/env python3
"""内容检查。只查机器能判的，不替代人审。

用法：python3 tools/qa.py [--strict]

规则：
  1. 每篇正文必须有 `#show: renjiao-book` 和 `#chapter-opener`
  2. 不许出现占位词（TODO/FIXME/待补/待定…）
  3. 不许写绝对路径引用素材
  4. `--strict` 下，正文过短（<500 字）也算错
"""
import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"

PLACEHOLDERS = re.compile(r"\b(TODO|FIXME|TBD|XXX)\b|待补|待定|占位|placeholder", re.I)
ABS_PATH = re.compile(r'(image|include)\(\s*"/(?:home|Users|tmp)')

errors: list[str] = []
warnings: list[str] = []


def fail(msg: str) -> None:
    errors.append(msg)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--strict", action="store_true")
    args = ap.parse_args()

    files = sorted(p for p in CONTENT.rglob("*.typ") if not p.name.startswith("_"))
    if not files:
        print("content/ 下没有正文，qa 无内容可查。")
        return 0

    total_chars = 0
    for f in files:
        rel = f.relative_to(ROOT)
        src = f.read_text(encoding="utf-8")
        total_chars += len(src)

        if "#show: renjiao-book" not in src:
            fail(f"{rel}: 缺少 `#show: renjiao-book.with(...)` 套版")
        if "#chapter-opener" not in src:
            fail(f"{rel}: 缺少 `#chapter-opener`")

        for m in PLACEHOLDERS.finditer(src):
            line = src.count("\n", 0, m.start()) + 1
            fail(f"{rel}:{line}: 占位词 `{m.group(0)}`")

        for m in ABS_PATH.finditer(src):
            line = src.count("\n", 0, m.start()) + 1
            fail(f"{rel}:{line}: 素材用了绝对路径，应为相对 `assets/`")

        n = len(re.sub(r"\s", "", src))
        if n < 500:
            (fail if args.strict else warnings.append)(
                f"{rel}: 正文只有 {n} 字，可能还没写完")

    print(f"检查 {len(files)} 篇，共 {total_chars} 字符")
    for w in warnings:
        print(f"⚠ {w}")
    for e in errors:
        print(f"✗ {e}")
    if errors:
        print(f"\n{len(errors)} 个错误")
        return 1
    print("✓ 通过" + (f"（{len(warnings)} 条提醒）" if warnings else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
