# 第 0 章来源要点与可引用事实（scout-ch0）

- 覆盖范围：`src-0017` ~ `src-0022`（共 6 条，对应「第 0 章 Agent 扫盲」的 6 个主题）
- 抓取日期：2026-12-14
- 快照文件：`sources/snapshots/src-0017.md` ~ `src-0022.md`；登记：`sources/registry.jsonl`
- 主题对应：
  - 大模型怎么生成（下一个词/自回归）→ `src-0017`（Jurafsky & Martin，SLP3 3rd ed. draft，第 7 章）
  - 指令微调 / 对话助手怎么被训练得听话 → `src-0018`（InstructGPT）
  - 幻觉 → `src-0019`（Why Language Models Hallucinate）
  - 上下文窗口 / 长上下文局限 → `src-0020`（Lost in the Middle）
  - 怎么和 AI 说话（提示词习惯）→ `src-0021`（OpenAI GPT-4.1 Prompting Guide）
  - token / token 计费与上下文限制 → `src-0022`（OpenAI Help：Understanding and counting tokens）
- 兜底情况：6 条均直接抓取成功，无被墙、无镜像替代、无付费墙。主题 1 的主候选 GPT-3 abs 页与主题 3 的主候选幻觉综述 abs 页也已抓取，但摘要不足以直接支撑本章要的断言，故换用下面的来源；取舍见文末「候选评估与待核」。
- 许可与版本备注：
  - `src-0017`：SLP3 第 7 章 PDF（35 页）节选，取第 1–2、17–22、29 页，快照 25,490 字节；章首页标注 Draft of August 19, 2026；按「© 原作者，教学引用，仅作核查快照」登记。
  - `src-0018` / `src-0019` / `src-0020`：均为 **arXiv abs 页**（与上一轮一致），快照含标题、作者、提交历史、许可链接、DOI 与摘要全文；版本分别为 v1（2022-03-04）、v1（2025-09-04）、v3（2023-11-20，TACL 2023）。许可：0018、0020 为 arXiv nonexclusive-distrib 1.0；0019 为 CC BY 4.0。
  - `src-0021`：OpenAI Cookbook，页面标注 Apr 14, 2025，作者 Julian Lee（OpenAI）；实际地址 `developers.openai.com`（旧 `cookbook.openai.com` 308 跳转）；节选快照 18,098 字节；按「© 原作者，教学引用，仅作核查快照」登记。
  - `src-0022`：OpenAI Help Center，页面显示 “Updated: 13 days ago”（抓取日 2026-12-14；页面未显示绝对日期）；实际地址 `help.openai.com`（旧 slug 301 跳转）；正文全文快照 6,769 字节；按「© 原作者，教学引用，仅作核查快照」登记。
- 使用提醒：下面的「可引用事实」只写快照里能核实的内容并附原句。书/论文 abs 页快照不含正文级数字或机制，相关细节均标「待核」；`src-0021` 是 OpenAI 针对 GPT-4.1 的厂商实践指南（原文自称 “no advice is one-size-fits-all”），不是学术共识，引用时建议写明来源属性；`src-0017` 是教材第三版草稿，引用时写明 draft 日期。

---

## src-0017：Speech and Language Processing（3rd ed. draft），第 7 章：Transformers and Pretraining

快照：`sources/snapshots/src-0017.md`（SLP3 Ch.7 PDF 节选，第 1–2、17–22、29 页；完整 PDF：https://web.stanford.edu/~jurafsky/slp3/7.pdf）

1. **大模型逐个预测下一个 token（自回归）**：transformers 用于从左到右的因果/自回归语言建模，给定输入 token 序列，逐条件于先前上下文预测输出 token。
   - 原句："We’ll introduce transformers for left-to-right (sometimes called causal or autoregressive or decoder) language modeling, in which we are given a sequence of input tokens and predict output tokens one by one by conditioning on the prior context"（第 1 页导言）
   - 图注："This is thus one column of an autoregressive transformer language model, taking an input token and outputting a distribution over next tokens."（第 1 页 Fig. 7.1 图注）
   - 出处：第 1 页导言与 Fig. 7.1 图注。
