# 常驻构建与预览服务器

一台常驻小机器，**只做只读构建 + 预览**：合并到 GitHub `main` 后自动把 `content/` 编译成 PDF，在虚拟内网（Tailscale）里看。
不跑分布式调度器、不做 PR 检查（那是 GitHub Actions 的事）、不对外发布正式 PDF。

> **验证记录（2026-12-13，CH4 / Ubuntu 26.04 / Docker 29.1.3）**：部署完成，builder 成功构建 `main`（空 content 预览）、
> `healthcheck.sh` 9 项全绿、SSH 隧道访问 `127.0.0.1:8081` 正常。踩坑都在「常见问题」里：镜像必须含 `git`、
> BuildKit 拉 APKINDEX 极慢改用 `DOCKER_BUILDKIT=0`、Docker Hub 不通用 `m.daocloud.io` 预拉镜像。Tailscale 尚未安装。

## 数据流

```text
GitHub 公开仓库（2026-12-13 由 Private 转 Public 以启用分支保护，见 ADR 0003）
   │  宿主 systemd：ai-learn-sync.service 每 SYNC_SECONDS（默认 120s）git fetch
   ▼
/srv/ai-learn                        ← 服务器上唯一的部署克隆（root 所有，SSH deploy key 只读）
   │  docker volume：..:/srv/repo:ro  只读挂载，容器内没有写权限、没有密钥
   ▼
builder 容器（Alpine + typst 0.15.1 + Noto CJK + 霞鶩文楷）
   │  轮询 refs/remotes/origin/<branch>，提交变化才动手：
   │  git archive 快照 → python3 tools/build.py → python3 tools/qa.py
   │  成功：原子替换产物；失败：保留上一版成功产物
   ▼
/srv/ai-learn/server/out              ← status.json + index.html + <branch>/*.pdf + .prev/<branch>/
   │  nginx 只读挂载
   ▼
preview 容器（容器内 :80）→ 宿主只绑 127.0.0.1:8081（默认）
   → `tailscale serve --bg 8081` 或绑 tailscale0 的 100.x 地址
```

合并后的可见延迟 ≈ 120s 同步 + 30s 轮询 + 一次构建时间（首次拉字体后通常几十秒）。

## 文件说明

| 路径 | 作用 |
|---|---|
| `server/deploy.sh` | 一次性部署 + 幂等重跑（装依赖、生成 deploy key、clone、装 docker、装同步服务、起容器、健康检查） |
| `server/healthcheck.sh` | 健康检查：容器 / 预览 HTTP / 最近构建 / 仓库同步。可直接挂 cron |
| `server/sync-repo.sh` | 宿主上的只读同步循环（`git fetch`），由 systemd 调用 |
| `server/systemd/ai-learn-sync.service` | 宿主同步服务的 unit（deploy.sh 负责安装） |
| `server/docker-compose.yml` | builder + preview 两个容器，端口默认只绑 `127.0.0.1` |
| `server/builder/poll.py` | 构建守护：快照 → build.py → qa.py → 原子发布，失败保留上一版 |
| `server/builder/Dockerfile` | 构建镜像（按 CPU 架构下载 typst 静态包） |
| `server/nginx/default.conf` | 预览站静态服务 + `/status.json` + `/healthz`，拒绝点开头路径 |
| `server/.env.example` | 配置模板；deploy.sh 复制成 `server/.env`（权限 600，不进 git，不含密钥） |
| `server/out/` | 运行期产物（gitignore）：状态、首页、PDF、上一版备份、同步时间戳 |

## 一次性部署

前置条件：全新或半新的 **Ubuntu 22.04/24.04 或 Debian 12**（x86_64 或 arm64）、有 root/sudo、能访问 GitHub。
**不需要**开放任何公网入站端口。

```bash
# 1. 把 deploy.sh 拷到服务器（之后由脚本自己 clone 仓库）
scp server/deploy.sh you@server:/tmp/
ssh you@server

# 2. 跑部署。REPO_URL 填本仓库的 SSH 地址
sudo REPO_URL=git@github.com:orange-ch-cya/AIforSelfEducation.git bash /tmp/deploy.sh
```

全新服务器第一次会停在「clone 失败」处等配 deploy key，**只做这一次只读授权**：

1. 脚本会打印服务器本地生成的公钥（也存于 `/root/.ssh/ai-learn-deploy-key.pub`）。
2. 打开 GitHub 仓库 → Settings → Deploy keys → Add deploy key。
3. Title 填服务器主机名（如 `preview01`），Key 粘贴公钥，**不要勾 Allow write access**。
4. 回终端按回车，脚本继续 clone → 装 docker → 起容器 → 健康检查 → 打印预览地址。

非交互环境（脚本没有等你的终端）时：先手工 `sudo cat /root/.ssh/ai-learn-deploy-key.pub` 加到 GitHub，再重跑同一条命令。
之后重跑 **deploy.sh 是幂等的**：已有的 key/clone/docker/.env/服务都会复用，只把配置和容器更新到最新。

