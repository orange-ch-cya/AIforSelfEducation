# 仓库搭建手册（T01）

**当前状态（2026-12-13）**：**公开仓库**
`https://github.com/orange-ch-cya/AIforSelfEducation` 已由 lead 用 `gh` 创建并推送 `main`；
为保证 `main` 分支保护可用，仓库已从 Private 转为 **Public**（GitHub Free 对私有仓库不开放分支保护，见 ADR 0003）。
本机 `gh` 已登录账号 `orange-ch-cya`（HTTPS，scope: `repo` + `workflow`）。本文按「复核清单」使用：
每节标了 ✅ 已完成 / ⬜ 待做。B/C 的机器、换机重建时照做即可。

> 仓库名以本文为准：`orange-ch-cya/AIforSelfEducation`。历史文档里的 `ai-textbook`、`ai-learn`
> 都是旧名，按本文的名字理解。

> 2026-12-13 实机结果：保护已启用（必须 PR、1 approval、`build` 检查、禁 force push；`enforce_admins=false`，owner 可用 `--admin` 绕过）；
> CI 首推/PR 成功/PR 失败/重新触发四种路径都跑过；服务器只读 deploy key 已加、部署完成（`healthcheck.sh` 9 项绿）；
> B/C 邀请已发、待接受，真人双账号 review 与 CODEOWNERS 生效尚未验证；2026-12-14 起多人协作挂起，邀请保留未撤回，恢复后再接受并验证。

做完后应达到的状态（末节有逐项核对表）：

- [x] 公开仓库 `orange-ch-cya/AIforSelfEducation`，`main` 上有提交（2026-12-13 由 Private 转 Public，见 ADR 0003）；
- [ ] B/C（@siriseesea、@MarkMilk）邀请已发，待对方接受（2026-12-14 起多人协作挂起，保留未撤回）；
- [x] 5 个 `status:` + 5 个 `type:` + 6 个 `role:` 共 16 个标签齐全（2026-12-13）；
- [x] `main` 禁止直推、PR 需 1 个 approval 且 `build` 检查通过（2026-12-13 转公开后启用；`enforce_admins=false` 是过渡设置，A/B 接受邀请后改 `true`）；
- [x] Actions 里 `ci` 跑过且 job `build` 绿（首推 36s；PR 成功/失败/重新触发也都验证过）；
- [x] 服务器只读 deploy key 已添加，服务器上能 clone 但不能 push。

## 第 1 步 建空仓库（✅ 已完成，保留作重建步骤）

> **可见性：Public。** 2026-12-13 为保证 `main` 分支保护（GitHub Free 私有仓库实测 API 403）已转公开，见 ADR 0003。
> 重建时按 Public 建；若坚持 Private，需接受「没有分支保护」或升级 GitHub Pro。

lead 已执行：

```bash
gh repo create orange-ch-cya/AIforSelfEducation --public \
  --description "从学习方向到教材：三人 agent 协作 + 服务器预览的开放教材生产线"
```

手动路径（没有 gh 时）：浏览器登录 GitHub → <https://github.com/new> → Owner 选
`orange-ch-cya`、Repository name 填 `AIforSelfEducation`、可见性 **Public**；**不要**勾
README / .gitignore / license（保持空仓库）→ `Create repository`。

**成功标志**：仓库地址 `https://github.com/orange-ch-cya/AIforSelfEducation`，标题旁有 `Public`
徽标，页面显示「Quick setup」。

## 第 2 步 把本地 main 推上去（推荐 gh，PAT 备用）

1. 在本地仓库确认状态：

   ```bash
   cd /home/orange/AI-learn
   git log --oneline -1     # 应看到 2c99332 chore: 初始化工作区…
   git status --short       # 应为空
   ```

2. 认证。**本机已用 gh 登录**，`gh auth setup-git` 之后普通 `git push` 即可；
   没有 gh 的机器用 PAT：`Settings → Developer settings → Personal access tokens →
   Tokens (classic) → Generate new token`，勾 `repo`，把 `ghp_…` 当 HTTPS 密码，
   Username 填 `orange-ch-cya`（PAT 只放本机凭据缓存，别贴进 Issue、聊天或仓库文件）。

3. 绑定 remote 并推送：

   ```bash
   gh auth setup-git
   git remote set-url origin https://github.com/orange-ch-cya/AIforSelfEducation.git
   git push -u origin main
   ```

**成功标志**：输出以 `main -> main` 结尾；刷新网页能看到 `9ff269f` 和全部文件；本地
`git remote -v` 有 origin 的 fetch/push 两行，`git branch -vv` 显示 main 跟踪 `origin/main`。

**注意**：这次 push 会顺带触发一次 CI（`.github/workflows/ci.yml` 已在提交里）。等 2–3 分钟
它跑完，第 5 步才能在保护规则里勾到 `build`。Actions 默认开启；若 Actions 页
404，先做第 6 步。PAT 只放在本机凭据缓存里，别贴进 Issue、聊天或仓库文件。

## 第 3 步 邀请 B / C

