# AI-learn 生产框架（设计稿 v0.1）

> 状态：**设计稿 v0.1**。模板已在本机编译通过（`output/smoke.pdf`，人工看过版式），协作层已落地（见 README / CONTRIBUTING / AGENTS / server）。
> 与本文有出入时，以 `decisions/` 下的 ADR 为准。当前 ADR 0001：v0 阶段正文**直接写 Typst**，第 4.3 节的 Markdown 中间层推迟到 `md2typ` 做出来之后再启用。

---

## 0. 一句话

输入一个**学习方向**，由多个 agent 自动采集公开知识源、构建大纲、写成栏目化教材，经机器审校 + 人工终审，输出 Typst 排版的 PDF；多名贡献者各自在本地跑 agent，通过 git 合并。

---

## 1. 定位与边界

**是**：一条内容生产线 —— 采集 → 大纲 → 写作 → 审校 → 排版 → 人审 → 发布。

**不是**：在线学习平台、题库系统、实时协同编辑器、自动发布器。

**边界**：
- 只抓公开可访问的来源（arXiv、GitHub、官方文档、开放教材、维基），登记许可与抓取时间；不碰盗版书库。
- 正文里每条事实断言必须能追溯到一个已登记来源。
- 人工终审是唯一的发布闸门，agent 无权直接发布。

---

## 2. 设计依据：这个项目会怎么死

| 失败模式 | 表现 | 对应机制 |
|---|---|---|
| 幻觉 | 编出一个不存在的论文/数字 | 出处优先：无引用断言为 0；审校抽检回源 |
| 来源漂移 | 链接失效、内容改版 | 抓取即快照 + sha256，正文引用快照版本 |
| 结构漂移 | 各章深浅不一、栏目乱用 | 大纲先行 + 闸门 G2，未批准不写正文 |
| 合并冲突 | 八个人改同一文件 | 一章一文件、写入范围隔离、全局文件单人独占 |
| 质量注水 | 字数堆砌、没有教学价值 | 硬指标 + 人审看教学顺序与可读性 |
| 算力误配 | 花大力气做分布式调度 | 编译只要 2–3 秒，分布式只用于并行与隔离 |

**核心判断**：这个项目的瓶颈是内容质量与一致性，不是算力。分布式只解决"多人并行 + 故障隔离"，不解决"写得对不对"。

---

## 3. 目录骨架

```
AI-learn/
├─ FRAMEWORK.md              # 本文件
├─ project.yaml              # 项目元信息（方向/读者/深度/许可）
├─ blueprint/
│  ├─ syllabus.md            # 大纲：章节树 + 每节学习目标
│  └─ claims.md              # 断言表：每节要讲的关键事实 + 来源 id
├─ sources/
│  ├─ registry.jsonl         # 来源登记（一行一个）
│  └─ cache/                 # 正文快照（大文件，gitignore）
├─ content/
│  └─ chNN.md                # 中间层 Markdown，唯一事实源
├─ review/
│  └─ chNN.review.json       # 机器审校结果
├─ template/
│  ├─ textbook-theme.typ     # 从 AI-Xue 移植（MIT），已换 Linux 字体
│  └─ registry.typ           # 角色卡/符号表（需参数化）
├─ tools/
│  ├─ ingest.py              # 抓取 + 快照 + 登记
│  ├─ md2typ.py              # 中间层 → Typst
│  ├─ qa.py                  # 编译 + 版式 + 引用检查
│  └─ review.py              # 机器审校
├─ assets/
│  └─ figures/               # 图表源码（matplotlib .py）与产物
├─ output/                   # 生成物（PDF/PNG），gitignore
└─ tasks/                    # 任务卡；或直接用 DSH team task 板
```

---

## 4. 核心契约

### 4.1 project.yaml

```yaml
direction: "大模型推理优化"      # 学习方向，一句话
audience: "高中/大学低年级"       # 目标读者，决定数学深度
depth: "概念+定量"                # 概念 / 概念+定量 / 工程实现
license: "CC-BY-NC-SA-4.0"       # 内容许可
template_version: "0.1"           # 模板 API 版本
schema_version: 1
```

### 4.2 来源登记 `sources/registry.jsonl`

```json
{"id":"src-0007","url":"https://arxiv.org/abs/xxxx","title":"...","kind":"paper|repo|doc|wiki|book","license":"arXiv-perpetual","fetched_at":"2026-12-13T15:00:00Z","sha256":"...","summary":"三句话摘要","trust":"high|medium|low"}
```

规则：
- `id` 只增不改；同一 URL 重抓生成新快照并更新 `fetched_at`，旧 id 作废时标 `retired`。
- `trust: low` 的来源只能用于"背景"，不能支撑定量断言。
- 未登记的来源不允许出现在正文引用里。

### 4.3 中间层 Markdown 协议

正文是普通 Markdown，外加**块标记**声明栏目类型。转换器只认这些标记。

