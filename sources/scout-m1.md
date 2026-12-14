# M1 来源要点与可引用事实（scout-m1）

- 覆盖范围：`src-0008` ~ `src-0016`（共 9 条）
- 抓取日期：2026-12-14
- 快照文件：`sources/snapshots/src-0008.md` ~ `src-0016.md`；登记：`sources/registry.jsonl`
- 兜底情况：9 条全部用主链接抓取成功，未启用任何兜底 URL（0011 PDF 可直接下载；0015、0016 原页面可直接访问）。
- 使用提醒：下面的「可引用事实」只写快照里能核实的内容，并附原句。arXiv 快照为 **abs 页**（按任务约定），因此部分正文级数字/机制不在快照内，均标「待核」；第 1 章若要引用这些细节，需先补抓正文并更新快照/登记，不要直接写进正文。
- 抓取与许可备注：
  - arXiv 版本：src-0008 = v6（2023-01-10）、src-0009 = v4（2023-10-10）、src-0010 = v2（2023-08-06）、src-0012 = v7（2025-03-02）、src-0013 = v2（2023-12-03）、src-0014 = v2（2024-02-12），以各快照的 Submission history 为准。
  - 许可：src-0008/0009/0012/0013/0014 的 abs 页 License 链接指向 CC BY 4.0；src-0010 指向 arXiv nonexclusive-distrib 1.0。abs 页正文只显示「view license」，许可 URL 写在快照元信息里。
  - src-0015（Published Jun 13, 2025）与 src-0016（Date Sep 29, 2025）为 Anthropic 工程博客，按「© 原作者，教学引用，仅作核查快照」登记；二者快照只抽取页面 `<article>` 正文，src-0016 快照末尾含页面自带的 Related articles 列表（非正文，引用时避开）。
  - src-0011 为 34 页 PDF，`pdftotext` 抽取正常；代码示例的行被拆成多行，引用时留意不要改写原意。

---

## src-0008：Chain-of-Thought Prompting Elicits Reasoning in Large Language Models

快照：`sources/snapshots/src-0008.md`（arXiv:2201.11903，abs 页）

1. **CoT 的定义与提示方式**：链式思考是「a series of intermediate reasoning steps」；方法是把少量带推理步骤的示例放进提示（"a few chain of thought demonstrations are provided as exemplars in prompting"）。
   - 出处：摘要。
2. **效果范围**：在三个大模型上，CoT 提示在算术、常识、符号推理任务上都带来提升（"Experiments on three large language models show that chain of thought prompting improves performance on a range of arithmetic, commonsense, and symbolic reasoning tasks."）。
   - 出处：摘要。
3. **GSM8K 关键主张**：540B 参数模型只用 8 个 CoT 示例，就在 GSM8K 数学应用题上达到 SOTA，超过带 verifier 的微调 GPT-3（"prompting a 540B-parameter language model with just eight chain of thought exemplars achieves state of the art accuracy on the GSM8K benchmark of math word problems, surpassing even finetuned GPT-3 with a verifier."）。
   - 出处：摘要。
4. **待核**：常被引用的「PaLM 540B 在 GSM8K 上从 17.9% 提升到 57.1%」等具体准确率数字不在 abs 快照内，**待核**（需抓正文/PDF 补齐）。

## src-0009：Reflexion: Language Agents with Verbal Reinforcement Learning

快照：`sources/snapshots/src-0009.md`（arXiv:2303.11366，abs 页）

1. **核心机制**：Reflexion 不更新模型权重，而是通过语言反馈强化 agent；agent 对任务反馈信号做口头反思，把反思文本保存在 episodic memory buffer 中，用于改进后续试验的决策（"reinforce language agents not by updating weights, but instead through linguistic feedback"；"verbally reflect on task feedback signals, then maintain their own reflective text in an episodic memory buffer to induce better decision-making in subsequent trials"）。
   - 出处：摘要。
2. **反馈形式与来源**：兼容标量值/自由文本等形式，也兼容外部反馈或内部模拟反馈（"various types (scalar values or free-form language) and sources (external or internally simulated) of feedback signals"）。
   - 出处：摘要。
3. **HumanEval 数字**：在 HumanEval 编码基准上达到 91% pass@1，超过当时 SOTA GPT-4 的 80%（"Reflexion achieves a 91% pass@1 accuracy on the HumanEval coding benchmark, surpassing the previous state-of-the-art GPT-4 that achieves 80%."）。
   - 出处：摘要。