装完验证：

```bash
sudo bash /srv/ai-learn/server/healthcheck.sh          # 期望最后一行：✓ 健康检查全部通过
curl -s http://127.0.0.1:8081/status.json | python3 -m json.tool | head -40
```

### 暴露给 Tailscale（二选一）

```bash
# 方案 A（推荐）：nginx 继续只监听回环，由 tailscale 负责 HTTPS 与鉴权
sudo tailscale serve --bg 8081
tailscale serve status
# tailnet 内访问 https://<主机名>.<tailnet>.ts.net/

# 方案 B：只绑 tailscale0 的地址
tailscale ip -4                                  # 记下 100.x.y.z
sudo sed -i 's/^PREVIEW_BIND=.*/PREVIEW_BIND=100.x.y.z/' /srv/ai-learn/server/.env
cd /srv/ai-learn/server && sudo docker compose up -d
# tailnet 内访问 http://100.x.y.z:8081/
```

不要改成 `0.0.0.0`、也不要在云厂商安全组/路由器上做端口映射：预览站**没有登录鉴权**。

## 日常运维

```bash
cd /srv/ai-learn/server

sudo docker compose ps                              # 容器状态
sudo docker compose logs -f builder                 # 构建日志
sudo docker compose logs -f preview                 # 访问日志
journalctl -u ai-learn-sync -f                      # 仓库同步日志
cat out/status.json                                 # 最近一次构建结果
curl -s http://127.0.0.1:8081/status.json | python3 -m json.tool

# 手动触发一次重建（和主循环共用文件锁，不会打架；退出码 0 成功/无变化，1 失败，2 致命）
sudo docker compose exec builder python3 /app/poll.py --once --force
# 只检查一轮、不强制重建
sudo docker compose exec builder python3 /app/poll.py --once

# 更新服务器侧代码或配置（先 pull 再重跑部署脚本，脚本会把 systemd/compose 都刷新）
sudo git -C /srv/ai-learn pull --ff-only
sudo bash /srv/ai-learn/server/deploy.sh

# 只改了 server/.env（端口、分支、时区、同步间隔）
sudoedit /srv/ai-learn/server/.env
cd /srv/ai-learn/server && sudo docker compose up -d          # 让 builder/preview 重新读环境变量
sudo systemctl restart ai-learn-sync                          # 改了 SYNC_SECONDS 才需要

# 改了 Dockerfile：重建镜像并重启
sudo bash /srv/ai-learn/server/deploy.sh
# 手动重建（buildx 在这台机器上拉 APKINDEX 极慢，用 legacy builder）：
sudo DOCKER_BUILDKIT=0 docker build -t ai-textbook-builder:local /srv/ai-learn/server/builder
cd /srv/ai-learn/server && sudo docker compose up -d --no-build
```

加一个预览分支：`.env` 里的 `BRANCHES=main,ch05-review`，把分支推到 GitHub，再 `docker compose up -d`，几十秒后 `out/ch05-review/` 就有产物。

清理：`out/.work/`、`out/.staging/` 每轮自动清；`out/.prev/<分支>/` 只保留最近一版成功产物；`docker system df` 看镜像占用。

### 镜像从哪来

builder 镜像**在服务器上本地构建**，不依赖 GitHub Releases 或 Docker Hub：

- typst 0.15.1 来自 Alpine `edge/community`（`dl-cdn.alpinelinux.org`，服务器可达）；Dockerfile 在构建时
  断言版本号，换版本会直接失败。
- 中文字体：Noto Serif/Sans CJK SC 由 `font-noto-cjk` 提供；「霞鶩文楷」随仓库分发在
  `server/builder/fonts/LXGWWenKai-Regular.ttf`（OFL 1.1，许可见同目录 `OFL.txt`）。换字体时替换该文件即可。
- 基础镜像 `alpine:3.20` 来自 Docker Hub；被墙时 `deploy.sh` 回退
  `m.daocloud.io/docker.io/library/alpine:3.20`（可用 `BASE_IMAGE_MIRROR` 覆盖）。
- 预览用的 `nginx:1.27-alpine` 同样有回退：`m.daocloud.io/docker.io/library/nginx:1.27-alpine`（`PREVIEW_IMAGE_MIRROR`）。

CI（`.github/workflows/ci.yml`）只做检查（`build` + `qa`），不再构建/推送服务器镜像——实测服务器到 ghcr
的首个包推送会 `denied`（试过两次），且 Docker Hub 也不通，与其绕远不如让服务器自己构建（ADR 0003）。

## 回滚

**推荐：revert 提交**（在开发机做，走正常 PR 流程）

```bash
git revert <坏提交sha>
git push            # 服务器 2 分钟内自动构建到 revert 后的内容
```

**应急：直接用上一版产物**（不想等推送时，在服务器上）

