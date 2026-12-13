#!/usr/bin/env bash
# 健康检查：容器 / 预览 HTTP / 最近构建 / 仓库同步。
#
# 用法（服务器上，一般用 root 或 docker 组用户）：
#   sudo bash /srv/ai-learn/server/healthcheck.sh
# 退出码：0 全部通过；1 有检查失败。可以直接挂 cron 做监控：
#   */10 * * * * root bash /srv/ai-learn/server/healthcheck.sh >/var/log/ai-learn-health.log 2>&1 || logger -t ai-learn-health "healthcheck failed"
#
# 环境变量（默认值即可；也可写进 server/.env，本脚本会读取）：
#   PREVIEW_BIND / PREVIEW_PORT  预览监听地址/端口，默认 127.0.0.1 / 8080
#   MAX_BUILD_AGE   构建状态最大允许年龄（秒），默认 1800；0=跳过
#   MAX_SYNC_AGE    仓库同步最大允许年龄（秒），默认 900；0=跳过
#   CHECK_BUILD_OK  最近一次构建必须成功？默认 1；0=跳过
set -uo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
cd "$SCRIPT_DIR"

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

PREVIEW_BIND=${PREVIEW_BIND:-127.0.0.1}
PREVIEW_PORT=${PREVIEW_PORT:-8080}
[[ "$PREVIEW_BIND" == "0.0.0.0" ]] && PREVIEW_BIND=127.0.0.1
OUT_DIR=${OUT_DIR:-$SCRIPT_DIR/out}
MAX_BUILD_AGE=${MAX_BUILD_AGE:-1800}
MAX_SYNC_AGE=${MAX_SYNC_AGE:-900}
CHECK_BUILD_OK=${CHECK_BUILD_OK:-1}

FAILS=0
pass() { printf '✓ %s\n' "$*"; }
fail() { printf '✗ %s\n' "$*"; FAILS=$((FAILS + 1)); }
skip() { printf -- '- %s\n' "$*"; }

http_code() {
  curl -s -o /dev/null -w '%{http_code}' --max-time 5 "$1" 2>/dev/null || true
}

# ---------------------------------------------------------------------------
# 1. docker / compose
# ---------------------------------------------------------------------------
check_docker() {
  command -v docker >/dev/null 2>&1 || {
    fail "docker：未安装"
    return 1
  }
  docker info >/dev/null 2>&1 || {
    fail "docker：daemon 未就绪（systemctl status docker）"
    return 1
  }
  docker compose version >/dev/null 2>&1 || {
    fail "docker compose 插件：不可用"
    return 1
  }
  pass "docker：daemon 与 compose 插件可用"
  return 0
}

check_service() {
  local svc=$1 cid status health
  cid=$(docker compose ps -q "$svc" 2>/dev/null || true)
  if [[ -z "$cid" ]]; then
    fail "容器 $svc：未运行（cd $SCRIPT_DIR && docker compose up -d）"
    return
  fi
  status=$(docker inspect -f '{{.State.Status}}' "$cid" 2>/dev/null || echo unknown)
  health=$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$cid" 2>/dev/null || echo unknown)
  if [[ "$status" != "running" ]]; then
    fail "容器 $svc：状态 $status（docker compose logs --tail 50 $svc）"
  elif [[ "$health" != "healthy" && "$health" != "none" ]]; then
    fail "容器 $svc：running 但 health=$health（docker compose logs --tail 50 $svc）"
  else
    pass "容器 $svc：running，health=$health"
  fi
}

# ---------------------------------------------------------------------------
# 2. 预览 HTTP
# ---------------------------------------------------------------------------
check_http() {
  if ! command -v curl >/dev/null 2>&1; then
    fail "预览 HTTP：缺少 curl，无法检查（apt-get install -y curl）"
    return
  fi
  local base="http://${PREVIEW_BIND}:${PREVIEW_PORT}" code
  code=$(http_code "$base/")
  if [[ "$code" == "200" ]]; then
    pass "预览：$base/ → 200"
  else
    fail "预览：$base/ → ${code:-无响应}（检查 PREVIEW_BIND/PREVIEW_PORT、nginx 容器、docker compose ps）"
  fi
  code=$(http_code "$base/status.json")
  if [[ "$code" == "200" ]]; then
    pass "状态文件：$base/status.json → 200"
  else
    fail "状态文件：$base/status.json → ${code:-无响应}"
  fi
}

