#!/usr/bin/env bash
# 一次性准备本地工具：Typst + 中文字体。已存在则跳过。
# 用法：bash tools/install.sh [--force]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TYPST_VERSION=0.15.1
FONT_DIR="${HOME}/.local/share/fonts"

need() { command -v "$1" >/dev/null 2>&1 || { echo "缺少命令：$1"; exit 1; }; }
need curl
need tar

# 1. Typst 单文件二进制
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)  TARGET=x86_64-unknown-linux-musl ;;
  Linux-aarch64) TARGET=aarch64-unknown-linux-musl ;;
  *) echo "只自动支持 Linux x86_64/aarch64，其他平台请自行安装 typst-cli ${TYPST_VERSION}"; exit 1 ;;
esac

if [[ -x "$ROOT/vendor/typst" && "${1:-}" != "--force" ]]; then
  echo "✓ typst 已存在：$($ROOT/vendor/typst --version)"
else
  mkdir -p "$ROOT/vendor"
  url="https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/typst-${TARGET}.tar.xz"
  echo "→ 下载 typst v${TYPST_VERSION} ..."
  curl -fsSL -o /tmp/typst.tar.xz "$url"
  tar -xJf /tmp/typst.tar.xz -C /tmp
  install -m755 "/tmp/typst-${TARGET}/typst" "$ROOT/vendor/typst"
  rm -rf /tmp/typst.tar.xz "/tmp/typst-${TARGET}"
  echo "✓ $($ROOT/vendor/typst --version)"
fi

# 2. 中文字体：思源/Noto 走系统包；霞鹜文楷下标准版（与 CI、服务器一致）
if fc-list :lang=zh 2>/dev/null | grep -qi "Noto Serif CJK SC"; then
  echo "✓ 系统已有 Noto Serif CJK SC"
else
  echo "⚠ 缺 Noto CJK 字体，请先装系统包，例如："
  echo "    Debian/Ubuntu: sudo apt install fonts-noto-cjk"
  echo "    Fedora:        sudo dnf install google-noto-serif-cjk-fonts google-noto-sans-cjk-fonts"
  echo "    Arch:          sudo pacman -S noto-fonts-cjk"
  echo "  装完重新跑本脚本。"
  exit 1
fi

if fc-list :lang=zh family 2>/dev/null | sed 's/,.*//' | grep -Fxq "LXGW WenKai"; then
  echo "✓ 已有霞鹜文楷"
else
  mkdir -p "$FONT_DIR"
  echo "→ 下载霞鹜文楷 v1.530（约 25 MB）..."
  curl -fsSL -o "$FONT_DIR/LXGWWenKai-Regular.ttf" \
    https://raw.githubusercontent.com/lxgw/LxgwWenKai/v1.530/fonts/TTF/LXGWWenKai-Regular.ttf
  fc-cache -f >/dev/null 2>&1 || true
  echo "✓ 已装到 $FONT_DIR"
fi

echo "完成。跑 python3 tools/build.py --include-drafts 试试。"