2. **语言模型头输出词表概率，目标是下一个词**：模型给每个可能的 next word 分配概率；语言建模头把最终层在位置 i 的输出映射为对位置 i+1 的预测。
   - 原句："Given a context of words, they assign a probability to each possible next word."（第 18 页，7.5 节）
   - 原句："The job of the language modeling head is to take the output of the final transformer layer at each token i and use it to predict the upcoming word at position i + 1."（第 18 页，7.5 节）
   - 出处：第 18 页，7.5 The Language Modeling Head。
3. **解码 = 反复选择下一个 token**：根据概率选 token 叫 decoding；在先前选择上反复选下一个 token 即因果/自回归生成。
   - 原句："The task of choosing a token to generate based on the model’s probabilities is called decoding."（第 20 页，7.6 节）
   - 原句："repeatedly choosing the next token conditioned on our previous choices is called causal or autoregressive generation."（第 20 页，7.6 节）
   - 原句："The choice of which word to generate in transformer LLMs is done by sampling from the distribution of possible next words."（第 29 页，7.9 Summary）
   - 出处：第 20 页 7.6 Decoding；第 29 页 7.9 Summary。第 20–22 页另介绍 greedy decoding、random sampling、temperature sampling、top-k、top-p。
4. **上下文窗口与预训练目标**：上下文窗口决定可用上下文规模；预训练目标是预测词（交叉熵）。
   - 原句："For transformer language models, the context is the size of the transformer’s context window, which as we mentioned above can range from hundreds of thousands of tokens to millions."（第 18 页）
   - 原句："Transformer-based language models have a wide context window (hundreds of thousands to millions of tokens) allowing them to draw on enormous amounts of context to predict upcoming words."（第 29 页）
   - 原句："Large language models are pretrained via cross-entropy loss to predict words on datasets of trillions of tokens generally scraped from the web."（第 29 页）
   - 出处：第 18 页 7.5 节；第 29 页 7.9 Summary。
- 待核/边界：本快照是节选（第 1–2、17–22、29 页），注意力公式、训练细节、图表完整内容与其余章节不在快照内，需查原书完整页。**用词提醒**：SLP3 没有使用 “next-token prediction” 这个固定术语，而是说 “predict output tokens one by one”、“possible next word”、“the upcoming word at position i + 1”、“a distribution over next tokens”、“repeatedly choosing the next token”；引用时按原句写，不要给 “next-token prediction” 加引号冒充原文。
- 另可引用（在快照内）：“After the L transformer blocks we take the output embedding that is produced by the final transformer block, pass it through a linear unembedding matrix U and then a softmax over the vocabulary to generate a distribution over possible next tokens.”（第 2 页，说明 logits→softmax→词表分布）。

## src-0018：Training language models to follow instructions with human feedback（InstructGPT）

快照：`sources/snapshots/src-0018.md`（arXiv:2203.02155，abs 页；v1，2022-03-04；arXiv nonexclusive-distrib 1.0）

1. **问题：模型变大不等于更听话；输出可能不真实、有毒、无用**：参数量变大并不必然让模型更好地遵循用户意图；模型可能生成不真实、有毒或对用户无帮助的输出，即与用户不对齐。
   - 原句："Making language models bigger does not inherently make them better at following a user's intent."（摘要）
   - 原句："large language models can generate outputs that are untruthful, toxic, or simply not helpful to the user. In other words, these models are not aligned with their users."（摘要）
   - 出处：摘要。
2. **方法：用 human feedback 微调来对齐用户意图**：先收集标注者写的提示和 API 提交的提示，收集「期望模型行为的标注者示范」做监督微调；再收集模型输出排序，用强化学习从人类反馈（RLHF）继续微调，得到 InstructGPT。
   - 原句："In this paper, we show an avenue for aligning language models with user intent on a wide range of tasks by fine-tuning with human feedback."（摘要）
   - 原句："Starting with a set of labeler-written prompts and prompts submitted through the OpenAI API, we collect a dataset of labeler demonstrations of the desired model behavior, which we use to fine-tune GPT-3 using supervised learning. We then collect a dataset of rankings of model outputs, which we use to further fine-tune this supervised model using reinforcement learning from human feedback. We call the resulting models InstructGPT."（摘要）
   - 出处：摘要（两段合起来即「示范数据 SFT → 排序数据 RLHF」）。
