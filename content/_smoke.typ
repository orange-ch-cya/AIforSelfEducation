#import "../template/textbook-theme.typ": *
#show: renjiao-book.with(accent: c-gold, vol-name: "必修 第一册")

#chapter-opener(
  num: "第1章",
  title: "模板连通性测试",
  sections: ("版式组件", "公式与例题"),
  intro: [这一页只做一件事：确认这套 Windows 字体模板在本机能用 Noto 字体家族完整编译出 PDF，不靠 fallback 硬凑。],
)

#sec-title("第1节", "版式组件")

#section-intro-panel(
  scenario: [假设你要把一本传统教材搬进这套版式，第一步是验证章节级组件能否正常排出来。],
  questions: (
    [章首页、节首双招牌、情境与聚焦面板能不能一次通过？],
    [公式框、例题框、旁栏会不会因为字体缺失而塌版？],
  ),
  focus: (
    [字族映射],
    [组件连通性],
    [中文断行与首行缩进],
  ),
)

#p[这是一段用于观察首行缩进、两端对齐与行距的正文。模板里的 `p` 组件会统一加 2em 缩进，段落之间留 1.18em 间距。下面混排一些专业名词：注意力机制、混合专家、KV Cache，再混一段行内公式 $d_"model" = 40 times n_"layer"$ 与行内代码 `max_tokens`。]

#sub-heading("一、公式与例题")

#outline-box(
  glyph: "律",
  title: "定义与规律　测试公式框",
)[
  设注意力头维度为 $d_h$，头数为 $n_h$，则单层自注意力的 Key 缓存读写量为
  $ M_"KV" = 2 b n_"layer" n_"kv" d_h L . $
  当 $L$ 从 $2k$ 涨到 $128k$ 时，这一项按 $L$ 线性增长，而注意力得分矩阵按 $L^2$ 增长。
]

#example-box(
  "1.1",
  "用高一向量知识算注意力权重",
  [（1）给定两个词向量 $bold(a) = (3, 4)$、$bold(b) = (1, 0)$，求余弦相似度；（2）若两向量夹角为 $60 degree$，长度均为 2，求点积。],
  [（1）$|bold(a)| = 5$，$|bold(b)| = 1$，点积为 3，故 $cos theta = 3 / 5 = 0.6$。（2）点积 $= 2 times 2 times cos 60 degree = 2$。],
)

#p[再看一处旁栏与双栏。]

#side-note(kind: "相关信息")[旁栏用来放术语补充、易错提醒一类的碎片内容，正文主线不被它打断。]

#p[如果这一页能出 PDF，且中文字形不是方框、公式没塌，说明模板移植成功，后面就可以开始做中间层转换器。]