4. **任务覆盖**：在序列决策、编码、语言推理等多类任务上相对基线有提升（"diverse tasks (sequential decision-making, coding, language reasoning)"）；并做了反馈信号、反馈融入方式、agent 类型的消融与分析。
   - 出处：摘要。

## src-0010：Generative Agents: Interactive Simulacra of Human Behavior

快照：`sources/snapshots/src-0010.md`（arXiv:2304.03442，abs 页）

1. **架构三件事**：扩展 LLM，用自然语言存储 agent 经历的完整记录；随时间把记忆合成为更高层反思；动态检索记忆以规划行为（"store a complete record of the agent's experiences using natural language, synthesize those memories over time into higher-level reflections, and retrieve them dynamically to plan behavior"）。
   - 出处：摘要。
2. **实验环境与规模**：在受《模拟人生》启发的沙盒里放入 25 个 agent，用户可用自然语言交互（"a small town of twenty five agents using natural language"）；从一个「某 agent 想办情人节派对」的用户设定出发，agent 自主扩散邀请、结识新朋友、相约赴会并按时到场。
   - 出处：摘要。
3. **消融结论**：observation、planning、reflection 三个组件对行为可信度都起关键作用（"the components of our agent architecture--observation, planning, and reflection--each contribute critically to the believability of agent behavior"）。
   - 出处：摘要。
4. **待核**：常被引用的「memory stream（记忆流）」命名与检索打分维度（recency/importance/relevance）不在 abs 快照内，**待核**（需抓正文第 4 节附近核对）。

## src-0011：OpenAI: A practical guide to building agents

快照：`sources/snapshots/src-0011.md`（34 页 PDF 转文本）

1. **Agent 定义与核心特征**：agent 是「能独立代表用户完成任务」的系统；它用 LLM 管理流程执行与决策，能识别流程完成、必要时主动纠错、失败时暂停并交还用户；能访问工具获取上下文或执行动作，并在明确的 guardrails 内按当前流程状态动态选工具。
   - 原句："Agents are systems that independently accomplish tasks on your behalf."（"What is an agent?" 节，p.4）
   - 原句："It leverages an LLM to manage workflow execution and make decisions. It recognizes when a workflow is complete and can proactively correct its actions if needed. In case of failure, it can halt execution and transfer control back to the user."（同节，p.4）
2. **何时该建 agent**：优先三类传统自动化吃力的流程——复杂决策（complex decision-making）、难维护的规则（difficult-to-maintain rules）、重度依赖非结构化数据（heavy reliance on unstructured data）；若使用场景不能明确满足这些标准，确定性方案可能就够（"Otherwise, a deterministic solution may suffice."）。
   - 出处："When should you build an agent?" 节，p.5–6。
3. **三个核心组件**：Model（LLM，负责推理与决策）、Tools（外部函数/API，用于行动）、Instructions（定义行为的明确指南与护栏）（"In its most fundamental form, an agent consists of three core components: 01 Model ... 02 Tools ... 03 Instructions"）。
   - 出处："Agent design foundations" 节，p.7。
4. **护栏是分层防御**：单一护栏通常不够，多个专门护栏组合才更稳；手册列出的类型包括 relevance classifier、safety classifier、PII filter、moderation、tool safeguards、rules-based protections、output validation。其中 tool safeguards 按 low/medium/high 给工具风险评级，依据包括只读 vs 写入、可逆性、所需账户权限、财务影响，并据此在高风险动作前暂停检查或升级给人（"Think of guardrails as a layered defense mechanism."；"assigning a rating—low, medium, or high—based on factors like read-only vs. write access, reversibility, required account permissions, and financial impact"）。
   - 出处："Guardrails" 节（p.24–27）与 "Types of guardrails" 小节（p.26）。
- 另可引用（未计入上面 4 条）："Orchestration" 节（p.13 起）区分 single-agent systems 与 multi-agent systems；多 agent 又分 manager（agents as tools）与 decentralized（handoffs）两种模式，可用于 ch01 的编排/多 agent 段落。

## src-0012：A Survey on Large Language Model based Autonomous Agents

快照：`sources/snapshots/src-0012.md`（arXiv:2308.11432，abs 页）

1. **统一框架**：综述提出一个统一框架，覆盖了此前多数工作（"we propose a unified framework that encompasses a majority of the previous work"），用于讨论 LLM-based autonomous agents 的构建。
   - 出处：摘要。
