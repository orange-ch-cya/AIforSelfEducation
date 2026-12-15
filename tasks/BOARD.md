# 任务板

> GitHub Issue 是事实源，本表是索引。GitHub 仓库建好前（T01），本表就是唯一事实源；认领后两边都更新。

当前阶段：**M1.5-R2 第 0 章已按用户反馈重写为实操入门章** —— 第 0 章《先会问，再会干：从豆包到 WorkBuddy》**8 页 + 3 张配图**（`content/ch00.typ`、`assets/images/ch00/`、`blueprint/ch00.md`、claims C0.1–C0.32、`review/ch00-审阅记录.md`），来源 **28 条**（新增 src-0023–0028：豆包 App Store 页、WorkBuddy 官方文档 4 篇、腾讯云教程）；第 1 章保持 7 页、仅章导言交叉引用措辞更新。PR #16（Issue #15）合并与服务器构建结果见 T15。待用户人审签字与 G1 抽查 3 条后进入 M2。定义见 [FRAMEWORK.md](../FRAMEWORK.md) §10。

> **多人协作：已挂起（2026-12-14 用户指示）**。B/C 邀请保留未撤回；真人双账号 review、轮值交接、CODEOWNERS 生效等暂停推进，不阻塞单人开发。恢复时按 [docs/repo-setup.md](../docs/repo-setup.md) 继续并收紧 `enforce_admins`。挂起期间仍走「分支 → PR → CI → 合并」，合并由 owner 执行。

## 名册

| 代号 | 名字 | GitHub | 备注 |
|---|---|---|---|
| A | siriseesea | @siriseesea | 第 1 周轮值整合者 |
| B | 小黑 | @MarkMilk | 贡献者 |
| C | 橙子姐姐 | @orange-ch-cya | 贡献者、仓库 owner |

> 名册保留作恢复用；挂起期间实际由 C（@orange-ch-cya）单人推进。

## 轮值整合者

| 周次 | 整合者 | 责任 |
|---|---|---|
| 第 1 周（2026-12-13 起） | A=siriseesea | 裁决分歧、合并 PR、保证 `main` 可编译 |

轮值方式：A→B→C 顺序轮换，每周一换人；实际值以本表为准，与 AGENTS.md §四 一致。**多人协作挂起期间（2026-12-14 起）轮值暂停**，由 C（@orange-ch-cya，owner）负责合并与 `main` 可编译。

## 任务

状态词：`ready` 可领 / `claimed` 已认领 / `partial` 半成品 / `blocked` 依赖未完成 / `done` 已验证合并。**依赖未完成必须标 `blocked`，不能标 `ready`。**

