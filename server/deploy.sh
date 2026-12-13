#!/usr/bin/env bash
# AI 教材预览服务器：一次性部署 / 幂等重跑。
#
# 做的事（都已存在就复用，可安全重跑）：
#   1. 检查 Ubuntu/Debian，安装基础依赖（git/curl/gnupg/openssh-client）
#   2. 生成服务器本地只读 deploy key（/root/.ssh/ai-learn-deploy-key），打印公钥
#   3. 用 deploy key 把私有仓库 clone 到 /srv/ai-learn（已存在则跳过/更新）
#   4. 安装 docker + compose 插件（Docker 官方 apt 源）
#   5. 从 .env.example 生成 server/.env（不含任何密钥）
#   6. 安装宿主只读同步服务 ai-learn-sync.service（git fetch → refs）
#   7. 取镜像（CI 推到 ghcr 的 builder 镜像，拉不到才本地构建）并启动容器
#   8. 等首次构建，跑 healthcheck.sh，打印预览地址与 Tailscale 提示
#
# 用法（需要 root；全新服务器上唯一需要手动做的是把公钥加到 GitHub Deploy keys）：
#   # 方式一：把本文件 scp 到服务器后执行（REPO_URL 必须给，因为不在仓库里）
#   sudo REPO_URL=git@github.com:orange-ch-cya/AIforSelfEducation.git bash deploy.sh
#
#   # 方式二：仓库已 clone 到服务器后，在仓库里执行（REPO_URL 可省略）
#   sudo bash /srv/ai-learn/server/deploy.sh
#
# 可选环境变量：
#   REPO_URL        仓库 SSH 地址；省略时从脚本所在仓库的 origin 推断
#   DEPLOY_DIR      部署克隆路径，默认 /srv/ai-learn
#   DEPLOY_BRANCH   部署分支，默认 main
#   BUILD_WAIT_SECONDS  首次构建等待上限，默认 300
#   PULL_TIMEOUT        拉取 builder 镜像的超时秒数，默认 240
set -euo pipefail

REPO_URL=${REPO_URL:-${1:-}}
DEPLOY_DIR=${DEPLOY_DIR:-/srv/ai-learn}
DEPLOY_BRANCH=${DEPLOY_BRANCH:-main}
SSH_DIR=/root/.ssh
DEPLOY_KEY=$SSH_DIR/ai-learn-deploy-key
KNOWN_HOSTS=$SSH_DIR/ai-learn-known_hosts
SYNC_BIN=/usr/local/bin/ai-learn-sync-repo.sh
SYNC_UNIT=/etc/systemd/system/ai-learn-sync.service
BUILD_WAIT_SECONDS=${BUILD_WAIT_SECONDS:-300}
PULL_TIMEOUT=${PULL_TIMEOUT:-240}
SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
SERVER_DIR=$DEPLOY_DIR/server

if [[ -t 1 ]]; then
  C_GREEN=$'\033[1;32m' C_YELLOW=$'\033[1;33m' C_RED=$'\033[1;31m' C_RESET=$'\033[0m'
else
  C_GREEN='' C_YELLOW='' C_RED='' C_RESET=''
fi
log() { printf '\n%s==> %s%s\n' "$C_GREEN" "$*" "$C_RESET"; }
note() { printf '    %s\n' "$*"; }
warn() { printf '%s⚠ %s%s\n' "$C_YELLOW" "$*" "$C_RESET" >&2; }
die() {
  printf '\n%s✗ %s%s\n' "$C_RED" "$*" "$C_RESET" >&2
  exit 1
}
trap 'printf "\n%s✗ 部署中断：第 %s 行的命令失败：%s%s\n" "$C_RED" "$LINENO" "$BASH_COMMAND" "$C_RESET" >&2' ERR