2. **应用领域**：综述覆盖社会科学、自然科学、工程三类应用（"applications of LLM-based autonomous agents in the fields of social science, natural science, and engineering"）。
   - 出处：摘要。
3. **评估与挑战**：梳理常用评估策略，并提出若干挑战与未来方向；作者维护了一个持续更新的参考文献仓库。
   - 原句："we delve into the evaluation strategies commonly used for LLM-based autonomous agents. Based on the previous studies, we also present several challenges and future directions in this field."（摘要）
4. **待核**：常被引用的具体模块划分（例如把 agent 拆成 profile / memory / planning / action 等模块）不在 abs 快照内，**待核**；若第 1 章要按模块展开，需抓正文核对后再写。

## src-0013：Tree of Thoughts: Deliberate Problem Solving with Large Language Models

快照：`sources/snapshots/src-0013.md`（arXiv:2305.10601，abs 页）

1. **要解决的问题**：现有 LLM 推理仍局限于 token 级、从左到右的决策（"confined to token-level, left-to-right decision-making processes during inference"），在需要探索、战略前瞻或初始决策关键的任务上会不足。
   - 出处：摘要。
2. **ToT 的搜索机制**：ToT 泛化 CoT，在连贯的文本单元（thoughts）上做探索；允许模型考虑多条推理路径、自评选择下一步，并在需要时前瞻或回溯（"Tree of Thoughts (ToT), which generalizes over the popular Chain of Thought approach ... enables exploration over coherent units of text (thoughts)"；"considering multiple different reasoning paths and self-evaluating choices to decide the next course of action, as well as looking ahead or backtracking when necessary to make global choices"）。
   - 出处：摘要。
3. **Game of 24 数字**：GPT-4 + CoT 只解决 4% 的任务，ToT 达到 74%（"in Game of 24, while GPT-4 with chain-of-thought prompting only solved 4% of tasks, our method achieved a success rate of 74%"）。
   - 出处：摘要。
4. **三个评测任务**：Game of 24、Creative Writing、Mini Crosswords，都是需要非平凡规划或搜索的新任务（"three novel tasks requiring non-trivial planning or search: Game of 24, Creative Writing, and Mini Crosswords"）。
   - 出处：摘要。

## src-0014：MemGPT: Towards LLMs as Operating Systems

快照：`sources/snapshots/src-0014.md`（arXiv:2310.08560，abs 页）

1. **问题**：LLM 受限于有限 context window，影响长对话与文档分析（"constrained by limited context windows, hindering their utility in tasks like extended conversations and document analysis"）。
   - 出处：摘要。
2. **核心思路（虚拟上下文管理 + 分层记忆）**：借鉴传统操作系统的分层内存系统，通过在快/慢内存之间搬移数据来制造「大内存」的外观（"virtual context management ... drawing inspiration from hierarchical memory systems in traditional operating systems that provide the appearance of large memory resources through data movement between fast and slow memory"）；MemGPT 智能管理不同 memory tiers，在有限上下文窗口内提供扩展上下文，并用 interrupts 管理控制流（"intelligently manages different memory tiers ... and utilizes interrupts to manage control flow between itself and the user"）。
   - 出处：摘要。
3. **两个评估领域**：文档分析（分析远超底层 LLM 上下文窗口的大文档）和多轮会话（agent 能在长期交互中记住、反思并动态演化）（"document analysis, where MemGPT is able to analyze large documents that far exceed the underlying LLM's context window, and multi-session chat, where MemGPT can create conversational agents that remember, reflect, and evolve dynamically through long-term interactions with their users"）。
   - 出处：摘要。
4. **待核**：具体的 main context / external context 分层命名，以及分页、检索、function call 等实现细节不在 abs 快照内，**待核**（需抓正文核对）。

## src-0015：Anthropic: How we built our multi-agent research system

快照：`sources/snapshots/src-0015.md`（Anthropic Engineering，Published Jun 13, 2025）