```markdown
---
chapter: 3
title: 推理时的算力账
sources: [src-0007, src-0012]
---

:::opener {sections: ["预填充墙", "KV 缓存"], intro: "..."}
:::

:::section 1 预填充墙

:::focus {questions: ["为什么首 token 最慢？"], focus: ["二次方墙"]}
:::

正文段落。每个事实句后面挂引用[^src-0007]。

:::formula 律 注意力二次方墙
$ C_"attn" = O(L^2 d) $
:::

:::example 3.1 算一次 128k 上下文的显存
题目段落。
---
解答段落[^src-0012]。
:::

:::aside 相关信息
旁栏补充，术语或易错点。
:::
```

| 标记 | 映射到模板组件 | 稳定级 |
|---|---|---|
| `:::opener` | `chapter-opener` | stable |
| `:::section` | `sec-title` | stable |
| `:::focus` | `section-intro-panel` | stable |
| `:::formula` | `outline-box` | stable |
| `:::theorem` | `theorem-box` | experimental |
| `:::example` | `example-box` | stable |
| `:::aside` | `side-note` | stable |
| `:::dialog` | `dialogue-strip` | experimental |
| `:::lab` | `lab-header` + `lab-sub` | stable |
| `:::walk` | `science-walk` | stable |
| `:::figure` | `blend-figure` / `photo-figure` | stable |
| `:::table` | `renjiao-table` | stable |
| `:::quiz` | `practice-sub` + `tf-q` / `mc-q` | stable |
| 默认段落 | `p` | stable |

约束：
- 一块标记内不再嵌套同级别块（嵌套由转换器显式支持白名单：`:::example` 内允许段落和公式，不允许 `:::section`）。
- 引用格式 `[^src-XXXX]` 在转换器中变成脚注/尾注，同时进入 QA 的引用完整性检查。

### 4.4 模板 API 清单

来自 `textbook-theme.typ`（1464 行）的导出组件，按稳定级划分：

- **stable**（内容 PR 可用，签名冻结）：`renjiao-book` `p` `sub-heading` `chapter-opener` `sec-title` `section-intro-panel` `outline-box` `example-box` `side-note` `science-walk` `lab-header` `lab-sub` `practice-sub` `tf-q` `mc-q` `renjiao-table` `blend-figure` `photo-figure`
- **experimental**（可改，改动需公告）：`theorem-box` `dialogue-strip` `discussion-box` `info-card` `half-split` `spread-block` `figure-aside` `flow-diagram` `hero-spread` `method-review-box` `rounded-section-panel` `section-lead`
- **书籍级**（排版 PR 专用，内容 PR 禁用）：`book-cover` `inner-title-page` `copyright-page` `renjiao-toc-banner` `toc-chapter` `toc-front-row`
- **内部**（不对外暴露）：`accent-*` `col-badge` `pg-at` `toc-dots` `smart-image`

规则：内容 PR 只能调用 stable；experimental 用之前先在 issue 里确认；书籍级与内部函数只有排版负责人能动。

### 4.5 任务卡格式

与 DSH 的 `team_task_*` 字段对齐：

```yaml
id: W-CH03
role: writer
subject: "写第 3 章：推理时的算力账"
scope_write: [content/ch03.md]
scope_read: [project.yaml, blueprint/syllabus.md, blueprint/claims.md, sources/registry.jsonl]
accept:
  - "tools/qa.py content/ch03.md 零 ERROR"
  - "review/ch03.review.json 结果 pass"
  - "本章无引用断言 = 0"
forbidden: [template/, blueprint/, content/ 下其他章, assets/fonts]
```

`blocked_by` 规则：writer 依赖该章 claims 已批准；reviewer 依赖 writer 的 content 完成。

### 4.6 审校报告 `review/chNN.review.json`

```json
{"chapter":3,"verdict":"pass|fail","checks":{
 "compile":{"ok":true},
 "uncited_claims":{"count":0,"items":[]},
 "citation_spotcheck":{"sampled":12,"wrong":0,"errors":[]},
 "glossary":{"ok":true,"missing":[]},
 "figure_missing":{"count":0},
 "page_estimate":{"expected":8,"actual":9},
 "pedagogy":{"ok":true,"notes":["第 2 节缺例题"]}
}}
```

---

## 5. Agent 角色与流水线

| 角色 | 输入 | 产出 | 不能碰 |
|---|---|---|---|
| Scout 采集 | project.yaml | registry 增量 + 摘要 | content/ |
| Architect 大纲 | registry | syllabus.md + claims.md | content/ |
| Writer 写作 | syllabus + claims + registry | content/chNN.md | 其他章、模板 |
| Reviewer 审校 | content + registry（**不看 writer 过程**） | review JSON | content/（只报不改） |
| Editor 组装 | 全部 content | PDF + QA 报告 | 正文语义 |

