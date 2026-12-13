#!/usr/bin/env bash
# 准备本地工具链：Typst 0.15.1 + 中文字体。可重复执行（已就绪则跳过）。
#
# 用法：bash tools/install.sh [--force]
#   --force   重新下载 typst（字体始终按 sha256 校验，坏了才补）
#
# 做法：
#   - typst：按 uname -m 选官方 release，下载后先校验 sha256 再装到 vendor/typst；
#   - 字体两步：① Noto CJK 必须系统已有（本脚本不用 sudo，缺了给安装提示）；
#               ② 霞鹜文楷下载到 ~/.local/share/fonts 并 fc-cache。
# 仓库不提交 vendor/ 和字体，新机器 / CI 跑一遍这个脚本即可。
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TYPST_VERSION="0.15.1"
FONT_DIR="${HOME}/.local/share/fonts"
FONT_FILE="${FONT_DIR}/LXGWWenKai-Regular.ttf"
FONT_URL="https://raw.githubusercontent.com/lxgw/LxgwWenKai/v1.530/fonts/TTF/LXGWWenKai-Regular.ttf"
# 官方 release 资产 / raw 文件的 sha256（2026-12 核对；与 GitHub API 的 digest 一致）
FONT_SHA256="2d73eea94ad808999d90c0000c239a84a33b09d4bc6ab6c5b8bbf1eda8a7fc8b"

FORCE=0
for arg in "$@"; do
  case "$arg" in
    --force) FORCE=1 ;;
    -h|--help) echo "用法：bash tools/install.sh [--force]"; exit 0 ;;
    *) echo "✗ 未知参数：$arg（用法：bash tools/install.sh [--force]）" >&2; exit 2 ;;
  esac
done

mktemp_dir=""
cleanup() {
  if [[ -n "$mktemp_dir" && -d "$mktemp_dir" ]]; then
    rm -rf "$mktemp_dir"
  fi
}
trap cleanup EXIT

say() { printf '%s\n' "$*"; }
die() { printf '✗ %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "缺少命令：$1"; }

sha256_of() {
  local out
  if command -v sha256sum >/dev/null 2>&1; then
    out="$(sha256sum -- "$1")"
  else
    out="$(shasum -a 256 -- "$1")"
  fi
  printf '%s\n' "${out%% *}"
}

# ---------------------------------------------------------------------------
# 1. Typst 单文件二进制：按平台选官方 release，先校验 sha256 再安装
# ---------------------------------------------------------------------------
case "$(uname -s)-$(uname -m)" in
  Linux-x86_64)
    TARGET="x86_64-unknown-linux-musl"
    TYPST_SHA256="a6d077d0a95eed5a2eba715b2dae06be954f624ccbf85758a03f389ded33118c"
    ;;
  Linux-aarch64)
    TARGET="aarch64-unknown-linux-musl"
    TYPST_SHA256="5aa8d74a3d906e60ea12a66ac2f37f8eef1b14cbad7182a745e393a10c23dcee"
    ;;
  *)
    die "只自动支持 Linux x86_64/aarch64（当前 $(uname -s)-$(uname -m)）；其他平台请装 typst-cli ${TYPST_VERSION} 并放在 PATH 里"
    ;;
esac

typst_version_ok() {
  [[ -x "$ROOT/vendor/typst" ]] || return 1
  local line
  line="$("$ROOT/vendor/typst" --version 2>/dev/null | head -n 1)" || return 1
  [[ "$line" == "typst ${TYPST_VERSION}"* ]]
}

if typst_version_ok && [[ "$FORCE" -eq 0 ]]; then
  say "✓ typst 已就绪：$("$ROOT/vendor/typst" --version | head -n 1)"
