# 新人开机清单

适用：A/B/C 任一台新机器第一次参与本仓库。按顺序做完再领任务，预计 40–60 分钟（下载字体、
等 compose 镜像最慢）。命令默认在仓库根目录执行；`<你的名字>` 换成自己的 GitHub 用户名。

## 0. 系统选择

- **Linux / macOS 原生**可以直接用。
- **Windows 必须用 WSL2**（Ubuntu 22.04 或更新），不要在 PowerShell / CMD / Git Bash 里
  直接跑构建：Typst 的字体查找、换行、脚本路径都按 Linux 假设。字体装进 WSL 内部，不是 Windows 宿主。
- 留 2 GB 磁盘：`vendor/typst`（约 54 MB，不进 git）+ 字体（约 30 MB）+ 构建产物。
- 不要把仓库 clone 到含空格/中文的路径，也不要放进网盘同步目录。

## 1. 装基础工具

| 工具 | 版本 | 检查命令 |
|---|---|---|
| git | ≥ 2.30 | `git --version` |
| Python | ≥ 3.10 | `python3 --version` |
| curl、tar | 任意 | `command -v curl tar` |
| git-lfs | 不要求 | 仓库未启用 LFS，无需安装 |

Ubuntu/WSL2：`sudo apt update && sudo apt install -y git python3 curl`；
macOS：`xcode-select --install`，Python 用 `brew install python`。

## 2. 克隆仓库（HTTPS）

```bash
git clone https://github.com/orange-ch-cya/AIforSelfEducation.git
cd AIforSelfEducation
git log --oneline -1
```

认证：装了 `gh` 的机器 `gh auth login` 后即可；没有 `gh` 用 PAT 当 HTTPS 密码，
**不要用 GitHub 账号密码**（生成方式见 `docs/repo-setup.md` 第 2 步）。

**成功标志**：`ls` 能看到 `template/ tools/ content/ .github/`；`git log --oneline -1`
有提交。**不要**自己 `git init`，也不要多人共用同一个 clone 目录。

## 3. 装 Typst 与字体

```bash
bash tools/install.sh
```

- Linux x86_64/aarch64：自动下载 `vendor/typst` v0.15.1 和霞鹜文楷；Noto CJK 需要系统包，
  脚本缺字体时会打印对应安装命令。
- macOS / 其他平台：脚本会直接退出。自己装**同版本** typst：
  `cargo install typst-cli --version 0.15.1`，或从
  <https://github.com/typst/typst/releases/tag/v0.15.1> 下对应二进制，放到 `vendor/typst`
  并 `chmod +x`。
- 字体必须装在**跑构建的那个系统/WSL 里**，装在 Windows 宿主不算。

**成功标志**：

```bash
./vendor/typst --version                                # typst 0.15.1
fc-list :lang=zh | grep -i "Noto Serif CJK SC"          # 至少一行
fc-list :lang=zh family | grep "霞鶩文楷"                # 至少一行
```

缺字体时 Typst 会回退字体并打 warning，版式会变；别把这类 warning 当正常。

## 4. 配 git 身份（用 noreply 邮箱）

1. GitHub → `Settings` → `Emails` → 勾 `Keep my email addresses private`，页面会给出
   `<数字ID>+<用户名>@users.noreply.github.com`。
2. 只在本仓库配置（不动你的全局配置）：

```bash
git config --local user.name  "<你的 GitHub 用户名>"
git config --local user.email "<数字ID>+<用户名>@users.noreply.github.com>"
git config --local user.email   # 复查
```

**成功标志**：`git log -1 --format='%an <%ae>'` 显示本人用户名 + noreply 邮箱；
真实邮箱没有进入提交历史。

## 5. 先读规则（约 25 分钟）

按顺序读三份：

1. `AGENTS.md`：agent 协作协议——认领=分配、写入范围是硬边界、全局共享文件独占、评审的
   三种结论、交接格式、服务器红线。
2. `FRAMEWORK.md` §4.4 组件分级：**stable / experimental / 书籍级 / 内部**。内容 PR 只能
   调 stable；experimental 用之前先在 Issue 问；书籍级只有排版负责人能动。这是最容易被
   agent 违反的一条。
3. `CONTRIBUTING.md`：分支命名、提交信息格式、评审与合并、资产规则。

再看：`tasks/BOARD.md`（当前任务与当周轮值整合者）、`sources/README.md`（来源登记格式）、
`docs/repo-setup.md`（权限和仓库配置，找 A 要权限时看）。

## 6. 认领任务

1. 打开 `tasks/BOARD.md`，找 `status:ready` 且「认领」为空的活；同时看 GitHub Issues 里
   有没有没人认领的 `status:ready`。
2. 认领（网页即可）：Issue 右侧 Assignees 选自己 → Labels 加 `status:claimed` → 评论写
   「改哪些文件、预计多久、依赖谁」。