1. 仓库页 → `Settings` → `Collaborators`（新版界面可能在 `Access` 下）→ `Add people`。
2. 输入 B/C 的 GitHub 用户名或绑定邮箱，权限选 `Write`，发邀请。
3. 让 B/C 在邮件或 GitHub 通知里点接受。

**成功标志**：Collaborators 列表出现两位；对方接受后状态从 pending 变为正常成员；
B/C 打开仓库能看到 Issues / Actions 标签页。

**如果 B/C 还没有 GitHub 账号**：先注册。用户名确定后同步给 A，随手写进 `CODEOWNERS`
的注释区，并在下次 PR 里把对应路径的 owner 换成真实 handle。

## 第 4 步 建标签（16 个）

路径：仓库页 → `Issues` → `Labels` → `New label`，逐个建。名称必须一字不差（冒号用
**英文半角**），颜色只是建议，Description 可留空。

| 标签 | 建议颜色 | 用途 |
|---|---|---|
| `status:ready` | `#0e8a16` | 可认领 |
| `status:claimed` | `#fbca04` | 已被认领 |
| `status:review` | `#1d76db` | 等评审 |
| `status:blocked` | `#b60205` | 被依赖或人卡住 |
| `status:stale` | `#cccccc` | 超 48 小时无进展 |
| `type:content` | `#5319e7` | 章节正文 |
| `type:template` | `#0052cc` | 版式模板 |
| `type:tool` | `#006b75` | 构建/检查脚本 |
| `type:server` | `#bfd4f2` | 构建与预览服务器 |
| `type:docs` | `#d4c5f9` | 文档、ADR |
| `role:scout` | `#c2e0c6` | 找来源 |
| `role:architect` | `#fef2c0` | 大纲/断言表 |
| `role:writer` | `#f9d0c4` | 写正文 |
| `role:reviewer` | `#d1f0ff` | 审校 |
| `role:editor` | `#e6ccff` | 组装/排版 |
| `role:integrator` | `#ffd700` | 当周整合者 |

**成功标志**：Labels 页共 16 个，名称与上表完全一致。

**注意**：`.github/ISSUE_TEMPLATE/task.yml` 默认给新 Issue 打 `status:ready`；缺这个标签时
新建任务会报标签不存在。

## 第 5 步 保护 main（禁直推、禁 force push、必须 PR）

路径：`Settings` → `Branches` → `Add branch protection rule`。
新版界面若已把这里迁到 `Rules` → `Rulesets`，用 Ruleset 勾同样的项即可，**不要两处重复配**。

Branch name pattern 填 `main`，然后：

1. 勾 `Require a pull request before merging` → `Required approvals` 填 `1`。
2. 勾 `Require status checks to pass before merging` → 搜索框输入 `build` → 勾选出现的
   `build`（列表里没有就等第 2 步触发的 CI 跑完，或先做第 6 步）。
3. 可选但建议：勾 `Require branches to be up to date before merging`（减少「本地绿、
   合并后红」）。
4. **不勾** `Allow force pushes`；**不勾** `Allow deletions`。
5. 勾 `Do not allow bypassing the above settings`（把管理员也纳管，否则 admin 仍能直推）。
6. 保存。

**成功标志**：规则列表出现 `main`；本地 `git push origin main` 被拒绝（提示 protected
branch），推一个分支则成功；PR 在 CI 未绿或没有 review 时，merge 按钮不可点。

**注意**：规则生效后整合者也不能直推 `main`，所有改动（包括改本文档）都走分支 + PR。

## 第 6 步 允许 Actions

路径：`Settings` → `Actions` → `General` → `Actions permissions` →
选 `Allow all actions and reusable workflows` → `Save`。

**成功标志**：`Actions` 标签页能看到已完成的 `ci` 运行；点开最近一次，job 名为 `build`，
`构建全部正文` 与 `内容检查` 两步通过。

**注意**：

- 分支保护要的 status check 名是 job id `build`，不是 workflow 名 `ci`。CI 里改 job 名时，
  第 5 步的勾选项要同步改。
- 公开仓库的 Actions 免费不限分钟（私有仓库才受 GitHub Free 每月 2000 分钟额度限制）；本 CI 一次约 1–3 分钟。
  额度在 `Settings` → `Billing and plans` 看。

## 第 7 步 图片与 LFS 说明（当前不启用 LFS）

`.gitattributes` 只保留换行规则，**没有** `filter=lfs`：仓库资产目前只有 16 个 SVG（约 64 KB），
且不能假设每个贡献者都装了 git-lfs（本机就没装）。当前规则：

- 单张位图 < 5 MB 直接提交；更大的先压到 5 MB 内，或放服务器/图床，别进仓库；
- 单文件超过 50 MB 一律不进仓库；
- 以后真要开 LFS：先改 `.gitattributes`、在 CONTRIBUTING 补安装步骤，再提交第一个大图。
  不要先提交后补规则——已跟踪文件不会自动转 LFS，得 `git lfs migrate`（会改写历史）。

## 第 8 步 服务器只读 deploy key