3. **效果：小模型击败大模型（人类偏好）**：1.3B 参数 InstructGPT 的输出比 175B GPT-3 更受人类偏好，尽管参数少 100 倍。
   - 原句："outputs from the 1.3B parameter InstructGPT model are preferred to outputs from the 175B GPT-3, despite having 100x fewer parameters."（摘要）
   - 出处：摘要。
4. **truthfulness 与毒性**：InstructGPT 在 truthfulness 上有改进、有毒输出减少，同时在公开 NLP 数据集上性能回退很小；但作者也承认它仍会犯简单错误。
   - 原句："InstructGPT models show improvements in truthfulness and reductions in toxic output generation while having minimal performance regressions on public NLP datasets."（摘要）
   - 原句："Even though InstructGPT still makes simple mistakes, our results show that fine-tuning with human feedback is a promising direction for aligning language models with human intent."（摘要）
   - 出处：摘要。
- 待核/边界：摘要级快照；奖励模型（reward model）细节、PPO 训练、标注者规模、具体评测分数、13B/175B 等更多结果不在 abs 快照内，**待核**。摘要只说明 “human feedback” 包含 demonstrations 与 rankings；正文若写 “RLHF = 奖励模型 + PPO” 等细节，需先抓正文核对。

## src-0019：Why Language Models Hallucinate

快照：`sources/snapshots/src-0019.md`（arXiv:2509.04664，abs 页；v1，2025-09-04；CC BY 4.0）

1. **幻觉的直观定义：看似合理但不正确，而不是承认不确定**：模型在不确定时像学生猜难题一样「猜」，产生看似合理却错误的陈述，而非承认不确定；这种幻觉在 SOTA 系统中仍存在并损害信任。
   - 原句："Like students facing hard exam questions, large language models sometimes guess when uncertain, producing plausible yet incorrect statements instead of admitting uncertainty."（摘要）
   - 原句：“Such "hallucinations" persist even in state-of-the-art systems and undermine trust.”（摘要）
   - 出处：摘要（首两句）。
2. **原因：训练与评测奖励「猜」胜过承认不确定**：作者认为幻觉源于训练与评测流程奖励猜测、不奖励承认不确定，并分析现代训练管线中幻觉的统计成因。
   - 原句："We argue that language models hallucinate because the training and evaluation procedures reward guessing over acknowledging uncertainty, and we analyze the statistical causes of hallucinations in the modern training pipeline."（摘要）
   - 出处：摘要。
3. **统计根源：二分类错误，并非神秘现象**：幻觉可以理解为二分类错误；若错误陈述无法与事实区分，预训练语言模型会因自然统计压力产生幻觉。
   - 原句："Hallucinations need not be mysterious -- they originate simply as errors in binary classification."（摘要）
   - 原句："If incorrect statements cannot be distinguished from facts, then hallucinations in pretrained language models will arise through natural statistical pressures."（摘要）
   - 出处：摘要。
4. **为何持续：被训练成「好考生」，猜能提高测试表现**：模型被优化为善于应试，不确定时猜测会提升测试成绩；作者主张改现有 benchmark 的评分方式，而不是再加幻觉评测。
   - 原句："language models are optimized to be good test-takers, and guessing when uncertain improves test performance."（摘要）
   - 原句："modifying the scoring of existing benchmarks that are misaligned but dominate leaderboards, rather than introducing additional hallucination evaluations."（摘要，作者主张）
   - 出处：摘要。
- 待核/边界：摘要级快照；具体统计模型、benchmark 名称、实验数字不在摘要内，**待核**。本文是分析/立场性论文，不是幻觉类型学综述；若第 0 章要列 intrinsic/extrinsic 等分类，需另抓 survey（见文末候选评估）。

## src-0020：Lost in the Middle: How Language Models Use Long Contexts

快照：`sources/snapshots/src-0020.md`（arXiv:2307.03172，abs 页；v3，2023-11-20，TACL 2023；arXiv nonexclusive-distrib 1.0）

1. **长上下文：能输入不等于会用**：模型虽能接收长上下文，但学界对其利用长上下文的效果知之甚少。
   - 原句："While recent language models have the ability to take long contexts as input, relatively little is known about how well they use longer context."（摘要）
   - 出处：摘要。