else
  need curl
  need tar
  need xz
  mkdir -p "$ROOT/vendor"
  mktemp_dir="$(mktemp -d "${TMPDIR:-/tmp}/typst-install.XXXXXX")"
  url="https://github.com/typst/typst/releases/download/v${TYPST_VERSION}/typst-${TARGET}.tar.xz"
  say "→ 下载 typst v${TYPST_VERSION}（${TARGET}）..."
  curl -fL --retry 3 --connect-timeout 15 -o "$mktemp_dir/typst.tar.xz" "$url" \
    || die "下载失败：$url"
  actual="$(sha256_of "$mktemp_dir/typst.tar.xz")"
  if [[ "$actual" != "$TYPST_SHA256" ]]; then
    die "typst 包 sha256 不匹配（期望 ${TYPST_SHA256}，实际 ${actual}）；下载源可能不对或版本被改"
  fi
  say "✓ sha256 校验通过"
  tar -xJf "$mktemp_dir/typst.tar.xz" -C "$mktemp_dir"
  [[ -x "$mktemp_dir/typst-${TARGET}/typst" ]] || die "解压后没找到 typst-${TARGET}/typst"
  install -m 755 "$mktemp_dir/typst-${TARGET}/typst" "$ROOT/vendor/typst"
  rm -rf "$mktemp_dir"
  mktemp_dir=""
  say "✓ $("$ROOT/vendor/typst" --version | head -n 1) → vendor/typst"
fi

# ---------------------------------------------------------------------------
# 2. 中文字体，两步走
# ---------------------------------------------------------------------------
# 2a. Noto CJK：走系统包（CI 用 apt），本脚本不要求 sudo
if command -v fc-list >/dev/null 2>&1; then
  if fc-list :lang=zh 2>/dev/null | grep -qi 'Noto Serif CJK SC'; then
    say "✓ 系统已有 Noto Serif CJK SC"
  else
    say "⚠ 缺 Noto CJK 字体（模板 f-serif 用 Noto Serif CJK SC）。请先装系统包，本脚本不用 sudo："
    say "    Debian/Ubuntu: sudo apt install fonts-noto-cjk"
    say "    Fedora:        sudo dnf install google-noto-serif-cjk-fonts google-noto-sans-cjk-fonts"
    say "    Arch:          sudo pacman -S noto-fonts-cjk"
    die "装完 Noto CJK 后重新跑本脚本"
  fi
else
  say "⚠ 没有 fc-list/fontconfig，无法校验 Noto CJK；Typst 会直接扫描字体目录，继续。"
fi

# 2b. 霞鹜文楷：下载到用户字体目录 ~/.local/share/fonts（CI 缓存这一层）
font_version_ok() {
  [[ -f "$FONT_FILE" ]] || return 1
  [[ "$(sha256_of "$FONT_FILE")" == "$FONT_SHA256" ]]
}

if font_version_ok; then
  say "✓ 霞鹜文楷已存在且 sha256 校验通过"
else
  need curl
  mkdir -p "$FONT_DIR"
  if [[ -f "$FONT_FILE" ]]; then
    say "⚠ 已有霞鹜文楷但 sha256 不匹配，重新下载"
  fi
  say "→ 下载霞鹜文楷 v1.530（约 25 MB）..."
  tmp_font="$(mktemp "${FONT_DIR}/.LXGWWenKai.XXXXXX")"
  if ! curl -fL --retry 3 --connect-timeout 15 -o "$tmp_font" "$FONT_URL"; then
    rm -f "$tmp_font"
    die "下载失败：$FONT_URL"
  fi
  actual="$(sha256_of "$tmp_font")"
  if [[ "$actual" != "$FONT_SHA256" ]]; then
    rm -f "$tmp_font"
    die "霞鹜文楷 sha256 不匹配（期望 ${FONT_SHA256}，实际 ${actual}）"
  fi
  mv -f "$tmp_font" "$FONT_FILE"
  say "✓ 霞鹜文楷已装到 ${FONT_FILE}（sha256 校验通过）"
fi

if command -v fc-cache >/dev/null 2>&1; then
  fc-cache -f >/dev/null 2>&1 || say "⚠ fc-cache 刷新失败，Typst 仍会直接扫描字体目录"
else
  say "⚠ 没有 fc-cache，跳过字体缓存刷新（Typst 直接扫描字体目录）"
fi

# 2c. 让 Typst 自己确认能看到楷体（模板用家族名「霞鶩文楷」）
if "$ROOT/vendor/typst" fonts 2>/dev/null | grep -qE '霞鶩文楷|LXGW WenKai'; then
  say "✓ Typst 已能识别霞鹜文楷"
else
  say "⚠ Typst 字体列表里没看到霞鹜文楷；跑一次 build 看是否 fallback（模板里家族名是「霞鶩文楷」）"
fi

say ""
say "完成。下一步：python3 tools/build.py --include-drafts 看样张，或 python3 tools/build.py 编译正式正文。"