# ---------------------------------------------------------------------------
# 0. 前置检查
# ---------------------------------------------------------------------------
preflight() {
  [[ ${EUID:-$(id -u)} -eq 0 ]] || die "需要 root 权限。请用：sudo REPO_URL=<仓库 SSH 地址> bash $0"
  [[ -r /etc/os-release ]] || die "只支持 Ubuntu/Debian：找不到 /etc/os-release"
  # shellcheck disable=SC1091
  . /etc/os-release
  case " ${ID:-} ${ID_LIKE:-} " in
    *" ubuntu "*) DOCKER_DISTRO=ubuntu ;;
    *" debian "*) DOCKER_DISTRO=debian ;;
    *) die "只支持 Ubuntu/Debian（当前 ID=${ID:-?} ID_LIKE=${ID_LIKE:-?}）" ;;
  esac
  CODENAME=${VERSION_CODENAME:-$(lsb_release -cs 2>/dev/null || true)}
  [[ -n "$CODENAME" ]] || die "无法确定发行版代号（VERSION_CODENAME），请手工设置后重试"
  command -v systemctl >/dev/null 2>&1 || die "需要 systemd（systemctl 不存在），本脚本不适用于容器内系统"
  note "系统：${PRETTY_NAME:-$ID}（docker 源：$DOCKER_DISTRO/$CODENAME）"
}

apt_get() {
  DEBIAN_FRONTEND=noninteractive apt-get -qq -y "$@"
}

# ---------------------------------------------------------------------------
# 1. 基础依赖
# ---------------------------------------------------------------------------
ensure_base_packages() {
  local missing=0
  for cmd in git curl gpg ssh-keygen ssh-keyscan dpkg timeout; do
    command -v "$cmd" >/dev/null 2>&1 || missing=1
  done
  if (( missing )); then
    log "安装基础依赖（git curl gnupg openssh-client ca-certificates）"
    apt_get update
    apt_get install ca-certificates curl gnupg git openssh-client
  fi
}

# ---------------------------------------------------------------------------
# 2. 只读 deploy key + github.com 指纹
# ---------------------------------------------------------------------------
ensure_deploy_key() {
  install -d -m 0700 "$SSH_DIR"
  if [[ -f "$DEPLOY_KEY" ]]; then
    chmod 600 "$DEPLOY_KEY" 2>/dev/null || true
    log "复用已有 deploy key：$DEPLOY_KEY"
  else
    log "生成服务器本地只读 deploy key（ed25519）：$DEPLOY_KEY"
    ssh-keygen -q -t ed25519 -N "" -C "ai-learn-builder@$(hostname)" -f "$DEPLOY_KEY"
    chmod 600 "$DEPLOY_KEY"
    chmod 644 "$DEPLOY_KEY.pub"
  fi
  if [[ ! -s "$KNOWN_HOSTS" ]]; then
    log "记录 github.com 主机指纹 → $KNOWN_HOSTS"
    ssh-keyscan -T 10 github.com >"$KNOWN_HOSTS" 2>/dev/null || true
    chmod 644 "$KNOWN_HOSTS"
  fi
  grep -q "github.com" "$KNOWN_HOSTS" 2>/dev/null ||
    die "无法获取 github.com 主机指纹（网络不通？），同步与 clone 都会失败，已中止"
}

print_deploy_key() {
  cat <<EOF

────────────────────────────────────────────────────────────
GitHub 只读 Deploy key（全新服务器只需配一次）
  1. 打开私有仓库 → Settings → Deploy keys → Add deploy key
  2. Title 填服务器主机名（如 $(hostname)），Key 粘贴下面这一行
  3. 不要勾 Allow write access（服务器只需要读）
  4. 仓库已在服务器 clone 过则可跳过；clone 报 Permission denied 时回来配它

$(cat "$DEPLOY_KEY.pub")
────────────────────────────────────────────────────────────
EOF
}

# ---------------------------------------------------------------------------
# 3. clone / 复用部署克隆
# ---------------------------------------------------------------------------
git_ssh() {
  export GIT_SSH_COMMAND="ssh -i $DEPLOY_KEY -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$KNOWN_HOSTS -o ConnectTimeout=15 -o BatchMode=yes"
  export GIT_TERMINAL_PROMPT=0
}

remote_url_from_script() {
  local root
  root=$(dirname "$SCRIPT_DIR")
  if [[ -d "$root/.git" ]]; then
    git -C "$root" remote get-url origin 2>/dev/null || true
  fi
  return 0
}

clone_repo() {
  git_ssh
  git clone --quiet --branch "$DEPLOY_BRANCH" "$REPO_URL" "$DEPLOY_DIR"
}