2. **关键发现：相关信息的位置会显著影响表现**：改变相关信息的位置，性能会显著下降，说明现有模型并不能稳健利用长输入上下文中的信息。
   - 原句："We find that performance can degrade significantly when changing the position of relevant information, indicating that current language models do not robustly make use of information in long input contexts."（摘要）
   - 出处：摘要。
3. **「中间丢失」：开头/结尾最好，中间显著下降**：相关信息出现在输入上下文开头或结尾时性能往往最高；模型必须访问长上下文中间的信息时性能显著下降，即使是对明确支持长上下文的模型也如此。
   - 原句："performance is often highest when relevant information occurs at the beginning or end of the input context, and significantly degrades when models must access relevant information in the middle of long contexts, even for explicitly long-context models."（摘要）
   - 出处：摘要。
4. **任务与贡献**：分析多文档问答（multi-document question answering）和键值检索（key-value retrieval）两类需要从输入上下文中识别相关信息的任务；并提供面向未来长上下文模型的新评测协议。
   - 原句："We analyze the performance of language models on two tasks that require identifying relevant information in their input contexts: multi-document question answering and key-value retrieval."（摘要）
   - 原句："Our analysis provides a better understanding of how language models use their input context and provides new evaluation protocols for future long-context language models."（摘要）
   - 出处：摘要。
- 待核/边界：摘要级快照；具体模型列表、上下文长度设置、「U 型」曲线图、准确率数字和消融实验不在摘要内，**待核**（标题 “Lost in the Middle” 与摘要的 “middle” 结论可支撑，但具体数字不要凭印象写）。

## src-0021：OpenAI: GPT-4.1 Prompting Guide

快照：`sources/snapshots/src-0021.md`（OpenAI Cookbook，页面标注 Apr 14, 2025；实际 URL https://developers.openai.com/cookbook/examples/gpt4-1_prompting_guide；节选）

1. **通用实践：给上下文例子、指令具体清晰、引导模型规划**：指南称很多常见最佳实践仍适用，例如提供上下文示例、让指令尽可能具体清晰、用提示引导规划。
   - 原句："Many typical best practices still apply to GPT-4.1, such as providing context examples, making instructions as specific and clear as possible, and inducing planning via prompting to maximize model intelligence."（导言）
   - 出处：导言。
2. **把目标/步骤/输出格式/例子写清楚**：推荐从高层的 “Response Rules” 或 “Instructions” 段与要点开始；若需特定工作流步骤，写有序列表并让模型遵循；示例要展示期望行为并写进规则；输出格式要明确要求。
   - 原句："Start with an overall “Response Rules” or “Instructions” section with high-level guidance and bullet points."（4. Instruction Following → Recommended Workflow）
   - 原句："If there are specific steps you’d like the model to follow in its workflow, add an ordered list and instruct the model to follow these steps."（同上）
   - 原句："Add examples that demonstrate desired behavior; ensure that any important behavior demonstrated in your examples are also cited in your rules."（同上）
   - 原句："Always follow the provided output format for new messages, including citations for any factual statements from retrieved policy documents."（4. Instruction Following → Example Prompt: Customer Service 的 SYS_PROMPT）
   - 提示词结构骨架原文：`# Role and Objective`、`# Instructions`、`# Reasoning Steps`、`# Output Format`、`# Examples`、`# Context`、`# Final instructions and prompt to think step by step`（5. General Advice → Prompt Structure；原文说 “For reference, here is a good starting point for structuring your prompts.”）
   - 出处：4. Instruction Following（Recommended Workflow 与 Customer Service 的 SYS_PROMPT）；5. General Advice → Prompt Structure。
3. **分步 / 先计划；信息不足时先问用户**：可在提示末尾加 step-by-step 指令（CoT），或让模型在每次调用工具前充分计划并反思；常见失败模式是缺信息仍强行调用工具，指南建议明确写「信息不足就询问用户缺什么信息」。
   - 原句："prompting the model to think step by step (called “chain of thought”) can be an effective way for a model to break down problems into more manageable pieces, solve them, and improve overall output quality, with the tradeoff of higher cost and latency associated with using more output tokens."（3. Chain of Thought）
   - 原句："You MUST plan extensively before each function call, and reflect extensively on the outcomes of the previous function calls."（1. Agentic Workflows → System Prompt Reminders 中的 Planning 提示词）
   - 原句："Adding “if you don’t have enough information to call the tool, ask the user for the information you need” should mitigate this."（4. Instruction Following → Common Failure Modes）
   - 原句："However, if you don't have enough information to properly call the tool, ask the user for the information you need."（Customer Service 的 SYS_PROMPT）
   - 出处：3. Chain of Thought；1. Agentic Workflows → System Prompt Reminders；4. Instruction Following → Common Failure Modes 与 SYS_PROMPT。