3. 在 `tasks/BOARD.md` 的「认领」列填自己（随 PR 一起改，或请整合者代填）。

**不要**同时认领两个会改同一文件的活；同一文件同一时间只有一个 owner。拿不准先问当周整合者。

## 7. 干活闭环

```bash
git switch main && git pull --ff-only          # 取最新
git switch -c ch01-<名>-<slug>                 # 分支名规范见 CONTRIBUTING
# 只改任务卡写入范围内的文件
python3 tools/build.py                         # 全量编译，产物在 output/
python3 tools/build.py --png                   # 需要看版式时顺带出 PNG
python3 tools/qa.py                            # 内容检查
git add <只加自己改的文件>
git commit -m "content: 第 1 章第 2 节初稿"
git push -u origin ch01-<名>-<slug>
```

然后在 GitHub 开 PR（模板会自动带出），写 `Closes #<issue>`、写入范围、检查项、新增来源 id。
等 CI `build` 绿 + 1 个 approval；由当周整合者 squash 合并，合并后删分支。

**成功标志**：PR 页面 CI 绿；reviewer 点 approve；合并后 `main` 上跑 `python3 tools/build.py`
仍通过（CI 也会再验一遍）。

## 8. 写入范围纪律（PR 被打回最多的一条）

- 只改任务卡「写入范围」内的文件；范围外只读，要改就开新 Issue。
- 全局共享文件：`template/`、`tools/`、`server/`、`.github/`、`decisions/`、`FRAMEWORK.md`、
  `tasks/BOARD.md`、`sources/registry.jsonl`——同一时间只允许一个任务独占修改，PR 里必须写明。
- 不提交：`output/`、`sources/cache/`、`content/build/`、`server/.env`、`server/ssh/`、
  `vendor/`、`*.tmp`（`.gitignore` 已配好，别用 `git add -f` 绕过）。
- 单文件超过 50 MB 不进仓库；图片超过 2 MB 走 LFS（见 `docs/repo-setup.md` 第 7 步）。
- 不顺手重构没碰过的文件；不带调试输出、临时 PDF、编辑器配置进 PR。
- 事实句先登记来源到 `sources/registry.jsonl`，PR 描述写新增的 `src-NNNN`；没有来源的断言会被
  review 退回。

## 9. 每人本机跑 DSH agent 的约定

三台机器各跑各自的 agent，靠 git 合并，不靠共享目录。给 agent 的每条任务都带上：

- 写入范围（文件/目录前缀）、验收命令、分支名、时间上限；
- 禁止项：不推 `main`、不 force push、不改分支保护、不碰别人的分支。

agent 行为约定：

- **只在本人任务分支上 commit / push**；`main` 只由整合者经 PR 合并。
- **不越界写**：子任务范围必须落在父任务写入范围内；需要改范围先回 Issue 问。
- **不碰 secrets**：不读不写 `server/.env`、`~/.ssh/`、PAT 文件；不把 token、密码写进仓库、
  Issue 评论或聊天记录。
- **不装系统软件**：字体、Python 包等按本文档要求装；其他软件先问本人。
- **不删别人的东西**：不 `git clean -fdx`（会删掉未跟踪的 `vendor/`）、不删其他分支、
  不改 `.git/config` 里的 remote。
- **会话结束前交接**：没写完也把 WIP 推到自己的分支，在 Issue 里按 `AGENTS.md` 模板写
  「已完成 / 未完成 / 下一步（文件、命令）/ 坑」。
- **一个分支一个任务**：两件事不要塞进一个 PR；超过 400 行拆开。
- 提交信息用中文、`类型: 简述`；作者身份用第 4 步配的 noreply 邮箱。

## 10. 第一次开机自检

| 检查 | 命令 | 期望 |
|---|---|---|
| 工作区干净 | `git status --short` | 无输出 |
| Typst 版本 | `./vendor/typst --version` | `typst 0.15.1` |
| 中文字体 | `fc-list :lang=zh \| grep -ci noto` | 大于 0 |
| 构建 | `python3 tools/build.py` | 末尾 `N/N 通过`，退出码 0 |
| 内容检查 | `python3 tools/qa.py` | 末尾 `✓ 通过`，退出码 0 |
| 提交身份 | `git log -1 --format='%ae'` | 以 `@users.noreply.github.com` 结尾 |
| 协作权限 | 打开仓库网页 | 能看到 `Settings`（说明是 collaborator） |

全部通过再领任务。任何一项失败：先看报错原文，再搜仓库 Issue，最后问当周整合者。

## 11. 出问题找谁

- 权限、仓库配置、分支保护：当周整合者（`tasks/BOARD.md` 轮值表）。
- 模板/组件用法：在 Issue 里 @ 排版负责人，别直接改 `template/`。
- 构建/CI 红了：先看 Actions 日志，修不了在 Issue 贴日志原文与复现命令。
- 流程本身有分歧：写 ADR（`decisions/NNNN-*.md`），别在聊天里定。