1. **定义与架构**：多 agent 系统由多个 agent（"LLMs autonomously using tools in a loop"）协作组成；Research 采用 orchestrator-worker 模式，lead agent 制定策略并派生并行的专门 subagents。实现上 LeadResearcher 把计划写入 Memory，因为上下文超过 200,000 token 会被截断；最后把发现交给 CitationAgent 定位引用来源。
   - 原句："A multi-agent system consists of multiple agents (LLMs autonomously using tools in a loop) working together."（导言）
   - 原句："Our Research system uses a multi-agent architecture with an orchestrator-worker pattern, where a lead agent coordinates the process while delegating to specialized subagents that operate in parallel."（"Architecture overview for Research" 节）
   - 原句："saving its plan to Memory to persist the context, since if the context window exceeds 200,000 tokens it will be truncated and it is important to retain the plan"；"passes all findings to a CitationAgent, which processes the documents and research report to identify specific locations for citations."（同节图注）
2. **多 agent 收益数字**：在 Anthropic 内部 research eval 上，Claude Opus 4 作 lead + Claude Sonnet 4 作 subagents 的多 agent 系统，比单 agent 的 Claude Opus 4 高 90.2%（"outperformed single-agent Claude Opus 4 by 90.2% on our internal research eval"）。
   - 出处："Benefits of a multi-agent system" 节。
3. **性能归因与 token 成本**：BrowseComp 评估中，三个因素解释了 95% 的性能方差；仅 token 使用量就解释 80%，另两个因素是工具调用次数与模型选择。成本上，agent 约用 4× chat 的 token，多 agent 系统约用 15× chat 的 token（"token usage by itself explains 80% of the variance, with the number of tool calls and the model choice as the two other explanatory factors"；"agents typically use about 4× more tokens than chat interactions, and multi-agent systems use about 15× more tokens than chats"）。
   - 出处："Benefits of a multi-agent system" 节。
4. **适用与不适用场景**：多 agent 适合高并行、信息超出单上下文窗口、需要对接大量复杂工具的任务；要求所有 agent 共享同一上下文或依赖关系多的领域（如多数编码任务）目前不适合；多 agent 的收益需要任务价值足够高以覆盖 token 成本。
   - 原句："multi-agent systems excel at valuable tasks that involve heavy parallelization, information that exceeds single context windows, and interfacing with numerous complex tools."（"Benefits of a multi-agent system" 节）
   - 原句："some domains that require all agents to share the same context or involve many dependencies between agents are not a good fit for multi-agent systems today. For instance, most coding tasks involve fewer truly parallelizable tasks than research..."（同节）

## src-0016：Anthropic: Building agents with the Claude Agent SDK

快照：`sources/snapshots/src-0016.md`（Anthropic Engineering，Date Sep 29, 2025）

1. **设计原则与 agent loop**：核心设计原则是给 agent 一台电脑（"The key design principle behind the Claude Agent SDK is to give your agents a computer, allowing them to work like humans do."）；Claude Code SDK 因此更名为 Claude Agent SDK（"we're renaming the Claude Code SDK to the Claude Agent SDK"）。Agent 的典型反馈循环是：gather context -> take action -> verify work -> repeat。
   - 出处："Giving Claude a computer" 与 "Building your agent loop" 节。
2. **上下文工程：subagents 与 compaction**：subagents 有两个用途——并行化，以及用各自隔离的上下文窗口只把相关信息回传 orchestrator（"subagents use their own isolated context windows, and only send relevant information back to the orchestrator, rather than their full context"）；compaction 在接近上下文上限时自动总结先前消息（"automatically summarizes previous messages when the context limit approaches"）。
   - 出处："Gather context" 节之 "Subagents" 与 "Compaction" 小节。
3. **检索建议**：语义搜索通常比 agentic search 更快，但更不准、更难维护、更不透明；建议先用 agentic search，只有在需要更快结果或更多变体时才加 semantic search（"Semantic search is usually faster than agentic search, but less accurate, more difficult to maintain, and less transparent."；"we suggest starting with agentic search, and only adding semantic search if you need faster results or more variations."）。
   - 出处："Semantic search" 小节。
4. **验证工作的三种方式**：定义明确的规则（如 lint）、视觉反馈（截图/渲染，可用 Playwright 自动截图）、LLM as a judge；文中提醒 LLM-as-judge 通常不够稳健且有较大延迟代价（"This is generally not a very robust method, and can have heavy latency tradeoffs"）。
   - 出处："Verify your work" 节（Defining rules / Visual feedback / LLM as a judge 小节）。
- 另可引用（未计入上面 4 条）：MCP 提供标准化的外部服务集成，自动处理认证与 API 调用（"The Model Context Protocol (MCP) provides standardized integrations to external services, handling authentication and API calls automatically."，"MCPs" 小节）；可与 `src-0007`（MCP 介绍）配合使用。