4. **要求依据 / 限定材料 / 引用来源**：要求只依据提供的上下文回答；事实性陈述须立即附引用；客服示例还要求先调用工具查事实、只基于上下文回答。
   - 原句：“Only use the documents in the provided External Context to answer the User Query. If you don't know the answer based on this context, you must respond "I don't have the information needed to answer that", even if a user insists on you answering the question.”（2. Long context → Tuning Context Reliance）
   - 原句："When providing factual information from retrieved context, always include citations immediately after the relevant statement(s)."（Customer Service 的 SYS_PROMPT）
   - 原句："Always call a tool before answering factual questions about the company, its offerings or products, or a user's account. Only use retrieved context and never rely on your own knowledge for any of these questions."（Customer Service 的 SYS_PROMPT）
   - 出处：2. Long context → Tuning Context Reliance；4. Instruction Following → Customer Service 的 SYS_PROMPT。
- 另可引用（在快照内）：长上下文时把指令放在上下文开头和结尾 "as we found this to perform better than only above or below."（2. Long context → Prompt Organization）；调试时优先检查冲突/欠指定/错误指令与示例，并称 "GPT-4.1 tends to follow the one closer to the end of the prompt."（Recommended Workflow）；"It’s generally not necessary to use all-caps or other incentives like bribes or tips."（同上）。
- 待核/边界：本文是 OpenAI 针对 GPT-4.1 的工程指南（基于内部测试），不是学术论文或跨模型共识；原文明言 "no advice is one-size-fits-all"、"AI engineering is inherently an empirical discipline"。文中 “1M token input context window” 等模型能力数字是厂商说法，本快照未独立验证；引用时应标注这是 OpenAI 对 GPT-4.1 的建议。快照是节选：Tool Calls、SWE-bench 提示词、Delimiters/Caveats、附录与完整运行代码未收入，需查原页。

## src-0022：OpenAI Help：Understanding and counting tokens

快照：`sources/snapshots/src-0022.md`（OpenAI Help Center 正文全文；页面显示 “Updated: 13 days ago”，抓取日 2026-12-14；实际 URL https://help.openai.com/en/articles/4936856-understanding-and-counting-tokens）

1. **token 是模型处理文本的单位**：token 可代表一个字符、词的一部分、一个整词或标点；空格也会影响文本如何被切分为 token。
   - 原句："Tokens are the units that OpenAI models use to process text. A token can represent a character, part of a word, a whole word, or punctuation. Spaces also affect how text is divided into tokens."（Overview）
   - 出处：Overview。
2. **token 数 ≠ 字数；估算因模型、编码、语言而异**：同一段文本在不同模型/编码/语言下 token 数可能不同；英文粗略估算为 1 token ≈ 4 字符 ≈ 3/4 个词，100 tokens ≈ 75 words。
   - 原句："A token count is not the same as a word count. The same text can produce different token counts depending on the model, its encoding, and the language."（Overview）
   - 原句："1 token is approximately 4 characters." / "1 token is approximately three-quarters of a word." / "100 tokens are approximately 75 words."（Use rough estimates for English text；页面注明 “These are estimates, not exact counts.”）
   - 出处：Overview；Use rough estimates for English text。
3. **上下文窗口按 token 计；输入、输出、缓存、推理 token 分开计**：context window 限制一次请求中模型可处理的 token 数，模型另有输出上限；页面把 token 分为 input / output / cached input / reasoning tokens。
   - 原句："The context window limits the tokens a model can work with in a request. Models also have an output limit. For reasoning models, allow space for reasoning tokens as well as the visible answer."（Stay within model limits）
   - 表格原句（Distinguish input and output tokens）：Input tokens = "Tokens supplied to the model in a request. These are also called prompt tokens."；Output tokens = "Tokens generated by the model. Chat Completions calls these completion tokens."；Reasoning tokens = "Tokens a reasoning model uses internally before producing its visible answer."；Cached input tokens = "Input tokens reused through prompt caching."
   - 出处：Distinguish input and output tokens；Stay within model limits。