ensure_clone() {
  install -d -m 0755 "$(dirname "$DEPLOY_DIR")"
  if [[ -d "$DEPLOY_DIR/.git" ]]; then
    log "部署克隆已存在：$DEPLOY_DIR"
    return 0
  fi
  log "clone $REPO_URL → $DEPLOY_DIR（分支 $DEPLOY_BRANCH）"
  if clone_repo; then
    return 0
  fi
  warn "clone 失败。若报 Permission denied (publickey)，说明上面的 deploy key 还没加到 GitHub。"
  if [[ -t 0 ]]; then
    read -r -p "把公钥加到 GitHub Deploy keys 后按回车重试（Ctrl-C 放弃）：" _ || true
    # 失败可能留下半个目录，重试前清掉（DEPLOY_DIR 是固定常量，路径已核对）
    case "$DEPLOY_DIR" in
      /srv/*) [[ -d "$DEPLOY_DIR" && ! -d "$DEPLOY_DIR/.git" ]] && rm -rf "$DEPLOY_DIR" ;;
    esac
    clone_repo || die "clone 仍然失败，请检查：网络、deploy key、仓库地址"
  else
    die "clone 失败（无交互终端）。请先把公钥加到 GitHub Deploy keys，再重跑本脚本"
  fi
}

# 已部署过、而脚本是从仓库外拷来的：拉最新代码后用克隆里的脚本继续
maybe_update_and_reexec() {
  # 部署克隆存在就更新到 origin/<branch>：不管脚本是从仓库外拷来的，
  # 还是直接跑 /srv/ai-learn/server/deploy.sh（后者以前会漏掉 pull，导致 Dockerfile 等改动不生效）。
  if [[ -d "$DEPLOY_DIR/.git" ]]; then
    log "更新部署克隆到 origin/$DEPLOY_BRANCH"
    git_ssh
    if ! git -C "$DEPLOY_DIR" pull --ff-only --quiet origin "$DEPLOY_BRANCH"; then
      warn "git pull 失败（继续用现有代码部署）"
    fi
  fi
  # 换到克隆里的最新脚本再跑一遍；用环境变量防自我循环（第二次进来直接继续）。
  local repo_script="$DEPLOY_DIR/server/deploy.sh"
  if [[ -f "$repo_script" && "${AI_LEARN_DEPLOY_REEXEC:-0}" != "1" ]]; then
    log "改从部署克隆运行最新脚本：$repo_script"
    AI_LEARN_DEPLOY_REEXEC=1 exec bash "$repo_script" "$@"
  fi
}

# ---------------------------------------------------------------------------
# 4. docker + compose 插件
# ---------------------------------------------------------------------------
add_docker_repo() {
  install -d -m 0755 /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$DOCKER_DISTRO/gpg" -o /etc/apt/keyrings/docker.asc ||
    die "下载 Docker GPG key 失败（检查网络）"
  chmod a+r /etc/apt/keyrings/docker.asc
  printf 'deb [arch=%s signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/%s %s stable\n' \
    "$(dpkg --print-architecture)" "$DOCKER_DISTRO" "$CODENAME" >/etc/apt/sources.list.d/docker.list
}

ensure_docker() {
  local need=0
  command -v docker >/dev/null 2>&1 || need=1
  docker compose version >/dev/null 2>&1 || need=1
  if (( need )); then
    if command -v docker >/dev/null 2>&1; then
      log "已安装 docker 但缺少 compose 插件；先试发行版自带的 compose v2 包"
      apt_get update
      apt_get install docker-compose-v2 || true
    fi
    if ! docker compose version >/dev/null 2>&1; then
      log "安装 docker-ce + compose 插件（Docker 官方 apt 源）"
      add_docker_repo
      apt_get update
      apt_get install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin ||
        die "docker 安装失败。若已有发行版 docker（docker.io），先 apt-get remove -y docker.io docker-compose 再重跑"
    fi
  fi

  if ! docker info >/dev/null 2>&1; then
    log "启动 docker 服务"
    systemctl enable --now docker || die "docker 服务启动失败（systemctl status docker 查看）"
  fi
  local i
  for i in $(seq 1 30); do
    docker info >/dev/null 2>&1 && break
    sleep 1
  done
  docker info >/dev/null 2>&1 || die "docker daemon 未就绪（systemctl status docker 查看）"
  docker compose version >/dev/null 2>&1 || die "docker compose 插件不可用（docker compose version 失败）"
  note "docker $(docker version --format '{{.Server.Version}}' 2>/dev/null || echo '?')，compose 插件已就绪"
}

# ---------------------------------------------------------------------------
# 5. .env
# ---------------------------------------------------------------------------
ensure_env() {
  install -d -m 0755 "$SERVER_DIR/out"
  if [[ -f "$SERVER_DIR/.env" ]]; then
    chmod 600 "$SERVER_DIR/.env" 2>/dev/null || true
    log "复用已有 .env：$SERVER_DIR/.env"
  else
    cp "$SERVER_DIR/.env.example" "$SERVER_DIR/.env"
    chmod 600 "$SERVER_DIR/.env"
    log "已从 .env.example 生成 $SERVER_DIR/.env（不含任何密钥）"
  fi
  if grep -Eq '^PREVIEW_BIND=0\.0\.0\.0' "$SERVER_DIR/.env"; then
    warn "PREVIEW_BIND=0.0.0.0 会让预览站对所有网卡开放（没有鉴权）。建议改回 127.0.0.1 或 tailscale0 地址"
  fi
}

env_value() {
  local key=$1 default=$2 value=''
  if [[ -f "$SERVER_DIR/.env" ]]; then
    value=$(grep -E "^${key}=" "$SERVER_DIR/.env" | tail -1 | cut -d= -f2- || true)
  fi
  printf '%s' "${value:-$default}"
}

# ---------------------------------------------------------------------------
# 6. 宿主只读同步服务
# ---------------------------------------------------------------------------
install_sync_service() {
  log "安装宿主只读同步服务：$SYNC_UNIT"
  install -m 0755 "$SERVER_DIR/sync-repo.sh" "$SYNC_BIN"
  install -m 0644 "$SERVER_DIR/systemd/ai-learn-sync.service" "$SYNC_UNIT"
  systemctl daemon-reload
  systemctl enable ai-learn-sync.service >/dev/null 2>&1
  systemctl restart ai-learn-sync.service
  sleep 2
  if ! systemctl is-active --quiet ai-learn-sync.service; then
    warn "ai-learn-sync.service 未处于 active，排查：journalctl -u ai-learn-sync -n 50"
  fi
}

# ---------------------------------------------------------------------------
# 7. 容器
# ---------------------------------------------------------------------------
# 镜像里的 typst 是官方静态包，按 CPU 架构下载；compose 用这个变量做 build args。
TYPST_TARGET=${TYPST_TARGET:-}
detect_typst_target() {
  if [[ -n "$TYPST_TARGET" ]]; then
    note "typst target：$TYPST_TARGET（来自环境变量）"
    return
  fi
  local arch
  if command -v dpkg >/dev/null 2>&1; then
    arch=$(dpkg --print-architecture)
  else
    arch=$(uname -m)
  fi
  case "$arch" in
    amd64 | x86_64) TYPST_TARGET=x86_64-unknown-linux-musl ;;
    arm64 | aarch64) TYPST_TARGET=aarch64-unknown-linux-musl ;;
    *)
      warn "未识别架构 $arch，按 x86_64 下载 typst；构建失败时手工 export TYPST_TARGET=<arch>"
      TYPST_TARGET=x86_64-unknown-linux-musl
      ;;
  esac
  export TYPST_TARGET
  note "typst target：$TYPST_TARGET（架构 $arch）"
}

# 预览用的 nginx 来自 Docker Hub；国内网络常被屏蔽，回退镜像站再重命名。
# 回退地址可用 PREVIEW_IMAGE_MIRROR 覆盖（默认 m.daocloud.io）。
ensure_preview_image() {
  local img=nginx:1.27-alpine
  local mirror=${PREVIEW_IMAGE_MIRROR:-m.daocloud.io/docker.io/library/nginx:1.27-alpine}
  if docker image inspect "$img" >/dev/null 2>&1; then
    note "预览镜像已存在：$img"
    return 0
  fi
  log "拉取预览镜像：$img"
  if docker pull "$img"; then
    return 0
  fi
  warn "docker pull $img 失败（Docker Hub 不可达），改从镜像站拉取：$mirror"
  docker pull "$mirror" ||
    die "镜像站也拉不到 nginx。请在其他机器 docker save 后传到服务器，或设置 PREVIEW_IMAGE_MIRROR"
  docker tag "$mirror" "$img"
}

compose_up() {
  ensure_preview_image
  # builder 镜像在 CI 构建（见 .github/workflows/ci.yml 的 builder-image job）。
  # 先拉镜像：目标服务器直连 GitHub Releases 超时，本地构建大概率卡在 typst/字体下载。
  log "拉取 builder 镜像（最多 ${PULL_TIMEOUT}s）：docker compose pull builder"
  if (cd "$SERVER_DIR" && timeout "$PULL_TIMEOUT" docker compose pull builder); then
    log "启动容器：docker compose up -d"
    (cd "$SERVER_DIR" && docker compose up -d) ||
      die "docker compose 启动失败（看上方输出）。修好后重跑本脚本即可，可安全重跑"
    return 0
  fi
  warn "拉取镜像失败（ghcr.io 不可达、或包的可见性不是 public），回退本地构建"
  log "构建并启动容器：docker compose up -d --build"
  (cd "$SERVER_DIR" && docker compose up -d --build) ||
    die "docker compose 启动失败（看上方输出）。修好后重跑本脚本即可，可安全重跑"
}

wait_for_first_build() {
  log "等待首次构建完成（最多 ${BUILD_WAIT_SECONDS}s）"
  local waited=0 status="$SERVER_DIR/out/status.json"
  while (( waited < BUILD_WAIT_SECONDS )); do
    if [[ -s "$status" ]] && grep -q '"updated_epoch"' "$status"; then
      note "构建状态已生成：$status"
      return 0
    fi
    sleep 3
    waited=$((waited + 3))
    if (( waited % 30 == 0 )); then
      note "仍在构建中…（另开终端：cd $SERVER_DIR && docker compose logs -f builder）"
    fi
  done
  warn "等待超时：${BUILD_WAIT_SECONDS}s 内没有看到 status.json"
  return 1
}

print_summary() {
  local bind port ts_ip
  bind=$(env_value PREVIEW_BIND 127.0.0.1)
  port=$(env_value PREVIEW_PORT 8081)
  ts_ip=$(tailscale ip -4 2>/dev/null | head -1 || true)
  cat <<EOF

${C_GREEN}部署完成${C_RESET}
  预览（本机）:  http://127.0.0.1:${port}/
  状态文件:      curl -s http://127.0.0.1:${port}/status.json
  健康检查:      sudo bash $SERVER_DIR/healthcheck.sh
  构建日志:      cd $SERVER_DIR && docker compose logs -f builder
  同步日志:      journalctl -u ai-learn-sync -f

  只绑回环（PREVIEW_BIND=${bind}）。两种 Tailscale 访问方式：
    方案 A（推荐）: sudo tailscale serve --bg ${port}   # tailnet 内访问 https://<主机>.<tailnet>.ts.net/
    方案 B:        在 server/.env 设 PREVIEW_BIND=${ts_ip:-<tailscale0 的 100.x 地址>}，然后
                   cd $SERVER_DIR && docker compose up -d

  更新代码: cd $DEPLOY_DIR && sudo git pull && sudo bash server/deploy.sh
  注意：预览站没有登录鉴权，不要映射到公网。
EOF
}

# ---------------------------------------------------------------------------
# 主流程
# ---------------------------------------------------------------------------
main() {
  log "AI 教材预览服务器部署（可安全重跑）"
  preflight
  ensure_base_packages
  if [[ -z "$REPO_URL" ]]; then
    REPO_URL=$(remote_url_from_script)
  fi
  [[ -n "$REPO_URL" ]] ||
    die "缺少仓库地址。请用：sudo REPO_URL=git@github.com:orange-ch-cya/AIforSelfEducation.git bash $0"
  note "仓库：$REPO_URL（分支 $DEPLOY_BRANCH）"
  case "$REPO_URL" in
    https://*)
      warn "REPO_URL 是 HTTPS 地址：服务器用只读 SSH deploy key，HTTPS 会要求账号密码而失败；建议用 git@github.com:... 形式"
      ;;
  esac
  ensure_deploy_key
  print_deploy_key
  ensure_clone
  maybe_update_and_reexec "$@"
  ensure_docker
  ensure_env
  detect_typst_target
  install_sync_service
  compose_up
  if wait_for_first_build; then
    bash "$SERVER_DIR/healthcheck.sh" || die "健康检查未通过（见上方输出）。修复后重跑本脚本即可，可安全重跑"
  fi
  print_summary
}

# 只作为脚本执行时跑主流程；被 source 时只提供函数，便于本地测试
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