流水线：`G1 源 → G2 大纲 → 并行写作 → 并行审校 → 组装 → 人审 → 发布`

---

## 6. 阶段闸门

| 闸门 | 通过条件 | 谁放行 |
|---|---|---|
| G0 立项 | project.yaml 写完、方向一句话可复述 | 人 |
| G1 源清单 | ≥ 15 条登记，许可与时间齐全，人抽查 3 条能打开 | 人（5 分钟） |
| G2 大纲 | 章节树 + 每节目标 + 断言表，人认可教学顺序 | 人 |
| G3 成稿 | 全部章节 qa.py 零 ERROR、review pass | CI 自动 |
| G4 发布 | 人通读一遍、签署 signoff | 人（唯一发布权） |

**没有 G2 不许开写**。这是防结构漂移的主要手段。

---

## 7. 质量硬指标

- 正文事实句无引用数 = 0
- 引用回源抽检 ≥ 20%，错引率 ≤ 2%，超过整章退回
- 术语表命中率 100%（术语表单独文件，改动需 review）
- 每节至少 1 个例题或自测
- 实际页数与大纲预估偏差 ≤ ±15%
- 每章必须能通过 `tools/qa.py` 编译 + 版式检查（无溢出、无缺图）

---

## 8. 分布式协作规则（形态 A：各自本地跑 agent）

- 每人 clone 仓库，本地跑 agent；只提交 `content/*.md`、`sources/registry.jsonl` 增量、`assets/figures/*.py`。
- `output/`、`sources/cache/` 不入库；CI 统一构建，把预览 PDF 作为 artifact 贴回 PR。
- **一章一文件**；同一时刻一个文件只有一个 owner。
- **全局文件单人独占**：术语表、project.yaml、template/ 由 integrator 负责，别人只能提 issue。
- 并行上限 8 章（对应 8 个 agent 并发），再多就加 integrator 而不是加 writer。
- 合并口只有一个：integrator 负责合 PR、跑全量 QA、打版本号。

---

## 9. 工具链（待实现）

| 命令 | 作用 | 输入 → 输出 |
|---|---|---|
| `python tools/ingest.py --url U --kind paper` | 抓取、快照、登记 | URL → registry 行 + cache 文件 |
| `python tools/md2typ.py content/ch03.md` | 中间层转 Typst | md → content/build/ch03.typ |
| `python tools/qa.py content/ch03.md` | 编译 + 引用 + 版式检查 | md → 退出码 + JSON |
| `python tools/review.py content/ch03.md` | 机器审校 | md + registry → review JSON |
| `python build.py` | 全量构建 | content → output/*.pdf |

依赖：typst 二进制（已下载在 `vendor/typst`，v0.15.1）、Python 3.10+、matplotlib（图表）。

---

## 10. 里程碑

| 阶段 | 内容 | 验收物 |
|---|---|---|
| M0 | 模板出样张、md2typ 打通 3 个组件 | 4 页 PDF |
| M1 | 协议补到 12 个组件、qa.py 可用 | 一章完整章节 |
| M2 | 4 个 agent 并行 4 章、模板冻结 | 40 页小册 |
| M3 | 多仓库 PR 流、CI、发布脚本 | 可对外分发的书 |

---

## 11. 明确不做

- 实时协同编辑（用 git 的批次合并）
- 自动发布（人审是硬闸门）
- 区块链/代币激励、去中心化存储
- 分布式调度器（算力不是瓶颈）
- 抓取盗版内容
- 追求 100% 全自动（目标是 agent 干 90%，人做 10% 的判断）

---

## 12. 启动协议（给新会话的 kickoff 模板）

> 你在 `/home/orange/AI-learn` 下工作。先读 `FRAMEWORK.md`。
> 本轮任务：M0 —— 用 `template/textbook-theme.typ` 出一份 4 页样张，并写 `tools/md2typ.py` 支持 `:::opener` `:::section` `:::example` `:::aside` 四个块。
> 写入范围：`content/` `tools/` `output/`。禁止改 `template/`、`FRAMEWORK.md`。
> 验收：`vendor/typst compile` 出 PDF，中文字形正常、公式不塌、页面无溢出。
> 完成后回报：改了什么文件、编译输出路径、未验证项。

---

## 附录 A：已知风险（实现前必须确认）

1. 模板 1464 行里混着 AI学 专属内容（封面文案、角色卡、版权页），换教材会露出别人的书名——参数化还是原样包一层，未定。
2. 模板字体已改为本机字体（Noto Serif/Sans CJK、霞鹜文楷），但**从未编译验证**。
3. `registry.typ` 的 6 个拟人角色是 AI学 专属，其他教材没有对应内容；角色系统需要外置成可配置。
4. 中间层块标记的嵌套规则尚未充分设计，复杂版式（双栏、图旁栏）可能表达不了。
5. 8 章并行时，术语表是全项目唯一的强耦合点，必须提前定死。
