# 常驻构建与预览服务器

一台长期在线的小机器（Linux + Docker），每 5 分钟拉一次仓库，把 `content/` 编成 PDF，发布到 nginx 预览站。只在虚拟内网/Tailscale 里访问，不对公网开放。

## 它做什么

- 拉 `main`（可加分支），有新提交就编译 `content/**/*.typ`；
- 失败时把错误写进 `out/status.json` 和首页，不覆盖上一版成功产物（同分支目录会重建，失败则只有错误页）；
- 首页 `http://<host>:8080/` 列出分支、提交、构建时间和 PDF 链接。

它**不做**：PR 检查（那是 GitHub Actions 的事）、鉴权、发布对外 PDF。

## 部署步骤

```bash
# 0. 服务器上装好 docker + compose 插件，加一个普通用户（不要用 root 跑日常）
#    把仓库里 server/ 整个目录拷过去，例如 /srv/ai-textbook/server

# 1. 生成只读 deploy key（在服务器上，不给写权限）
ssh-keygen -t ed25519 -C "ai-textbook-builder" -f ./ssh/deploy_key -N ""
cat ./ssh/deploy_key.pub
# 把公钥加到 GitHub 仓库 Settings → Deploy keys（不要勾 Allow write）

# 2. 记录 GitHub 主机指纹
ssh-keyscan github.com > ./ssh/known_hosts
chmod 600 ./ssh/deploy_key

# 3. 配置
cp .env.example .env
$EDITOR .env         # 填 REPO_URL

# 4. 起服务
docker compose up -d --build
docker compose logs -f builder   # 看首次克隆和构建

# 5. 验证
curl -s localhost:8080/status.json | head -20

# 6. 对外访问（二选一）
#   a) Tailscale：服务器和第 3 台机器加入同一 tailnet，访问 http://<tailscale-ip>:8080/
#   b) 反向代理：nginx/caddy 加域名 + basic auth，只在内网 DNS 解析
```

## 日常

```bash
docker compose logs -f builder          # 看构建
docker compose restart builder          # 重启（不删数据）
docker compose up -d --build            # 改 poll.py 后重建镜像
```

## 数据与备份

- `work/`：clone 的工作区，删掉会自动重拉，**不必备份**。
- `out/`：构建产物，可丢。
- `ssh/deploy_key`：唯一要管的密钥，权限 600，泄露就去 GitHub 删掉重建。
- 服务器本身不需要备份业务数据——所有输入都在 GitHub。

## 安全

- 预览站无鉴权，只绑虚拟内网；`PREVIEW_PORT` 不要映射到公网。
- deploy key 只读，泄露影响面有限。
- 容器以 root 跑 git/typst，只处理可信仓库内容；仓库私有 + 成员制可接受。

## 换仓库/换分支

改 `.env` 里的 `REPO_URL` / `BRANCHES`，`docker compose up -d`。`work/` 里旧 clone 的 remote 不会自动变，稳妥做法是 `docker compose down && rm -rf work out && docker compose up -d`。