目的：服务器只拉 `main` 做构建与预览，不持有写权限。私钥只留服务器，公钥加到 GitHub。

1. 在服务器上（仓库 `server/` 目录已拷到部署目录，例如 `/srv/ai-learn/server`）：

   ```bash
   cd /srv/ai-learn/server
   mkdir -p ssh && chmod 700 ssh
   ssh-keygen -t ed25519 -C "ai-learn-builder" -f ssh/deploy_key -N ""
   ssh-keyscan github.com > ssh/known_hosts
   chmod 600 ssh/deploy_key
   cat ssh/deploy_key.pub
   ```

   这串公钥要粘贴到下一步；私钥不要离开服务器，也不要写进仓库（`server/ssh/` 已被
   `.gitignore` 忽略）。

2. GitHub：仓库 → `Settings` → `Deploy keys` → `Add deploy key`；Title 填
   `ai-learn-builder`，Key 粘贴公钥整行，**不要勾** `Allow write access`，点 `Add key`。

3. 服务器上验证：

   ```bash
   GIT_SSH_COMMAND="ssh -i /srv/ai-learn/server/ssh/deploy_key -o IdentitiesOnly=yes \
     -o UserKnownHostsFile=/srv/ai-learn/server/ssh/known_hosts -o StrictHostKeyChecking=yes" \
     git clone git@github.com:orange-ch-cya/AIforSelfEducation.git /tmp/ai-learn-test
   ```

**成功标志**：Deploy keys 列表出现 `ai-learn-builder` 且没有 write 标记；clone 成功；
在 `/tmp/ai-learn-test` 里造一个提交后 `git push` 被拒（permission denied），说明确实只读。

4. 配 `server/.env`：

   ```bash
   cd /srv/ai-learn/server && cp .env.example .env
   # 编辑 .env，REPO_URL 填 git@github.com:orange-ch-cya/AIforSelfEducation.git
   ```

   `.env` 已被 gitignore，不要提交。后续起容器、Tailscale 访问等见 `server/README.md`。

## 第 9 步 核对接管

| 项 | 怎么确认 |
|---|---|
| 仓库公开 | 首页标题旁有 `Public`（转公开以启用分支保护，ADR 0003） |
| 提交在 | 网页能看到最新 `main` 提交（`9ff269f` 或更新） |
| 协作成员 | Collaborators 列表有 B/C 且已接受 |
| 标签齐全 | Labels 页 16 个，名称与第 4 步一致 |
| 分支保护 | Branches/Rules 里有 `main`，含 PR、1 approval、`build`、禁 force push；`enforce_admins` 过渡期为 false |
| CI 绿 | Actions → 最近一次 `ci` → job `build` 绿 |
| 图片 | 未启用 LFS；单张位图 < 5 MB，大文件放服务器/图床 |
| 服务器只读 | deploy key 无 write；clone 成功、push 被拒 |
| 服务器部署 | `healthcheck.sh` 9 项绿，`out/status.json` 的 commit 是最新 `main` |
| 记录 | 在 `tasks/BOARD.md` 更新 T01/T02，Issue 里写日期与链接 |

## 备选：有 gh CLI 的加速路径

装过 `gh` 且 `gh auth login` 过的人可以用命令替代部分网页操作；**分支保护仍建议网页勾选**，
因为 `gh api` 的 JSON 参数容易写错。

```bash
gh repo create orange-ch-cya/AIforSelfEducation --public --source=. --remote=origin --push

# 标签（逐个建，颜色按第 4 步的表）
gh label create "status:ready" --color 0e8a16
gh label create "status:claimed" --color fbca04
# …其余 14 个同理…

# 服务器 deploy key（公钥文件在服务器上生成后拿过来）
gh repo deploy-key add deploy_key.pub --title ai-learn-builder
```

## 常见坑

- **push 403 / Authentication failed**：PAT 没勾 `repo`，或把 GitHub 登录密码当成了密码，
  或 token 过期。重新生成 PAT。
- **remote: Permission to … denied**：登录的账号不是 `orange-ch-cya`，或还没被邀请进仓库。
- **建仓库时手滑勾了 README**：远程已有初始提交，本地首推会冲突。要么
  `git pull --rebase origin main` 后推，要么删掉远程仓库重建成空仓库。
- **分支保护里搜不到 `build`**：CI 还没跑过；先让首推或任意 PR 触发一次，刷新规则页。
- **Actions 页 404**：Actions 被关，按第 6 步打开；组织策略限制时找组织 owner。
- **CODEOWNERS 不生效**：文件必须在仓库根目录或 `.github/`；owner 必须是 collaborator；
  handle 拼写要对。
- **clone 后图片打不开**：本仓库未启用 LFS，正常 `git clone` 即可；若以后开了 LFS，
  先 `git lfs install` 再 clone，已跟踪文件要 `git lfs migrate`（会改写历史，先问整合者）。
- **push 被拒 non-fast-forward**：说明有人动过 `main` 或强推过。**不要自己 force push**，
  在 Issue 里说清情况，由当周整合者处理。
