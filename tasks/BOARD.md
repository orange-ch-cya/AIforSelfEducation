# 任务板

> GitHub Issue 是事实源，本表是索引。认领后在这里和 Issue 两边都更新。

当前阶段：**M0 打通**（模板样张 + 转换器 + 服务器上线），先跑通一人一章的闭环。

## 轮值整合者

| 周次 | 整合者 | 责任 |
|---|---|---|
| 第 1 周 | 待定 | 裁决分歧、合并 PR、`main` 永远可编译 |

轮值方式：三人按字母序轮换，每周一换人，写进这里。

## 就绪任务

| ID | 任务 | 角色 | 写入范围 | 依赖 | 状态 | 认领 |
|---|---|---|---|---|---|---|
| T01 | 建 GitHub 私有仓库、邀请三人、开分支保护 | 运维 | 无（外部） | — | ready | — |
| T02 | 服务器部署构建/预览栈，跑通自动编译 | 运维 | `server/` | T01 | ready | — |
| T03 | 模板样张定稿：修标题压线，补 4 页样张 | 设计 | `template/` `content/_smoke.typ` | — | ready | — |
| T04 | `tools/build.py` + `tools/qa.py` 跑通 | 工具 | `tools/` | — | done | — |
| T05 | 来源登记格式 `sources/registry.jsonl` + 抓取脚本 | Scout | `sources/` `tools/fetch_src.py` | — | ready | — |
| T06 | 第 1 章大纲 + 断言表（G2 闸门，需人类批准） | 架构 | `blueprint/ch01.md` | T05 | ready | — |
| T07 | `tools/md2typ` 转换器（实验分支，不阻塞写作） | 工具 | `tools/md2typ.py` | — | ready | — |
| T08 | 角色卡外置：把 `registry.typ` 的 6 个角色抽成可配置 | 设计 | `template/registry.typ` `template/characters/` | T03 | ready | — |
| T09 | 术语表首版（20 个词） | 内容 | `content/术语表.typ` | T06 | blocked | — |

## 已完成

| ID | 任务 | 产出 | 验收 |
|---|---|---|---|
| T00 | 模板移植到本机字体并验证编译 | `template/textbook-theme.typ`、`output/smoke.pdf` | 992×1403 PNG 人工看过，无缺字 |
| T04 | 构建与检查脚本 | `tools/build.py`、`tools/qa.py` | 本机跑通，1 篇编译 0.2s |
| T10 | 协作基建 | `README` `CONTRIBUTING` `AGENTS` `server/` `.github/` | 文档与脚本落地；GitHub/服务器尚未实机验证 |

## 规则

- 认领：Issue 上加 `status:claimed` + assignee，本表「认领」列填名字。
- 超过 48 小时无进展：服务器巡检把 Issue 标 `status:stale`，任何人可回收。
- 阻塞：依赖没完成就标 `blocked`，写清等谁。
- 不在这里建新任务：先在 Issue 里建，再回来登记一行。