4. **token 与成本：短回答也可能消耗更多 token**：推理 token 虽不出现在可见回答中，却计入输出用量并按输出 token 计费；token 定价取决于模型与 token 类别。
   - 原句："Reasoning tokens are not visible as answer text, but they count toward output usage and are billed as output tokens."（Distinguish input and output tokens）
   - 原句："A short visible answer can therefore use more tokens than its displayed text suggests."（同上）
   - 原句："For token-based API pricing, the rate depends on the model and token category."（Understand token pricing）
   - 出处：Distinguish input and output tokens；Understand token pricing。
- 待核/边界：页面没有列出具体模型的 context window / 最大输出数字（需查各模型文档）；页面只显示 “Updated: 13 days ago”，无绝对更新日期；具体价格与限额会变动，正文不要写死数字，引用时以页面为准。

---

## 候选评估与待核

### 主题 1 主候选：GPT-3 abs 页（已抓取；未登记）
- URL：`https://arxiv.org/abs/2005.14165`（Language Models are Few-Shot Learners，v4，2020-07-22；已抓取 abs HTML 并核对摘要）。
- 摘要可支撑的是 **autoregressive / few-shot**：
  - "Specifically, we train GPT-3, an autoregressive language model with 175 billion parameters, 10x more than any previous non-sparse language model, and test its performance in the few-shot setting."（摘要）
  - "For all tasks, GPT-3 is applied without any gradient updates or fine-tuning, with tasks and few-shot demonstrations specified purely via text interaction with the model."（摘要）
- 摘要不含「predict the next token/word」这类显式说法，只能支撑「自回归 + few-shot」，不能直接支撑「逐 token 预测下一个词」的教材式定义；故主题 1 登记 `src-0017`（SLP3 Ch.7），GPT-3 abs 页暂不登记（本轮 6 条名额已满；若正文要写 175B / few-shot，可补登记这条已验证可抓的来源）。

### 主题 3 主候选：幻觉综述 abs 页（已抓取；未登记）
- URL：`https://arxiv.org/abs/2202.03629`（Survey of Hallucination in Natural Language Generation，v7，2024-07-14；已抓取 abs HTML 并核对摘要）。
- 摘要对幻觉的表述只有 "deep learning based generation is prone to hallucinate unintended text, which degrades the system performance and fails to meet user expectations in many real-world scenarios."（摘要）；未见 "plausible yet incorrect" 式定义或类型划分。
- 因此改用 `src-0019`（Why Language Models Hallucinate，摘要明确写 "producing plausible yet incorrect statements"）。若第 0 章需要 survey 里的幻觉类型学（intrinsic/extrinsic 等）或缓解方法综述，需另抓该 survey 正文并登记，**待核**。

### 主题 5 其他候选
- The Prompt Report（`https://arxiv.org/abs/2406.06608`，v6，2025-02-26）已抓取 abs 页；摘要可支撑其提出 prompting 技术分类、词汇表与最佳实践（"We present a detailed vocabulary of 33 vocabulary terms, a taxonomy of 58 LLM prompting techniques... Additionally, we provide best practices and guidelines for prompt engineering..."）。因本轮第 5 条优先选可直接落到操作建议、且易核对的厂商指南，采用 `src-0021`；Prompt Report 未登记。若需学术综述或技术分类学，可另补登记。

### 主题 6 选择说明
- 在「token 说明页」与「产品形态页」之间，选择了 OpenAI Help 的 tokens 说明页（`src-0022`）：页面干净、正文短，直接支撑 "token 是模型处理文本的单位"、"context window 按 token 限制" 等第 0 章断言；产品形态页未采用。

### 待核汇总
- 正文若要写：InstructGPT 的奖励模型/PPO/标注规模；幻觉综述的 intrinsic/extrinsic 分类；Lost in the Middle 的具体模型、曲线与数字；SLP3 的注意力公式、完整图表与训练细节；GPT-4.1 指南中的具体评测分数（如 SWE-bench 提升幅度）与 “1M token” 能力数字；OpenAI Help 页的具体更新日期与各模型上下文/价格数字——以上均不在对应快照内或未被本快照独立验证，写作前需补抓正文/原始页面核对。