| ID | 任务 | 角色 | 写入范围 | 依赖 | 状态 | 负责人 |
|---|---|---|---|---|---|---|
| T01 | 建 GitHub 仓库 `orange-ch-cya/AIforSelfEducation`、邀请三人、开分支保护 | 运维 | 无（外部） | — | blocked（挂起）：仓库已建（2026-12-13）并转公开（为启用分支保护，ADR 0003）、16 标签已建、保护已启用（strict `build` + 1 review，admin 可绕过）、服务器只读 deploy key 已加；B/C 邀请待接受、真人双账号 review 未验证；2026-12-14 起多人协作挂起，邀请未撤回，恢复后再接受 | lead |
| T02 | 服务器部署构建/预览栈，跑通自动编译 | 运维 | `server/` | T01 | done：2026-12-13 部署完成，`healthcheck.sh` 9 项全绿（预览 `127.0.0.1:8081`，Tailscale 未装）；带正文构建已验证（M0 4 页、M1 7 页） | lead |
| T03 | 模板样张定稿：修标题压线，补 4 页样张 | 设计 | `template/` `content/_smoke.typ` | — | ready | — |
| T04 | `tools/build.py` + `tools/qa.py` + `tools/ci_check.py` | 工具 | `tools/` | — | partial：build/ci_check 可用，qa 覆盖结构/引用登记/术语等 8 项；§7 的引用正确性、版式溢出、页数偏差未实现 | — |
| T05 | 来源登记格式 `sources/registry.jsonl` + 抓取脚本 | Scout | `sources/` `tools/fetch_src.py` | — | partial：registry 已登记 **28 条**（src-0002–0028，全部带快照与 sha256，`ci_check` 通过；scout-m1 补 9 条 + `sources/scout-m1.md`，scout-ch0 补 6 条 + `sources/scout-ch0.md`，scout-ch0r 补 6 条 + `sources/scout-ch0r.md`）；抓取脚本未写 | lead |
| T06 | 大纲 + 断言表（G2 闸门，需人类批准） | 架构 | `blueprint/` | T05 | done：G2 用户 2026-12-14 确认（「G2 确认」`m01210`）；`syllabus.md` 已记录放行与来源 22 条；`claims.md` C0.1–C0.23、C1.1–C1.27；`blueprint/ch01.md`、`blueprint/ch00.md`；M1.5 第 0 章经用户 `m01476` 三问确认；第 2–6 章仅保留草案待 M2 | lead |
| T07 | `tools/md2typ` 转换器（实验分支，不阻塞写作） | 工具 | `tools/md2typ.py` | — | ready | — |
| T08 | 角色卡外置：把 `registry.typ` 的 6 个角色抽成可配置 | 设计 | `template/registry.typ` `template/characters/` | T03 | blocked | — |
| T09 | 术语表首版（20 个词） | 内容 | `content/术语表.typ` | T06 | blocked | — |
| T11 | 协作脊柱演练 | 演练 | 无（不改正式文件） | T01、T02 | blocked（挂起）：2026-12-13 完成单账号双分支演练（并行 PR、CI、审批门槛、合并、服务器构建到该提交）；2026-12-14 PR #6 合并后服务器自动构建第 1 章样张（4 页，预览 HTTP 200）；M1 PR #10 合并后自动构建 7 页（`8d1196e`，预览 HTTP 200）；M1.5 PR #13 合并后自动构建 13 页（`c70be8a`，ch00 6 页 + ch01 7 页，预览 HTTP 200）；2026-12-15 PR #16 合并后自动构建 15 页（`9a8ea4c`，ch00 8 页 + ch01 7 页，预览 HTTP 200）；真人双账号 review 待邀请接受后补；2026-12-14 起多人协作挂起，恢复后补 | lead（主代理） |
| T12 | M0 第 1 章样张（从方向生产试点） | 内容 | `content/ch01.typ` `project.yaml` | T05、T06 | done：PR #6 合并（`6984d10`）；本地 build 4 页 / QA 7 PASS+1 SKIP / PNG 逐页看过；合并后服务器自动构建 `ch01.pdf` 4 页、`status.json` 记录该提交、预览经 SSH 隧道 HTTP 200 | lead |
| T13 | M1 第 1 章完整章节：扩写 7 页 + 来源 16 条 + 审阅记录 | 内容 | `content/ch01.typ` `blueprint/` `review/` `.github/workflows/ci.yml` | T05、T06 | done：Issue #9 → PR #10 合并（`8d1196e`）；PR CI `success`（run 49299919878，34s，已去 `--allow-empty`）；7 页 / QA 7 PASS+1 SKIP / `ci_check` 通过；来源 16 条；服务器自动构建 `ch01.pdf` 7 页 440KB、`status.json` 记录 `8d1196e`、预览 HTTP 200、healthcheck 9/9；人审签字与 G1 抽查待用户 | lead |
| T14 | M1.5 第 0 章 Agent 扫盲入口章：6 页 + 来源 22 条 + 审阅记录 | 内容 | `content/ch00.typ` `content/ch01.typ`(仅导言) `blueprint/` `review/` `sources/registry.jsonl` `README.md` `FRAMEWORK.md` `tasks/BOARD.md` | T05、T06 | done（已被 T15 重写取代）：Issue #12（已关闭）；PR #13 合并为 `c70be8a`；R1 为 6 页概念版，2026-12-15 用户反馈「太理论」→ 由 T15 重写 | lead |
| T15 | M1.5-R2 第 0 章重写：从豆包到 WorkBuddy 的实操入门（8 页 + 3 图 + 来源 28 条） | 内容 | `content/ch00.typ` `content/ch01.typ`(仅导言) `assets/images/ch00/` `blueprint/` `review/` `sources/` `README.md` `FRAMEWORK.md` `tasks/BOARD.md` | T05、T06 | done：Issue #15（已关闭）；分支 `m1.5/ch00-rewrite`，提交 `4028874`（正文+配图+来源）与 `3da8eef`（文档）；PR #16 合并为 `9a8ea4c`（squash）；CI：PR run `49547456032` pass 37s、push run `49547653798` pass 1m8s、main run `49547960526` success 35s；`content/ch00.typ` 8 页 1,095,795B（3 张配图）、`content/ch01.typ` 7 页 456,398B（仅导言交叉引用），`qa.py` 7 PASS+1 SKIP（24 引用 id、15 页），`ci_check` 通过（28 条来源）；服务器自动构建 `9a8ea4c21db5`（2026-12-15 21:12:39）：15 页，ch00 8 页 1067.1KB、ch01 7 页 442.8KB，预览 `/main/ch00.pdf` HTTP 200（1,092,733B）、`/main/ch01.pdf` HTTP 200（453,417B），`healthcheck.sh` 9/9 通过；待用户 G1 抽查 3 条 + 人审签字 | lead |

**T11 验收**：两名贡献者在不同机器上并行改互不重叠的文件 → 各自开 PR → CI 通过 → 互相 review → 当周整合者合并 → 服务器预览出现最新提交。演练可用临时分支和临时文件，结束后清理。

## 已完成

| ID | 任务 | 产出 | 验收 |
|---|---|---|---|
| T00 | 模板移植到本机字体并验证编译 | `template/textbook-theme.typ`、`output/smoke.pdf` | 992×1403 PNG 人工看过，无缺字；本机 0 warning 编译 |
| T10 | 协作基建 | `README` `CONTRIBUTING` `AGENTS` `server/` `.github/` | 文档与脚本落地；GitHub CI 与服务器部署均已实机验证（2026-12-13） |

## 规则

- 认领：Issue 上加 `status:claimed` + assignee，本表「负责人」列填名字；没装 `gh` 就在网页上做（见 AGENTS.md §一）。
- 超过 48 小时无进展：当周整合者在 Issue 标 `status:stale` 或评论提醒，任何人可回收。服务器只读（deploy key 不能写），不要指望服务器改 Issue/BOARD。
- 阻塞：依赖没完成就标 `blocked`，写清等谁；依赖完成后才改 `ready`。
- 不在这里建新任务：先在 Issue 里建，再回来登记一行；GitHub 仓库建好前，先在本表加行并在会话里说明。
