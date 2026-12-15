# AI-learn 生产框架（设计稿 v0.1）

> 状态：**设计稿 v0.1**。模板已在本机 0 warning 编译通过（`output/smoke.pdf`，PNG 人工看过版式）；协作层文档已落地（README / CONTRIBUTING / AGENTS / server），GitHub 仓库、CI、服务器部署已于 2026-12-13 实机跑通，第 1 章 4 页样张于 2026-12-14 产出——见 §13「当前实现状态」。
> 与本文有出入时，以 `decisions/` 下的 ADR 为准。ADR 0001：v0 阶段正文**直接写 Typst**。ADR 0002（内容契约 v0）：Markdown 中间层冻结到 `md2typ` 实验；组件白名单唯一事实源 = §4.4。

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

## 3. 目录骨架（目标态）

下表是目标目录；当前实际实现见 §13，未落地部分不要当成已有能力。

```
AI-learn/
├─ FRAMEWORK.md              # 本文件
├─ project.yaml              # 项目元信息（方向/读者/深度/许可）
├─ blueprint/
│  ├─ syllabus.md            # 大纲：章节树 + 每节学习目标
│  └─ claims.md              # 断言表：每节要讲的关键事实 + 来源 id
├─ sources/
│  ├─ registry.jsonl         # 来源登记（一行一个）
│  └─ snapshots/             # 正文快照（大文件，gitignore）
├─ content/
│  └─ chNN.typ               # 章节正文（v0 直接写 Typst，一章一文件）
├─ review/
│  └─ chNN.review.json       # 机器审校结果
├─ template/
│  ├─ textbook-theme.typ     # 从 AI-Xue 移植（MIT），已换 Linux 字体
│  └─ registry.typ           # 角色卡/符号表（需参数化）
├─ tools/
│  ├─ build.py               # 编译 content/**/*.typ → output/
│  ├─ ingest.py              # 抓取 + 快照 + 登记
│  ├─ md2typ.py              # 中间层 → Typst
│  ├─ qa.py                  # 占位词/套版/绝对路径检查（雏形）
│  └─ review.py              # 机器审校
├─ assets/
│  └─ figures/               # 图表源码（matplotlib .py）与产物
├─ decisions/                # ADR：为什么这样决定（合并即生效）
├─ server/                   # 常驻构建/预览服务（Docker Compose，2026-12-13 已部署）
├─ .github/                  # CI 配置（GitHub Actions，已验证）
├─ output/                   # 生成物（PDF/PNG），gitignore
└─ tasks/                    # 任务板 BOARD.md；会话内用 DSH team task
```

---

## 4. 核心契约

