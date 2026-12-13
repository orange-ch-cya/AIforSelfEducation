# AI 教材协作工程

把任意一门教材，按 AI学 的版式与语气重排成「有角色、有情境、有小结」的书。
设计稿见 [FRAMEWORK.md](FRAMEWORK.md)。当前仓库包含：**已验证可编译的论文级模板**、协作流程、常驻构建服务器。

## 三个人的最小闭环

每人一台机器，一台常驻小服务器（Docker）。

1. 仓库：GitHub 私有仓库（三人被邀请为 collaborator）。
2. 本地：`git clone` → 装 Typst（或直接用 `vendor/typst`）→ 领任务 → 写 → 提交分支 → PR。
3. 闸门：CI 编译通过 + QA 通过 + 1 人 review → 合并 `main`。
4. 服务器：每 5 分钟拉 `main`，编译、检查、把 PDF 发到预览站；坏了没通知就自己看预览站。
5. 预览：`http://<tailscale-host>:8080/`（只在虚拟内网里可达，不对公网开放）。

## 目录

| 路径 | 用途 | 谁能改 |
|---|---|---|
| `content/` | 章节正文，一章一文件，按 `chNN/` 分目录 | 该章 owner |
| `template/` | 版式主题（1464 行，已改本机字体） | 需 PR + review |
| `assets/` | 图标、插图（>2 MB 走 Git LFS） | 题材 owner |
| `sources/` | 来源登记 `registry.jsonl` + 抓取快照 | Scout |
| `decisions/` | ADR：为什么这样决定 | 任何人，合并即生效 |
| `tasks/` | 任务板（真状态在 GitHub Issues） | 服务器巡检维护 |
| `tools/` | 构建、QA、转换器 | 需 PR + review |
| `server/` | 常驻构建/预览服务（Docker Compose） | 运维负责人 |
| `output/` | 本地构建产物，**不进 git** | — |

## 命令

```bash
# 新机器第一次：下 typst + 检查字体
bash tools/install.sh

# 编译单篇（开发用，秒级）
./vendor/typst compile --root . content/第一章.typ output/ch01.pdf

# 全量编译 + 检查
python3 tools/build.py
python3 tools/qa.py

# 渲染成图片看版式
./vendor/typst compile --root . --format png --ppi 120 content/_smoke.typ output/smoke-{p}.png
```

`vendor/typst` 是 Linux x86_64 单文件二进制（v0.15.1）。其他平台：`cargo install typst-cli` 或从 GitHub Releases 下对应版本，版本号必须一致。

## 协作读这三份

- [CONTRIBUTING.md](CONTRIBUTING.md)：分支、提交、评审、合并、资产规则。
- [AGENTS.md](AGENTS.md)：agent 怎么领活、怎么分工、怎么决策、怎么交接。
- [tasks/BOARD.md](tasks/BOARD.md)：现在有哪些活。

## 已知限制（别当成已做到）

- **GitHub 仓库还没建**：本机没有 `gh`，创建私有仓库、邀请三人、开分支保护要手动做（见 CONTRIBUTING「第一次开机」）。
- **服务器没部署**：`server/` 的 Dockerfile/compose 只做了配置，`poll.py` 已在本机用假仓库实测（成功/失败/增量三种情况都跑过），但**镜像没构建过**（本机 Docker daemon 未启动）。
- **CI 没在 GitHub 上跑过**，只校验了 YAML 语法。
- 凯体用的是标准版霞鹜文楷，它在 Typst 里的家族名是「霞鶩文楷」（繁体名，见 `textbook-theme.typ` 注释），别改成英文名。
- 样张里公式框/例题框的标题与边框有轻微压线，换了字体后的副作用，归 T03。
