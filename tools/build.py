#!/usr/bin/env python3
"""编译 content/ 下所有正文（跳过下划线开头的文件，如 _smoke）。

用法：
  python3 tools/build.py                # 用 vendor/typst，没有则用 PATH 里的 typst
  python3 tools/build.py --typst /usr/bin/typst
  python3 tools/build.py --png          # 顺带出 PNG，方便看版式
"""
import argparse
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
DEFAULT_OUT = ROOT / "output"


def find_typst(explicit: str | None) -> Path:
    if explicit:
        p = Path(explicit)
        if not p.exists():
            sys.exit(f"typst 不存在：{p}")
        return p
    vendor = ROOT / "vendor" / "typst"
    if vendor.exists():
        return vendor
    p = shutil.which("typst")
    if p:
        return Path(p)
    sys.exit("找不到 typst。运行 tools/install.sh，或用 --typst 指定路径。")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--typst", help="typst 可执行文件路径")
    ap.add_argument("--out", default=str(DEFAULT_OUT))
    ap.add_argument("--png", action="store_true", help="同时渲染 PNG")
    ap.add_argument("--include-drafts", action="store_true",
                    help="连 _ 开头的草稿一起编译（如 _smoke.typ）")
    args = ap.parse_args()

    typst = find_typst(args.typst)
    out = Path(args.out)
    files = sorted(
        p for p in CONTENT.rglob("*.typ")
        if args.include_drafts or not p.name.startswith("_")
    )
    if not files:
        print("content/ 下没有正文（下划线开头的文件不计入）。")
        return 0

    failed = 0
    for f in files:
        rel = f.relative_to(CONTENT)
        pdf = out / rel.with_suffix(".pdf")
        pdf.parent.mkdir(parents=True, exist_ok=True)
        t0 = time.time()
        r = subprocess.run(
            [str(typst), "compile", "--root", str(ROOT), str(f), str(pdf)],
            capture_output=True, text=True,
        )
        if r.returncode != 0:
            failed += 1
            print(f"✗ {rel}\n{r.stderr.strip()}")
            continue
        note = ""
        if r.stderr.strip():
            note = f"  ({len(r.stderr.strip().splitlines())} 条 warning)"
        print(f"✓ {rel} → {pdf.relative_to(ROOT)} "
              f"({pdf.stat().st_size // 1024} KB, {time.time() - t0:.1f}s){note}")

        if args.png:
            png = pdf.with_suffix(".png")
            subprocess.run(
                [str(typst), "compile", "--root", str(ROOT), "--format", "png",
                 "--ppi", "120", str(f), str(png.with_name(png.stem + "-{p}.png"))],
                capture_output=True,
            )

    total = len(files)
    print(f"\n{total - failed}/{total} 通过")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