```bash
cd /srv/ai-learn/server
sudo mv out/main "out/main.bad-$(date +%s)"     # 留证据
sudo mv out/.prev/main out/main                 # 上一版成功产物
```

注意：

- 这只是**应急**：`status.json` 仍按最新提交记录，看起来和实际产物不一致；下一次该分支有新提交时会覆盖 `out/main`。
- 回滚后**不要**再跑 `poll.py --once --force`——那会重新构建并发布坏提交，把刚恢复的产物顶掉。
- 事后务必 revert 提交，让代码和预览重新一致。

## 安全

- **只读**：仓库用 **Deploy key** 克隆，不加 `Allow write access`；容器只读挂载仓库，容器内没有任何密钥。
- **只绑内网**：`PREVIEW_BIND` 默认 `127.0.0.1`，用 `tailscale serve` 或绑 `tailscale0` 地址；不要 `0.0.0.0` / 不做公网端口映射。预览站没有登录鉴权。
- **密钥位置**：`/root/.ssh/ai-learn-deploy-key`（权限 600，只读）与 `/root/.ssh/ai-learn-known_hosts`；`.env` 不含密钥，权限 600，已 gitignore。
- **轮换 deploy key**：GitHub 仓库 Settings → Deploy keys 删掉旧 key → 服务器 `sudo rm /root/.ssh/ai-learn-deploy-key*` → 重跑 `deploy.sh` 生成新 key → 加到 GitHub（现有 clone 的 remote 不变，可继续 fetch）。
- **nginx**：拒绝 `/.prev`、`/.staging`、`/.sync` 等点开头路径，内部目录不对外。
- **服务器红线**（见 `AGENTS.md` §七）：重启/升级/删数据前留记录并确认；不要把 token/私钥写进仓库或聊天。

## 故障排查

| 症状 | 处理 |
|---|---|
| 预览打不开 / 502 | `sudo bash /srv/ai-learn/server/healthcheck.sh`；`docker compose ps`；`ss -ltnp \| grep 8081`；确认没改 `PREVIEW_BIND` |
| builder 有新提交也不重建 | `journalctl -u ai-learn-sync -n 50`；`cat server/out/.sync/last_fetch_epoch`；`sudo git -C /srv/ai-learn log --oneline -3`；`sudo git -C /srv/ai-learn for-each-ref refs/remotes/origin` |
| 构建失败、预览还是旧的 | 这是设计行为。看 `out/status.json` 的 `error` 和 `ok`，或 `docker compose logs builder --tail 100`；本地跑 `python3 tools/build.py` / `python3 tools/qa.py` 复现 |
| clone 报 `Permission denied (publickey)` | deploy key 没加到 GitHub 或加到了别的仓库；测：`sudo ssh -i /root/.ssh/ai-learn-deploy-key -o UserKnownHostsFile=/root/.ssh/ai-learn-known_hosts -T git@github.com` |
| 装 docker 失败（已有发行版 docker.io） | `sudo apt-get remove -y docker.io docker-compose` 后重跑 `deploy.sh`（脚本用 Docker 官方源装 docker-ce + compose 插件） |
| 磁盘被产物占满 | `du -sh /srv/ai-learn/server/out/*`；`docker system df`；删掉旧分支产物或旧的 `out/main.bad-*` |
| healthcheck 报「最近构建：存在失败分支」 | 最新提交没过 build/qa，预览仍是上一版；修内容或 revert |

## status.json 字段

`out/status.json` 是唯一事实源（首页、healthcheck、人都看它）：

- `updated_at` / `updated_epoch`：最近一次轮询时间（心跳）
- `last_sync`：宿主仓库最近一次成功 fetch 的时间
- `branches.<分支>`：`commit` / `commit_short`、`built_at` / `built_epoch`、`ok`、`pages`、`duration_s`、
  `files`（`file` / `pdf` / `pages` / `kb`）、`note`、`error`（失败摘要）、`last_success`（上一版成功信息）
- 产物：`out/<分支>/...`（PDF 路径镜像 `content/` 目录结构）、`out/.prev/<分支>/`（上一版）
- 首页：`http://127.0.0.1:8081/`（列出分支、状态、页数、构建时间、PDF 链接）

## 未验证项（如实标注）

这台开发机**没有 docker daemon，也没有 compose 插件**，所以以下部分只做了静态/逻辑验证，没有真机跑过：

- 镜像未真实构建；`docker compose up`、容器 healthcheck、Tailscale 两种方案均未实测。
- `deploy.sh` 的 apt / Docker 官方源安装、systemd 安装、nginx 配置未在真机执行。
- 首次构建耗时、字体渲染版式需等服务器部署后看一眼。

已做的验证：`poll.py` 在假仓库上实测「正常构建 / 坏提交保留上一版 / 无变化不重建」三种情况；`bash -n` 三个脚本；
`python3 -m py_compile`；`python3` + `yaml` 解析 compose；`sync-repo.sh --once` 用本地 remote 实测。