### 4.1 project.yaml（尚未创建）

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
{"id":"src-0001","title":"来源标题","url":"https://...","fetched_at":"2026-12-13","sha256":"<快照文件哈希>","kind":"repo|paper|doc|news|book|video|other","snapshot":"snapshots/src-0001.md","used_in":["content/ch01.typ"]}
```

规则：
- 字段以 `sources/README.md` 为唯一事实源，本节不另立字段；许可信息写在来源说明/快照里，registry 暂无 `license` 字段。
- 实际登记在用 `snapshot`（快照相对路径），`sources/README.md` 的字段表还没列出它，补表归 T05。
- `id` 只增不改；同一 URL 重抓生成新快照并更新 `fetched_at`，旧 id 作废时标 `retired`。
- 低可信来源（个人博客等）只能用于"背景"，不能支撑定量断言。
- 未登记的来源不允许出现在正文引用里。

### 4.3 中间层 Markdown 协议（v0 冻结）

> 状态：v0 **冻结**（ADR 0001/0002）。正文直接写 Typst，本节只作为 `tools/md2typ` 实验的输入协议，不阻塞写作、不作为 PR 门槛；启用须先开新 ADR。
>
> 本节的稳定级与 §4.4 是同一份分类，**组件白名单以 §4.4 为准**。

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

来自 `textbook-theme.typ`（1467 行）的导出组件，按稳定级划分。**本节是组件白名单的唯一事实源**；README / CONTRIBUTING / AGENTS 只引用，不再复制清单：

- **stable**（内容 PR 可用，签名冻结）：`renjiao-book` `p` `sub-heading` `chapter-opener` `sec-title` `section-intro-panel` `outline-box` `example-box` `side-note` `science-walk` `lab-header` `lab-sub` `practice-sub` `tf-q` `mc-q` `renjiao-table` `blend-figure` `photo-figure`
- **experimental**（可改，改动需公告）：`theorem-box` `dialogue-strip` `discussion-box` `info-card` `half-split` `spread-block` `figure-aside` `flow-diagram` `hero-spread` `method-review-box` `rounded-section-panel` `section-lead`
- **书籍级**（排版 PR 专用，内容 PR 禁用）：`book-cover` `inner-title-page` `copyright-page` `renjiao-toc-banner` `toc-chapter` `toc-front-row`
- **内部**（不对外暴露）：`accent-*` `col-badge` `pg-at` `toc-dots` `smart-image`

规则：内容 PR 只能调用 stable；experimental 用之前先在 issue 里确认，并同步更新本节的稳定级；书籍级与内部函数只有排版负责人能动。

### 4.5 任务卡格式

与 DSH 的 `team_task_*` 字段对齐：

```yaml
id: W-CH03
role: writer
subject: "写第 3 章：推理时的算力账"
scope_write: [content/ch03.typ]
scope_read: [project.yaml, blueprint/syllabus.md, blueprint/claims.md, sources/registry.jsonl]
accept:
  - "python3 tools/build.py 通过（本章 PDF 生成）"
  - "python3 tools/qa.py 零 ERROR"
  - "review/ch03.review.json 结果 pass（review.py 未实现前由人审在 PR 里签注）"
  - "本章无引用断言 = 0"
