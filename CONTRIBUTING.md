# 协作规范

## 第一次开机（做一次）

本地仓库已初始化（首次提交 `2c99332`），公开仓库 `orange-ch-cya/AIforSelfEducation` 已建并绑定
`origin`（HTTPS），`main` 分支保护已启用（必须 PR + 1 approval + `build` 绿；owner 过渡期可 `--admin`）。
剩下：B/C（@siriseesea、@MarkMilk）接受邀请、接受后把 `enforce_admins` 收紧为 `true` —— 逐步清单见
[`docs/repo-setup.md`](docs/repo-setup.md)；服务器已部署，见 [`server/README.md`](server/README.md)。

> 多人协作自 2026-12-14 起挂起（见 [`tasks/BOARD.md`](tasks/BOARD.md)）：B/C 邀请未撤回，恢复后再做上面两步；挂起期间单人开发仍走 PR + CI，合并由 owner 执行。

```bash
# 认证（二选一）：装了 gh 且已登录 → gh auth setup-git；没有 gh → 用 PAT 当 HTTPS 密码
gh auth setup-git
git push -u origin main

# 分支保护：Settings → Branches → main 要求 PR + 1 review + build 检查通过
# 服务器部署：见 server/README.md（用只读 deploy key 拉仓库）
```

Typst 用 `vendor/typst`（Linux x86_64，v0.15.1）。`vendor/` **不提交进仓库**（在 `.gitignore` 里），首次 clone 后先跑 `bash tools/install.sh` 取二进制与中文字体。Mac/Windows 按脚本里的提示自行安装同版本 `typst-cli` 与字体（脚本只自动支持 Linux）。

## 分支与提交

| 改动 | 分支名 | 例子 |
|---|---|---|
| 章节正文 | `chNN-<名>-<slug>` | `ch01-zhang-基础概念` |
| 模板/工具/服务器 | `feat-<slug>` `fix-<slug>` | `fix-标题压线` |
| 紧急修 | `hotfix-<slug>` | `hotfix-断行` |

- 提交信息：`类型: 中文简述`，类型取 `feat|fix|docs|style|refactor|chore|content`。
- 一个 PR 只做一件事，超过 400 行拆分。
- **禁止直推 `main`**。合并用 squash，合并后删分支。

## 写作规范（v0：直接写 Typst）

正文契约以 [`decisions/0002-内容契约v0.md`](decisions/0002-内容契约v0.md) 为准：v0 直接写 Typst（ADR 0001/0002），Markdown 中间层冻结到 `tools/md2typ` 实验，不阻塞写作。

- 一章 = 一个 `content/chNN.typ`，开头固定：

```typst
#import "../template/textbook-theme.typ": *
#show: renjiao-book.with(accent: c-gold, vol-name: "必修 第一册")
```

- 需要拆小节时可在 `content/chNN/` 下加子文件，但注意 `tools/build.py` 会递归编译 `content/` 下**每个** `.typ`（只跳过 `_` 开头的文件名）：子文件要么自带 `#show` 套版能单独编译，要么用 `_` 前缀（如 `_part1.typ`）只被 import、不单独构建。
- **只用 stable 组件**：白名单唯一事实源 = [FRAMEWORK.md](FRAMEWORK.md) §4.4，本文件不复制清单。experimental、书籍级与内部函数不写进正文 PR；确需使用先开 Issue，由排版负责人在 §4.4 调整稳定级。
- 整书入口（封面、扉页、版权页、目录）用书籍级组件，不写进章文件。
- 一页内正文不超过 3 个并列组件块；例题必须带「解析」段；公式框后必须有一句人话解释。
- 事实句必须有出处：来源先登记到 `sources/registry.jsonl`（字段见 `sources/README.md`），PR 描述里写新增的 `src-XXXX`。`tools/qa.py` 会核对正文引用的 `src-XXXX` 是否已登记；**引文是否对得上原文仍要人工抽检**（§7 的抽检正确率目前没有自动检查）。

## 评审规则

- 作者不能自审自合：PR 至少 1 人 review approve 后，由当周轮值整合者合并（整合者不能合并自己写的 PR，交另一人；两人时合并人 = reviewer）。轮值见 [tasks/BOARD.md](tasks/BOARD.md)。
- Reviewer 看四件事：能不能编译、有没有事实硬伤、教学顺序对不对、术语是否与术语表一致。
- review 只报不直接改别人分支；小修由作者改。例外：整合者合并**文档类 PR**时可直接修错别字并注明。
- CI 红了先修，不要先合并再修（`main` 必须永远可编译）。
- CI 配置顺序跑：`tools/ci_check.py`（必需文件、registry JSON 与快照哈希、禁用路径、正文 import 路径）→ `tools/build.py --allow-empty` → `tools/qa.py --allow-empty` → 上传预览 PDF。`--allow-empty` 只给 M1（第一篇正文）之前用，M1 落地后必须去掉。CI **尚未在 GitHub 上实际跑过**；FRAMEWORK §7 的引用正确性抽检、版式溢出、页数偏差仍靠人审。

## 资产规则

- 图片 >2 MB 必须走 Git LFS（`.gitattributes` 已配）；单文件 >50 MB 不进仓库，放服务器或图床，正文引用 URL + 快照。
- 优先矢量（SVG）和脚本生成（`tools/figures/`），不要手绘 PNG。
- `output/`、`*.pdf`（除 `assets/` 内已有图）不进 git。

## 发布

- 预览站：每次 `main` 更新自动构建（2026-12-13 已部署，`healthcheck.sh` 9 项绿；带正文构建待 M1），地址见 `server/README.md`。
- 对外 PDF 目前是手工流程：打 tag（如 `v0.1`）→ 用该 tag 构建 → 人工通读检查 → 分发。服务器不自动发布对外 PDF（未实现，未验证）。

## 禁止

- 不提交 `_smoke.typ` 之外的测试稿到 `main`；`content/` 下的正式章节文件必须能通过 `tools/build.py` 与 `tools/qa.py`。
- 不提交 `vendor/`（已被 `.gitignore` 忽略）；升级 typst 要同时改 `tools/install.sh`、CI 与服务器，单独 PR 并全体确认。
- 不在 PR 里顺手重构无关文件。
