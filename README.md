# AI 教材协作工程

把任意一门教材，参考 AI学 的**结构与版式逻辑**（不照搬其内容、角色、文案），重排成「有角色、有情境、有小结」的书。
设计稿见 [FRAMEWORK.md](FRAMEWORK.md)。当前仓库包含：**已验证可编译的论文级模板**、协作流程文档、构建服务器配置（2026-12-13 已部署并自检通过）。

## 三个人的最小闭环

每人一台机器，一台常驻小服务器（Docker）。

> **2026-12-14 起多人协作挂起**：B/C 邀请保留未撤回，轮值、真人双账号 review 暂停，当前由 C（@orange-ch-cya）单人推进；流程其余不变，详见 [tasks/BOARD.md](tasks/BOARD.md)。

1. 仓库：GitHub 公开仓库 `orange-ch-cya/AIforSelfEducation`（2026-12-13 已创建并推送；`main` 分支保护已开，owner 过渡期可用 `--admin` 绕过；B/C 邀请待接受，见 [docs/repo-setup.md](docs/repo-setup.md)）。
2. 本地：`git clone` → `bash tools/install.sh`（取 `vendor/typst` 与中文字体）→ 领任务 → 写 → 提交分支 → PR。
3. 闸门：CI 编译通过 + QA 通过 + 1 人 review → 合并 `main`。
4. 服务器：宿主每 120s `git fetch`，容器每 30s 轮询提交，编译 + QA 后把 PDF 发到预览站（2026-12-13 已部署，`healthcheck.sh` 9 项绿；带正文构建待 M1）；失败保留上一版。
5. 预览：目前只绑 `127.0.0.1:8081`，用 SSH 隧道查看；Tailscale 未装，虚拟内网访问未验证（不对公网开放）。

## 名册与轮值

| 代号 | 名字 | GitHub |
|---|---|---|
| A | siriseesea | @siriseesea |
| B | 小黑 | @MarkMilk |
| C | 橙子姐姐 | @orange-ch-cya（仓库 owner） |

第 1 周轮值整合者：**A=siriseesea**（裁决分歧、合并 PR、保证 `main` 可编译）；之后按 A→B→C 轮换，实际值以 [tasks/BOARD.md](tasks/BOARD.md) 为准。2026-12-14 起多人协作挂起，轮值暂停，由 C（@orange-ch-cya）单人合并；恢复后按原轮值。

## 目录

| 路径 | 用途 | 谁能改 |
|---|---|---|
| `content/` | 章节正文，一章一文件 `content/chNN.typ`（可拆子文件） | 该章 owner |
| `template/` | 版式主题（1467 行，已改本机字体） | 需 PR + review |
| `assets/` | 图标、插图（>2 MB 走 Git LFS） | 题材 owner |
| `sources/` | 来源登记 `registry.jsonl` + 抓取快照 | Scout |
| `decisions/` | ADR：为什么这样决定 | 任何人，合并即生效 |
| `tasks/` | 任务板（GitHub 仓库建好后以 Issue 为准） | 当周整合者维护 |
| `tools/` | 构建、QA、转换器 | 需 PR + review |
| `server/` | 常驻构建/预览服务（Docker Compose） | 运维负责人 |
| `output/` | 本地构建产物，**不进 git** | — |

## 命令

```bash
# 新机器第一次：下 typst + 检查字体
bash tools/install.sh

# 编译单篇（开发用，秒级）
./vendor/typst compile --root . content/ch01.typ output/ch01.pdf

# 全量编译 + 内容检查
python3 tools/build.py
python3 tools/qa.py

# 仓库不变量检查（CI 第一道：必需文件、registry JSON、禁用路径、import 路径）
python3 tools/ci_check.py

# 当前只有草稿样张时（_ 开头的文件默认跳过）
python3 tools/build.py --include-drafts

# 渲染成图片看版式
./vendor/typst compile --root . --format png --ppi 120 content/_smoke.typ output/smoke-{p}.png
```

`vendor/` **不进仓库**（在 `.gitignore` 里），由 `tools/install.sh` 下载；`vendor/typst` 是 Linux x86_64 单文件二进制（v0.15.1）。其他平台：按 `tools/install.sh` 的提示自行安装同版本 `typst-cli` 与字体，版本号必须一致。

## 协作读这几份

- [CONTRIBUTING.md](CONTRIBUTING.md)：分支、提交、评审、合并、资产规则。
- [AGENTS.md](AGENTS.md)：agent 怎么领活、怎么分工、怎么决策、怎么交接。
- [tasks/BOARD.md](tasks/BOARD.md)：现在有哪些活。
- [decisions/0002-内容契约v0.md](decisions/0002-内容契约v0.md)：正文契约（v0 直接写 Typst、组件白名单唯一事实源）。

## 已知限制（别当成已做到）

- **协作链路已演练（单账号）**：公开仓库 `orange-ch-cya/AIforSelfEducation`，`main` 已开分支保护（PR + 1 approval + `build` 检查 + 禁 force push；`enforce_admins=false`，owner 仍可 `--admin` 绕过）。2026-12-13 用两个分支并行 PR 演练过「CI → 审批门槛 → 合并 → 服务器构建到该提交」；B/C（@siriseesea、@MarkMilk）邀请待接受，真人双账号 review 未验证（见 `docs/repo-setup.md`）。**2026-12-14 起多人协作挂起**：邀请保留未撤回，轮值/双账号 review 暂停，由 C（@orange-ch-cya）单人合并。
- **服务器已部署**：CH4（Ubuntu 26.04）上「只读 sync → builder → nginx 预览」跑通，`healthcheck.sh` 9 项全绿；预览只绑 `127.0.0.1:8081`（未装 Tailscale，目前只能 SSH 隧道看）。2026-12-15 起预览有第 0 章 8 页（`/main/ch00.pdf`）与第 1 章 7 页（`/main/ch01.pdf`），由服务器自动构建。
- **CI 已验证**：`main` 推送、PR 成功、PR 失败（故意编译错）、重新触发四种路径都跑过；带缓存单次约 30–40s。
- **`content/` 现有第 0 章实操入门章与第 1 章完整章节**：`content/ch00.typ`（8 页，《先会问，再会干：从豆包到 WorkBuddy》，3 张配图，来源 src-0011/0014/0017–0019/0021/0023–0028）与 `content/ch01.typ`（7 页，来源 src-0002–0015 中 14 个 id）+ `_smoke.typ` 模板样例；`blueprint/syllabus.md` 已经用户 G2 确认（2026-12-14，含 M1.5 第 0 章；2026-12-15 按用户反馈重写为 M1.5-R2），来源 28 条（src-0001–0028）。`tools/qa.py` 能查正文结构/占位词/引用登记/术语/绝对路径/正文长度；人审记录在 `review/ch00-审阅记录.md`、`review/ch01-审阅记录.md`（待用户签字），FRAMEWORK §7 的引用正确性抽检、版式溢出、页数偏差仍靠人审。详见 FRAMEWORK §13。
- 楷体用的是标准版霞鹜文楷，它在 Typst 里的家族名是「霞鶩文楷」（繁体名，见 `textbook-theme.typ` 注释），别改成英文名。
- 样张里公式框/例题框的标题与边框有轻微压线，换了字体后的副作用，归 T03。
