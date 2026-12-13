#!/usr/bin/env bash
# 宿主侧只读同步：对部署克隆做 git fetch（不改工作区、不 pull）。
#
# 为什么不放在 builder 容器里：私钥不进容器；仓库在容器里是只读挂载，无法 fetch。
# builder 容器轮询 origin/<branch> 的引用变化，所以这里只更新 refs。
#
# 环境变量：
#   REPO_DIR                 部署克隆路径，默认 /srv/ai-learn
#   STATUS_DIR               同步时间戳目录，默认 $REPO_DIR/server/out/.sync
#   SYNC_SECONDS             同步间隔（秒），默认 120
#   AI_LEARN_SSH_KEY         只读 deploy key 路径，默认 /root/.ssh/ai-learn-deploy-key
#   AI_LEARN_KNOWN_HOSTS     known_hosts 路径，默认 /root/.ssh/ai-learn-known_hosts
#
# 用法：
#   sync-repo.sh          # 常驻循环（systemd 服务使用）
#   sync-repo.sh --once   # 只同步一次（排查/手工测试）
set -uo pipefail

REPO_DIR=${REPO_DIR:-/srv/ai-learn}
STATUS_DIR=${STATUS_DIR:-$REPO_DIR/server/out/.sync}
SYNC_SECONDS=${SYNC_SECONDS:-120}
SSH_KEY=${AI_LEARN_SSH_KEY:-/root/.ssh/ai-learn-deploy-key}
KNOWN_HOSTS=${AI_LEARN_KNOWN_HOSTS:-/root/.ssh/ai-learn-known_hosts}

log() { printf '[sync %s] %s\n' "$(date '+%F %T')" "$*"; }

if [[ ! -d "$REPO_DIR/.git" ]]; then
  log "✗ 部署克隆不存在：$REPO_DIR（先运行 server/deploy.sh）"
  exit 1
fi
mkdir -p "$STATUS_DIR"

if [[ -f "$SSH_KEY" ]]; then
  export GIT_SSH_COMMAND="ssh -i $SSH_KEY -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o UserKnownHostsFile=$KNOWN_HOSTS -o ConnectTimeout=15 -o ServerAliveInterval=15 -o BatchMode=yes"
else
  log "⚠ 找不到 deploy key：$SSH_KEY（仓库已存在，继续；换 key 后重启本服务）"
fi
export GIT_TERMINAL_PROMPT=0

fetch_once() {
  # 超时兜底：网络卡住时不让服务假活
  if timeout 180 git -C "$REPO_DIR" fetch --prune --quiet origin; then
    date +%s >"$STATUS_DIR/last_fetch_epoch.tmp"
    mv "$STATUS_DIR/last_fetch_epoch.tmp" "$STATUS_DIR/last_fetch_epoch"
    return 0
  fi
  log "✗ git fetch 失败（检查网络、deploy key 是否被移除、GitHub 可达性）"
  return 1
}

if [[ "${1:-}" == "--once" ]]; then
  fetch_once
  exit $?
fi

log "启动：仓库=$REPO_DIR 间隔=${SYNC_SECONDS}s"
while :; do
  fetch_once || true
  sleep "$SYNC_SECONDS"
done