forbidden: [template/, blueprint/, content/ 下其他章, assets/fonts]
```

`blocked_by` 规则：writer 依赖该章 claims 已批准；reviewer 依赖 writer 的 content 完成。

### 4.6 审校报告 `review/chNN.review.json`（目标格式，review.py 尚未实现）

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
| Writer 写作 | syllabus + claims + registry | content/chNN.typ | 其他章、模板 |
| Reviewer 审校 | content + registry（**不看 writer 过程**） | review JSON | content/（只报不改） |
| Editor 组装 | 全部 content | PDF + QA 报告 | 正文语义 |

流水线：`G1 源 → G2 大纲 → 并行写作 → 并行审校 → 组装 → 人审 → 发布`

---

## 6. 阶段闸门

| 闸门 | 通过条件 | 谁放行 |
|---|---|---|
| G0 立项 | project.yaml 写完、方向一句话可复述 | 人 |
| G1 源清单 | ≥ 15 条登记，URL/抓取时间齐全，许可写在快照或来源说明里，人抽查 3 条能打开 | 人（5 分钟） |
| G2 大纲 | 章节树 + 每节目标 + 断言表，人认可教学顺序 | 人 |
| G3 成稿 | 全部章节 qa.py 零 ERROR（CI 自动）；review 尚未自动化，由人审补 | CI + 人 |
| G4 发布 | 人通读一遍、签署 signoff | 人（唯一发布权） |

**没有 G2 不许开写**。这是防结构漂移的主要手段。

---

## 7. 质量硬指标

以下为验收目标；当前 `tools/qa.py` 覆盖正文存在/构建产物页数/占位词/章首结构/引用登记/术语一致性/绝对路径/正文长度（见 §9），引用正确性抽检、版式溢出、页数偏差、例题自测仍靠人审。

- 正文事实句无引用数 = 0
- 引用回源抽检 ≥ 20%，错引率 ≤ 2%，超过整章退回
- 术语表命中率 100%（术语表单独文件，改动需 review）
- 每节至少 1 个例题或自测
- 实际页数与大纲预估偏差 ≤ ±15%
- 每章必须能通过 `tools/build.py` 编译、`tools/qa.py` 零 ERROR；版式溢出与缺图检查目标进 qa，当前靠人审

---

## 8. 分布式协作规则（形态 A：各自本地跑 agent）

- 每人 clone 仓库，本地跑 agent；只提交 `content/**/*.typ`、`sources/registry.jsonl` 增量、`assets/figures/*.py`。
- `output/`、`sources/snapshots/` 不入库；CI 统一构建，把预览 PDF 作为 artifact 贴回 PR。
- **一章一文件**；同一时刻一个文件只有一个 owner。
- **全局文件单人独占**：术语表、project.yaml、template/ 由当周整合者指定 owner 独占，别人只能提 issue。
- 并行上限 8 章（对应 8 个 agent 并发），再多就加 integrator 而不是加 writer。
- 合并口只有一个：integrator 负责合 PR、跑全量 QA、打版本号。

---

## 9. 工具链（实际状态）

| 命令 | 作用 | 状态 |
|---|---|---|
| `python3 tools/ci_check.py` | 仓库不变量：必需文件、registry JSON/sha256、禁用路径、正文 import 路径 | 已可用 |
| `python3 tools/build.py` | 递归编译 `content/**/*.typ` → `output/*.pdf` | 已可用 |
| `python3 tools/qa.py` | 8 项内容检查：正文存在/产物页数/占位词/章首结构/引用登记/术语/绝对路径/正文长度 | 已可用（§7 的引用正确性、版式溢出、页数偏差未实现） |
| `python3 tools/ingest.py --url U --kind paper` | 抓取、快照、登记 | 未实现 |
| `python3 tools/md2typ.py content/ch03.md` | 中间层转 Typst | 未实现（实验） |
| `python3 tools/review.py content/ch03.typ` | 机器审校 | 未实现 |

依赖：typst 二进制（由 `tools/install.sh` 获取到 `vendor/typst`，v0.15.1）、Python 3.10+、matplotlib（图表，未用上）。

---

## 10. 里程碑

| 阶段 | 内容 | 验收物 |
|---|---|---|
| M0 | 打通最小闭环（三步）：① 4 页真实章节 ② `md2typ` 实验转换器（不阻塞写作）③ 服务器构建出预览 | 真实章节 PDF + 可访问的预览地址 |
| M1 | 一章完整章节：G1 源清单、G2 大纲放行后成稿，`qa.py` 零 ERROR | 一章 PDF + 人审记录 |
| M2 | 4 个 agent 并行 4 章、模板冻结 | 40 页小册 |
| M3 | 发布流程：打 tag、人审 signoff、对外分发 | 可对外分发的书 |

**G0–G4 与 M0–M3 的对应**

| 闸门 | 对应里程碑 | 说明 |
|---|---|---|
| G0 立项 | M0 入口 | `project.yaml` 与方向先过 G0 |
| G1 源清单 / G2 大纲 | M0 样张 / M1 入口 | M0 的 4 页真实章节也只写已登记来源、只写已放行的大纲；G2 未放行不写正文 |
| G3 成稿 | M2 出口 | 全部章节 `qa.py` 零 ERROR、review 人审通过才进入 M3 |
| G4 发布 | M3 出口 | 人审 signoff 是唯一发布闸门 |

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
> 本轮任务：M0（定义见 §10）—— 用 `template/textbook-theme.typ` 出一份 4 页**真实章节**样张，写 `tools/md2typ.py` 支持 `:::opener` `:::section` `:::example` `:::aside` 四个块（实验，不阻塞写作），服务器预览按 T02 走。
> 写入范围：`content/` `tools/` `output/`。禁止改 `template/`、`FRAMEWORK.md`、`decisions/`（模板类任务另开任务卡，如 T03）。
> 验收：`vendor/typst compile` 出 PDF，中文字形正常、公式不塌、页面无溢出。
> 完成后回报：改了什么文件、编译输出路径、未验证项。

---

## 13. 当前实现状态（2026-12-14）

截至 2026-12-14，能用「已做 / 未验证 / 未做」三栏说清，不夸大：

**已做（实机验证）**

- 本地 git 仓库 + GitHub 公开仓库 `orange-ch-cya/AIforSelfEducation`，`main` 已推送；`main` 分支保护已启用：必须 PR、1 个 approval、`build` 检查通过、禁 force push（`enforce_admins=false`，owner 可用 `--admin` 绕过）。
- CI（`.github/workflows/ci.yml`）已验证：`main` 首推、PR 成功、PR 编译失败（负向测试被 `build` 拦，PR 卡在 `REVIEW_REQUIRED`）、PR 重新触发；以及 M1 去掉 `--allow-empty` 后的 PR/main 构建（空内容将直接失败）；单次 30–40s。
- 协作脊柱演练（T11）：两个分支并行改互不重叠文件 → 两个 PR → CI → 合并 → 服务器构建到该提交。因只有一个 GitHub 账号，review 用 `--admin` 代替，真人双账号 review 未验证。
- 服务器 CH4（Ubuntu 26.04，Docker 29）已部署：只读 deploy key → 宿主 systemd 定时 fetch → builder 轮询 → `git archive` → typst 编译 → 原子发布；`healthcheck.sh` 9 项全绿，SSH 隧道访问 `127.0.0.1:8081` 验证过。镜像在服务器本地构建（ADR 0003）。
- 内容生产线 M1（2026-12-14）：G2 用户确认（「G2 确认」`m01210`）；G1 来源补足到 **16 条**（src-0002–src-0016 快照 + sha256，`sources/scout-m1.md` 事实笔记）；第 1 章由 4 页样张扩为 **7 页完整章节**（`content/ch01.typ`，`blueprint/ch01.md`，claims C1.1–C1.27，`review/ch01.review.json` + `review/ch01-审阅记录.md`）；本地 `ci_check` 通过、`build.py` 7 页 0 warning、`qa.py` 7 PASS / 1 SKIP、渲染 PNG 逐页看过。
- 内容生产线 M1.5（2026-12-14 晚）：用户提出「需要第0章agent扫盲」`m01476`，三问确认第 0 章独立成章、放最前、约 5 页、内容为概念+实用习惯+小练习+产品与工具例子，第 1 章保持原样只加交叉引用；G1 来源补到 **22 条**（scout-ch0 补 src-0017–src-0022 快照 + sha256，`sources/scout-ch0.md` 事实笔记）；第 0 章 **6 页**（`content/ch00.typ`，`blueprint/ch00.md`，claims C0.1–C0.23，`review/ch00.review.json` + `review/ch00-审阅记录.md`）；第 1 章导言加交叉引用、正文未改；本地 `ci_check` 通过、`build.py` 2 篇 13 页 0 warning、`qa.py` 7 PASS / 1 SKIP（21 个引用 id）、逐页 PNG 看过；PR #13 合并为 `c70be8a`（Issue #12 关闭；PR CI run 49305509042 pass、main CI run 49305828094 success）；服务器自动构建 `c70be8a64a13`（13 页：ch00 6 页 398.2 KB、ch01 7 页 442.2 KB），预览 `http://127.0.0.1:8081/main/ch00.pdf` HTTP 200、`healthcheck.sh` 全部通过（2026-12-14 22:12）。
- 内容生产线 M1.5-R2（2026-12-15）：用户反馈 R1「太理论、泛泛而谈」，要求从最简单的对话式 AI 切入、以豆包为例开始、后面讲 Agent 用 WorkBuddy，可上网找资料与图片（`m01862`–`m01863`）；第 0 章重写为 **8 页实操入门章《先会问，再会干：从豆包到 WorkBuddy》**（`content/ch00.typ`，`blueprint/ch00.md`，claims C0.1–C0.32，`review/ch00.review.json` + `review/ch00-审阅记录.md`），3 张合成配图（`assets/images/ch00/`，来源与版权见该目录 README）；G1 来源补到 **28 条**（scout-ch0r 补 src-0023–src-0028：豆包 App Store 页、WorkBuddy 官方文档 4 篇、腾讯云社区教程，`sources/scout-ch0r.md` 事实笔记）；第 1 章仍 7 页、仅导言交叉引用改为新版第 0 章描述且正文未改（7 页 456,398 B）；本地 `ci_check` 通过、`build.py` ch00 8 页 1,095,795 B + ch01 7 页 456,398 B（0 warning）、`qa.py` 7 PASS / 1 SKIP（24 个引用 id、15 页）、逐页 PNG 看过；PR #16 合并为 `9a8ea4c`（2026-12-15 21:11；Issue #15 关闭；PR CI run 49547456032 pass 37s、push run 49547653798 pass 1m8s、main run 49547960526 success 35s）；服务器自动构建 `9a8ea4c21db5`（2026-12-15 21:12:39）：15 页，ch00 8 页 1067.1 KB、ch01 7 页 442.8 KB，预览 `http://127.0.0.1:8081/main/ch00.pdf` HTTP 200（1,092,733 B）、`main/ch01.pdf` HTTP 200（453,417 B），`healthcheck.sh` 全部通过（2026-12-15 21:13）。
- 带真实正文的全链路：M0 样张 PR #6 合并（`6984d10`）→ 服务器自动构建 4 页 `ch01.pdf` 并 HTTP 200；M1 第 1 章 PR #10 合并（`8d1196e`）→ main CI `success`（run 49300079625）→ 服务器自动同步并构建 `ch01.pdf` 7 页 440 KB → `status.json` 记录 `8d1196e259ad` → 预览 `http://127.0.0.1:8081/main/ch01.pdf` HTTP 200、`healthcheck.sh` 9/9 通过（2026-12-14 21:43）。
- `template/textbook-theme.typ`（1467 行）本机 **0 warning** 编译通过；`tools/install.sh`、`build.py`、`qa.py`、`ci_check.py` 均可用。§7 的引用正确性抽检、版式溢出、页数偏差仍未自动检查（靠人审）。

**未验证**

- 真人双账号协作 / 独立评审：B/C（@siriseesea、@MarkMilk）邀请已发待接受；CODEOWNERS 目前只有 `@orange-ch-cya`；多人协作 2026-12-14 起挂起，待恢复。
- G1 人抽查 3 条来源链接、M1 / M1.5 人审签字：待用户执行（清单见 `review/ch01-审阅记录.md`、`review/ch00-审阅记录.md`）。
- Tailscale / 内网穿透：服务器未装 Tailscale，预览只绑回环，靠 SSH 隧道访问；虚拟内网访问未验证。
- 长时间运行稳定性（builder 守护、宿主同步服务）与并发冲突场景还没经历过真实使用。
- 第 2–6 章大纲细化与正文：G2 只放行方向、读者定位与第 1 章，第 2–6 章为草案。

**未做**

- `tools/md2typ.py`、`tools/ingest.py`、`tools/review.py`、抓取脚本都还未写；术语表（T09）、角色卡外置（T08）未开始。
- G3 成稿评审、G4 发布未开始（M2 / M3）。
- 多人协作挂起中（T01/T11 blocked），恢复前由 C（owner）单人合 PR。

因此当前阶段是 **M1.5-R2 内容侧完成**：第 0 章 8 页实操入门章（3 张配图，含豆包与 WorkBuddy）+ 第 1 章 7 页完整章节 + 28 条来源 + 两份审阅记录已产出（第 0 章 R2 由 PR #16 合并上线，见 T15），协作/构建/预览链路可用；待用户人审签字与 G1 抽查后进入 M2。M0/M1 定义见 §10，任务与依赖见 `tasks/BOARD.md`。

---

## 附录 A：已知风险与现状（2026-12-13）

1. 模板 1467 行里混着 AI学 专属内容（封面文案、角色卡、版权页），换教材会露出别人的书名——角色卡外置归 T08，其余参数化方案未定。
2. 字体已装好，模板在本机 **0 warning 编译**（`output/smoke.pdf`，PNG 人工看过）；CI 与服务器带正文构建已在 M0/M1 验证（更新于 2026-12-14，见 §13）。
3. `registry.typ` 的 6 个拟人角色是 AI学 专属，其他教材没有对应内容；角色系统需要外置成可配置（T08）。
4. 中间层块标记的嵌套规则尚未充分设计，复杂版式（双栏、图旁栏）可能表达不了；已冻结到 `md2typ` 实验（ADR 0002）。
5. 8 章并行时，术语表是全项目唯一的强耦合点，必须提前定死。