# ---------------------------------------------------------------------------
# 3. 最近构建
# ---------------------------------------------------------------------------
check_build() {
  local status="$OUT_DIR/status.json" now mtime age
  if [[ ! -s "$status" ]]; then
    fail "构建状态：找不到 $status（builder 还没完成第一次构建？docker compose logs builder）"
    return
  fi
  now=$(date +%s)
  mtime=$(stat -c %Y "$status" 2>/dev/null || echo 0)
  age=$((now - mtime))
  if (( MAX_BUILD_AGE > 0 )) && (( age > MAX_BUILD_AGE )); then
    fail "构建状态：${age}s 未更新（超过 ${MAX_BUILD_AGE}s，builder 轮询卡死？docker compose logs --tail 80 builder）"
  else
    pass "构建状态：${age}s 前更新（阈值 ${MAX_BUILD_AGE}s）"
  fi

  if [[ "$CHECK_BUILD_OK" != "1" ]]; then
    skip "最近构建结果：CHECK_BUILD_OK=0，跳过"
    return
  fi
  if grep -q '"ok": false' "$status" 2>/dev/null; then
    fail "最近构建：存在失败分支（看 $status 的 error 字段，或 docker compose logs builder --tail 80）"
  elif grep -q '"ok": true' "$status" 2>/dev/null; then
    pass "最近构建：所有分支成功"
  else
    fail "最近构建：status.json 里没有 ok 字段（格式异常？）"
  fi
}

# ---------------------------------------------------------------------------
# 4. 仓库同步（宿主 systemd 服务 + 时间戳）
# ---------------------------------------------------------------------------
check_sync_service() {
  if ! command -v systemctl >/dev/null 2>&1; then
    skip "同步服务：无 systemd，跳过"
    return
  fi
  if systemctl is-active --quiet ai-learn-sync.service; then
    pass "同步服务：ai-learn-sync active"
  else
    fail "同步服务：ai-learn-sync 未运行（systemctl status ai-learn-sync；journalctl -u ai-learn-sync -n 50）"
  fi
}

check_sync_freshness() {
  if (( MAX_SYNC_AGE <= 0 )); then
    skip "仓库同步时间：MAX_SYNC_AGE=0，跳过"
    return
  fi
  local epoch_file="$OUT_DIR/.sync/last_fetch_epoch" epoch age
  epoch=$(cat "$epoch_file" 2>/dev/null || true)
  if [[ ! "$epoch" =~ ^[0-9]+$ ]]; then
    fail "仓库同步：没有 $epoch_file（ai-learn-sync 还没成功 fetch 过）"
    return
  fi
  age=$(($(date +%s) - epoch))
  if (( age > MAX_SYNC_AGE )); then
    fail "仓库同步：${age}s 前成功过（超过 ${MAX_SYNC_AGE}s；journalctl -u ai-learn-sync -n 50）"
  else
    pass "仓库同步：${age}s 前成功"
  fi
}

# ---------------------------------------------------------------------------
printf '\nAI 教材预览 · 健康检查（%s）\n\n' "$(date '+%F %T')"
if check_docker; then
  check_service builder
  check_service preview
else
  skip "容器检查：docker 不可用，跳过"
fi
check_http
check_build
check_sync_service
check_sync_freshness

echo
if (( FAILS == 0 )); then
  echo "✓ 健康检查全部通过"
  exit 0
fi
cat <<EOF
✗ 健康检查失败：${FAILS} 项

排查顺序：
  cd $SCRIPT_DIR && docker compose ps
  cd $SCRIPT_DIR && docker compose logs --tail 80 builder
  journalctl -u ai-learn-sync -n 50
  cat $OUT_DIR/status.json
EOF
exit 1
