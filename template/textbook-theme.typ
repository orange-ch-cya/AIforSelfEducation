// ============================================================================
// 《AI学》（普通高中教科书风格 · 必修 第一册 / 必修 第二册）
// v4.0 标准 2019 人教版新课标版式引擎（动态引导点目录 · 明朗情境章首页 · 问题探讨+本节聚焦 · 旁栏体系 · Outline公式框）
// ============================================================================

#let c-gold       = rgb("#8C5E22")
#let c-gold-mid   = rgb("#B6843E")
#let c-gold-light = rgb("#D9C096")
#let c-sci-blue   = rgb("#2C6485")
#let c-sci-light  = rgb("#A9C4D6")
#let c-card-bg    = rgb("#F9F4E8")
#let c-card-bar   = rgb("#C49D5A")
#let c-tbl-hdr    = rgb("#ECE2CD")
#let c-tbl-alt    = rgb("#FAF7F0")
#let c-tbl-line   = rgb("#B89F76")
#let c-paper      = rgb("#FFFDF9")
#let c-text       = rgb("#23211F")
#let c-muted      = rgb("#6B645B")

// Linux 字体映射（原作者模板为 Windows 字体，此处替换为本机可用字体）
#let f-serif   = ("Noto Serif CJK SC",)
#let f-display = ("Noto Serif CJK SC",)
#let f-sans    = ("Noto Sans CJK SC",)
// 标准版霞鹜文楷在 Typst 里注册的家族名是「霞鶩文楷」（繁体字形名）；
// 用英文名 "LXGW WenKai" 会报 unknown。CI/服务器下载同一份 ttf，名字一致。
#let f-kai     = ("霞鶩文楷",)

#let current-chapter = state("current-chapter", "")
#let book-vol-label  = state("book-vol-label", "必修 第一册")
#let show-footer     = state("show-footer", false)
#let book-accent     = state("book-accent", rgb("#8C5E22"))

// 动态主题辅助色
#let accent-tint(acc) = if acc == rgb("#4A6B88") or acc == rgb("#2C6485") {
  rgb("#EEF4F8")
} else {
  rgb("#F8F2E4")
}

#let accent-border(acc) = if acc == rgb("#4A6B88") or acc == rgb("#2C6485") {
  rgb("#A7C2D4")
} else {
  rgb("#D7BE92")
}

// ============================================================================
// 主文档版心：标准人教大16开/A4 疏朗留白 + 奇偶双面书眉 + 外侧页码
// ============================================================================
#let renjiao-book(accent: rgb("#8C5E22"), vol-name: "必修 第一册", body) = {
  let real-acc = if accent == rgb("#4A6B88") { c-sci-blue } else { accent }
  book-accent.update(real-acc)
  book-vol-label.update(vol-name)

  set page(
    paper: "a4",
    margin: (top: 25.5mm, bottom: 23.5mm, left: 26mm, right: 26mm),
    fill: c-paper,
    header: context {
      if show-footer.get() {
        let pg = counter(page).get().first()
        let ch = current-chapter.get()
        let vl = book-vol-label.get()
        let acc = book-accent.get()
        set text(font: f-kai, size: 9.4pt, fill: c-muted)
        block(below: 0pt)[
          #if calc.rem(pg, 2) == 0 {
            grid(
              columns: (auto, 1fr),
              [普通高中教科书 · AI学（#vl）],
              [],
            )
          } else {
            grid(
              columns: (1fr, auto),
              [],
              [#ch],
            )
          }
          #v(3pt)
          #line(length: 100%, stroke: 0.45pt + accent-border(acc))
        ]
      }
    },
    footer: context {
      if show-footer.get() {
        let pg = counter(page).get().first()
        let acc = book-accent.get()
        set text(font: f-serif, size: 10.0pt, fill: c-text)
        if calc.rem(pg, 2) == 0 {
          align(left)[
            #box(width: 6pt, height: 6pt, fill: acc, baseline: -0.5pt)
            #h(5pt)
            #text(weight: "bold")[#pg]
          ]
        } else {
          align(right)[
            #text(weight: "bold")[#pg]
            #h(5pt)
            #box(width: 6pt, height: 6pt, fill: acc, baseline: -0.5pt)
          ]
        }
      }
    },
  )

  set text(
    font: f-serif,
    size: 11.4pt,
    top-edge: 0.68em,
    bottom-edge: 0em,
    fill: c-text,
    lang: "zh",
    region: "cn",
  )

  show raw: set text(
    font: ("Noto Sans Mono CJK SC", "Noto Serif CJK SC"),
    size: 0.90em,
    top-edge: 0.68em,
    bottom-edge: 0em,
  )
  show math.equation.where(block: false): set text(top-edge: "bounds", bottom-edge: "bounds")
  show math.equation.where(block: true): set block(above: 1.08em, below: 1.08em)

  set list(tight: false, spacing: 1.16em, body-indent: 0.45em, indent: 0.2em)
  set enum(tight: false, spacing: 1.16em, body-indent: 0.45em, indent: 0.2em)

  set par(
    leading: 1.06em,
    justify: true,
    spacing: 1.22em,
  )

  body
}

// 首行缩进标准正文段落（段间距显著大于段内行距，层次清晰）
#let p(body) = block(width: 100%, above: 1.18em, below: 1.18em)[#h(2em)#body]

// 栏目图形徽标（完全采用矢量 SVG 图形标识，外框高度锚定于标准字面框）
#let col-badge(glyph, color: none) = context {
  let c = if color != none { color } else { book-accent.get() }
  let is-blue = (c == rgb("#2C6485") or c == rgb("#4A6B88"))
  let icon = if glyph == "问" {
    "question"
  } else if glyph == "焦" {
    "focus"
  } else if glyph in ("律", "技", "理", "词", "表") {
    "rule"
  } else if glyph == "探" {
    "experiment"
  } else if glyph in ("漫", "剧", "谱", "跋") {
    "science"
  } else if glyph == "整" {
    "summary"
  } else if glyph in ("练", "答") {
    "practice"
  } else {
    "note"
  }
  let sub = if is-blue { "blue/" } else { "" }
  box(
    height: 0.78em,
    baseline: 0.14em,
    align(horizon, image("../assets/diagrams/column-guide/" + sub + icon + ".svg", width: 13.8pt, height: 13.8pt, fit: "contain")),
  )
}

// ============================================================================
// 1. 2019 人教版标准教科书封面、扉页与 CIP 版权页
// ============================================================================
#let book-cover(
  series: "普通高中教科书（通识实验本）",
  title: "AI学",
  subtitle: "模型演进 · 生成修辞 · 交互通识",
  tagline: "沿技术脉络、生成修辞与理性协作三条线索，系统认识当代主流人工智能。",
  level: "必　修",
  volume: "第一册",
  banner-color: rgb("#C88E3B"),
  sub-band-color: rgb("#8C5E22"),
  editors: "AI学教材编写组　编",
  cover-img: none,
) = {
  let is-blue = (banner-color == rgb("#3B789E") or sub-band-color == rgb("#23506D") or volume == "第二册")
  let motif-color = if is-blue { rgb("#2C6485").transparentize(82%) } else { rgb("#8C5E22").transparentize(82%) }
  let motif-soft  = if is-blue { rgb("#2C6485").transparentize(89%) } else { rgb("#8C5E22").transparentize(89%) }
  let frame-color = if is-blue { rgb("#2C6485").transparentize(58%) } else { rgb("#8C5E22").transparentize(58%) }

  page(margin: 0pt, header: none, footer: none, fill: rgb("#FFFDF6"))[
    // 封面古典教科书外框压线 + 中腰学科几何母题底纹（极淡矢量线稿，消除贴纸悬浮感）
    #place(top + left, dx: 7.5mm, dy: 8.5mm)[
      #rect(width: 195mm, height: 271mm, stroke: 0.55pt + frame-color, radius: 1.5pt)
    ]
    #place(top + left, dx: 9mm, dy: 10mm)[
      #rect(width: 192mm, height: 268mm, stroke: 0.28pt + motif-color, radius: 1pt)
    ]

    #if is-blue [
      // 下册几何母题：正交坐标标尺 + 单位圆与向量弦长辅助线
      #place(top + left, dx: 18mm, dy: 92mm)[
        #line(length: 174mm, stroke: 0.6pt + motif-soft)
      ]
      #place(top + left, dx: 105mm, dy: 68mm)[
        #line(start: (0pt, 0pt), end: (0pt, 96mm), stroke: 0.6pt + motif-soft)
      ]
      #place(top + left, dx: 132mm, dy: 52mm)[
        #circle(radius: 34mm, stroke: (paint: motif-color, thickness: 0.75pt, dash: "dashed"))
      ]
      #place(top + left, dx: 146mm, dy: 66mm)[
        #circle(radius: 20mm, stroke: 0.5pt + motif-soft)
      ]
      #place(top + left, dx: 166mm, dy: 86mm)[
        #line(start: (0pt, 0pt), end: (-22mm, -26mm), stroke: 0.8pt + motif-color)
        #line(start: (0pt, 0pt), end: (-30mm, 14mm), stroke: 0.8pt + motif-color)
        #line(start: (-22mm, -26mm), end: (-30mm, 14mm), stroke: (paint: frame-color, thickness: 0.65pt, dash: "dotted"))
      ]
    ] else [
      // 上册几何母题：经纬刻度标尺 + 自注意力多点连接轨道圆弧
      #place(top + left, dx: 18mm, dy: 92mm)[
        #line(length: 174mm, stroke: 0.6pt + motif-soft)
      ]
      #for (i, xp) in (26mm, 54mm, 82mm, 110mm, 138mm, 166mm, 184mm).enumerate() [
        #place(top + left, dx: xp, dy: 90.5mm)[
          #line(start: (0pt, 0pt), end: (0pt, if calc.rem(i, 2) == 0 { 4mm } else { 2.4mm }), stroke: 0.6pt + motif-color)
        ]
      ]
      #place(top + left, dx: 122mm, dy: 56mm)[
        #circle(radius: 30mm, stroke: (paint: motif-soft, thickness: 0.65pt, dash: "dashed"))
      ]
      #place(top + left, dx: 18mm, dy: 92mm)[
        #curve(
          stroke: 0.75pt + motif-color,
          curve.move((14mm, 0mm)),
          curve.cubic((38mm, -26mm), (90mm, -26mm), (118mm, 0mm)),
        )
      ]
      #place(top + left, dx: 18mm, dy: 92mm)[
        #curve(
          stroke: 0.6pt + motif-soft,
          curve.move((44mm, 0mm)),
          curve.cubic((74mm, 22mm), (122mm, 22mm), (154mm, 0mm)),
        )
      ]
    ]

    // 顶部学科主色识别条（2019人教新课标经典设计）
    #rect(width: 210mm, height: 4.5mm, fill: sub-band-color)

    #grid(
      columns: (122mm, 88mm),
      // 左上区：标准“普通高中教科书”徽标框 + 副标导言
      box(
        width: 122mm,
        height: 98mm,
        inset: (top: 12mm, left: 18mm, right: 10mm),
      )[
        // 2019 人教版左上角标志性“普通高中教科书”铭牌
        #box(
          stroke: 0.75pt + sub-band-color,
          radius: 1.5pt,
          fill: white,
          inset: (x: 7pt, y: 4.5pt),
        )[
          #grid(
            columns: (auto, auto),
            column-gutter: 6pt,
            align: horizon,
            box(width: 11pt, height: 11pt, fill: sub-band-color, radius: 1.5pt)[
              #align(center + horizon, text(font: f-sans, size: 7pt, fill: white, weight: "bold")[教])
            ],
            [
              #text(font: f-sans, size: 10.5pt, fill: rgb("#1E1E1E"), weight: "bold", tracking: 1.2pt)[普通高中教科书]
              #h(3pt)
              #text(font: f-kai, size: 8pt, fill: c-muted)[（通识实验本）]
            ],
          )
        ]

        #v(9mm)
        #text(font: f-sans, size: 8.2pt, fill: sub-band-color, tracking: 1.6pt)[ARTIFICIAL INTELLIGENCE]
        #v(3mm)
        #text(font: f-display, size: 15.5pt, fill: rgb("#231F1A"), weight: "bold")[#subtitle]
        #v(3.5mm)
        #line(length: 78mm, stroke: 0.65pt + banner-color)
        #v(3.5mm)
        #set text(font: f-kai, size: 9.6pt, fill: rgb("#4E453B"))
        #set par(leading: 0.92em)
        #tagline
      ],

      // 右上区：2019 人教版现代几何主书名色块牌
      box(
        width: 88mm,
        height: 98mm,
        inset: (top: 0mm, left: 8mm, right: 16mm),
      )[
        #box(
          width: 64mm,
          fill: banner-color,
          inset: (top: 10mm, bottom: 7mm, x: 5mm),
          radius: (bottom: 3pt),
        )[
          #box(
            width: 100%,
            fill: white,
            inset: (top: 7.2mm, bottom: 6.5mm, x: 4mm),
          )[
            #align(center)[
              #text(font: f-display, size: 32pt, weight: "bold", fill: rgb("#161616"), tracking: 3pt)[#title]
              #v(3.2mm)
              #line(length: 34mm, stroke: 0.6pt + banner-color)
              #v(3.5mm)
              #text(font: f-sans, size: 12pt, fill: rgb("#333333"), tracking: 2pt)[#level]
            ]
          ]
          #v(4mm)
          #align(center)[
            #text(font: f-sans, size: 13.5pt, fill: white, weight: "bold", tracking: 2pt)[#volume]
          ]
        ]
      ]
    )

    // 中下部：统一彩铅蜡笔淡彩群像插图无缝融入暖白纸面
    #place(bottom + center, dy: -15mm)[
      #if cover-img != none {
        box(width: 204mm, height: 180mm, clip: true)[
          #image(cover-img, width: 204mm, height: 180mm, fit: "contain")
        ]
      }
    ]

    // 底部：标准教科书出版社/编者底栏
    #place(bottom + left)[
      #box(
        width: 210mm,
        height: 14mm,
        fill: sub-band-color,
        inset: (x: 18mm, y: 3.5mm),
      )[
        #set text(font: f-serif, size: 10pt, fill: white)
        #align(horizon)[
          #grid(
            columns: (1fr, auto),
            [#text(font: f-sans, tracking: 1pt)[#editors]],
            text(size: 9pt, fill: rgb("#F4EFE6"))[硅基通识教育出版中心 · 2026],
          )
        ]
      ]
    ]
  ]
}

#let inner-title-page(
  series: "普通高中教科书（通识实验本）",
  title: "AI学",
  level: "必　修",
  volume: "第一册",
  editors: "AI学教材编写组　编",
) = {
  page(margin: 0pt, header: none, footer: none, fill: white)[
    #pad(top: 22mm, left: 24mm, right: 24mm)[
      #box(stroke: 0.65pt + rgb("#444444"), inset: (x: 7pt, y: 4pt))[
        #text(font: f-sans, size: 10pt, fill: rgb("#222222"), tracking: 1pt)[#series]
      ]
      #v(34mm)
      #align(center)[
        #text(font: f-display, size: 38pt, weight: "bold", tracking: 4pt, fill: rgb("#141414"))[#title]
        #v(12mm)
        #line(length: 64mm, stroke: 0.8pt + rgb("#333333"))
        #v(4mm)
        #text(font: f-sans, size: 14.5pt, fill: rgb("#222222"), tracking: 2pt)[#level　#volume]
        #v(4mm)
        #line(length: 64mm, stroke: 0.4pt + rgb("#777777"))
      ]
    ]
    #place(bottom + center, dy: -26mm)[
      #align(center)[
        #set text(font: f-serif, size: 11pt, fill: rgb("#222222"))
        #editors \
        #v(4mm)
        #text(font: f-sans, size: 10.5pt, tracking: 1.5pt)[硅基通识教育出版中心] \
        #v(2mm)
        #text(size: 9.5pt, fill: rgb("#555555"))[· 北　京 ·]
      ]
    ]
  ]
}

#let copyright-page(volume: "第一册", focus-note: "主流人工智能发展脉络、生成语言风格分析与人机协作基础") = {
  page(header: none, footer: none)[
    #v(6mm)
    #set text(size: 9.5pt, fill: rgb("#2B2B2B"))
    #grid(
      columns: (24mm, 1fr),
      row-gutter: 8pt,
      text(font: f-sans)[总 主 编：], [高健坤（人类主编统筹、原创编排与终审把关）],
      text(font: f-sans)[本册主编：], [高健坤 / AI学开源教材编写组],
      text(font: f-sans)[硅基荣誉编审：], [#text(font: f-kai)[Gemini · Claude · ChatGPT · DeepSeek · Kimi · Qwen · GLM（特邀联合编审）]],
      text(font: f-sans)[特邀评议：], [#text(font: f-kai)[MiniMax · 文心 ERNIE · 豆包 Seed / Seedance · Grok · MiMo · 百川 Baichuan]],
      text(font: f-sans)[分册定位：], [#focus-note],
      text(font: f-sans)[美工插图：], [统一粗炭笔哑光粉彩 Q 版插画组（致敬社区开源共创设定）],
    )

    #v(11mm)
    // 模拟真实教材 CIP 图书在版编目数据框
    #box(
      width: 100%,
      stroke: 0.55pt + rgb("#888888"),
      inset: (x: 10pt, y: 8pt),
    )[
      #set text(size: 8.6pt, fill: rgb("#333333"))
      #set par(leading: 0.78em, spacing: 0.98em)
      #text(font: f-sans, weight: "bold")[图书在版编目（CIP）参考体例数据] \
      AI学. 必修. #volume / AI学教材编写组编. — 通识实验版. — 2026.12 \
      普通高中人工智能通识课程实验教科书 \
      Ⅰ. ①A… Ⅱ. ①A… Ⅲ. ①人工智能—高中—教材 Ⅳ. ①G634.67 \
      #text(fill: c-muted)[【第 0 号思考题】在现行著作权法下，上方“硅基荣誉编审”与“特邀评议”模型群能否登记为法定合作作者？请结合第一册第八章与第二册第八章的分析框架独立作答（学完本套教材后回看）。]
    ]

    #v(6mm)
    #line(length: 100%, stroke: 0.6pt + rgb("#999999"))
    #v(4mm)
    #set text(size: 8.8pt, fill: rgb("#333333"))
    #grid(
      columns: (1fr, 1fr),
      column-gutter: 14pt,
      row-gutter: 6pt,
      [普通高中教科书（通识实验本）　#strong[AI学]（必修 #volume）], [开　　本：210 毫米 × 297 毫米（ISO A4）],
      [出　　版：硅基通识教育出版中心], [版　　次：2026 年 12 月第 1 版],
      [形象致谢：ZipZipPipe《大AI和小AI们》少女版及 #box[`ai-chan-sheets`] 社区], [共享与授权：教材图文采用 CC BY-NC-SA 4.0（署名—非商业共享；商用须另行授权）；模板与脚本采用 MIT 协议开源],
    )
    #v(4mm)
    #line(length: 100%, stroke: 0.6pt + rgb("#999999"))
    #v(4mm)
    #text(size: 8.6pt, fill: c-muted)[版权声明：Copyright © 2026 高健坤。本教材课程体系、正文叙事、数理推导与终审定稿由人类作者统筹完成并承担最终责任；转载、打印或二次改编请保留作者署名与协议说明。]
    #v(1fr)
  ]
}

// ============================================================================
// 2. 标准 2019 人教版动态页码引导点 `目　录` 组件体系
// ============================================================================
#let pg-at(lbl) = context {
  let locs = query(lbl)
  if locs.len() > 0 {
    str(counter(page).at(locs.first().location()).first())
  } else {
    "—"
  }
}

#let toc-dots() = box(
  width: 1fr,
  inset: (x: 4pt),
  repeat(text(fill: rgb("#9E9589"), size: 8.5pt)[#h(1.8pt).#h(1.8pt)]),
)

#let renjiao-toc-banner(title: "目　　录", subtitle: none) = context {
  let acc = book-accent.get()
  block(width: 100%, breakable: false, below: 10pt)[
    #align(center)[
      #text(font: f-display, size: 21pt, weight: "bold", fill: rgb("#1A1A1A"), tracking: 4pt)[#title]
      #if subtitle != none [
        #v(2pt)
        #text(font: f-kai, size: 9pt, fill: c-muted)[#subtitle]
      ]
    ]
    #v(4pt)
    #line(length: 100%, stroke: 1.5pt + acc)
    #v(-2.2pt)
    #line(length: 100%, stroke: 0.45pt + acc)
  ]
}

#let toc-front-row(label-text, lbl) = context {
  let acc = book-accent.get()
  block(width: 100%, above: 4pt, below: 5pt)[
    #grid(
      columns: (auto, 1fr, auto),
      align: bottom,
      text(font: f-sans, size: 10.4pt, fill: acc, weight: "bold")[#label-text],
      toc-dots(),
      text(font: f-serif, size: 10.4pt, fill: acc, weight: "bold")[#pg-at(lbl)],
    )
  ]
}

#let toc-chapter(ch-num, ch-title, lbl, items: ()) = context {
  let acc = book-accent.get()
  block(width: 100%, breakable: false, above: 7.5pt, below: 5.5pt)[
    // 章标题色带行（正宗 2019 人教版目录章头样式）
    #box(
      width: 100%,
      fill: accent-tint(acc),
      radius: 2pt,
      inset: (x: 7.5pt, y: 4.5pt),
      stroke: (left: 2.8pt + acc),
    )[
      #grid(
        columns: (auto, 1fr, auto),
        column-gutter: 6pt,
        align: horizon,
        box(
          fill: acc,
          radius: 2pt,
          inset: (x: 5pt, y: 1.8pt),
        )[
          #text(font: f-sans, size: 9.0pt, fill: white, weight: "bold")[#ch-num]
        ],
        text(font: f-sans, size: 10.5pt, fill: rgb("#1C1A18"), weight: "bold")[#ch-title],
        text(font: f-serif, size: 10.5pt, fill: acc, weight: "bold")[#pg-at(lbl)],
      )
    ]
    #v(4.5pt)
    #set par(leading: 0.68em, justify: false)
    // 节与特色活动行（带经典引导点 ........ 页码）
    #for item in items [
      #let kind = item.at(0)
      #let txt  = item.at(1)
      #let slbl = item.at(2)
      #if kind == "sec" [
        #pad(left: 14pt, right: 2pt)[
          #block(spacing: 5.5pt)[
            #grid(
              columns: (auto, 1fr, auto),
              align: bottom,
              text(font: f-serif, size: 9.8pt, fill: c-text)[#txt],
              toc-dots(),
              text(font: f-serif, size: 9.8pt, fill: c-text)[#pg-at(slbl)],
            )
          ]
        ]
      ] else [
        #pad(left: 26pt, right: 2pt)[
          #block(spacing: 5.2pt)[
            #grid(
              columns: (auto, 1fr, auto),
              align: bottom,
              [
                #box(
                  height: 0.68em,
                  baseline: -0.05em,
                  align(
                    horizon,
                    box(
                      stroke: 0.55pt + acc,
                      radius: 1.5pt,
                      fill: white,
                      inset: (x: 4.2pt, y: 2.1pt),
                    )[#text(font: f-sans, size: 7.6pt, top-edge: "bounds", bottom-edge: "bounds", fill: acc)[#kind]],
                  ),
                )
                #h(4pt)
                #text(font: f-kai, size: 9.4pt, fill: rgb("#46403A"))[#txt]
              ],
              toc-dots(),
              text(font: f-serif, size: 9.4pt, fill: c-muted)[#pg-at(slbl)],
            )
          ]
        ]
      ]
    ]
  ]
}

// ============================================================================
// 3. 标准 2019 人教版明朗情境章首页（告别深黑底块，零暗底白斑隐患，纯正课本美学！）
// ============================================================================
#let chapter-opener(
  num: "第1章",
  title: "",
  sections: (),
  intro: [],
  img-path: none,
  epigraph: none,
  lbl: none,
) = {
  current-chapter.update(num + "　" + title)
  show-footer.update(true)
  pagebreak(weak: true)
  if lbl != none [#metadata(num) #lbl]
  context {
    let acc = book-accent.get()
    let tint = accent-tint(acc)
    let bdr = accent-border(acc)

    block(
      width: 100%,
      breakable: false,
      above: 0pt,
      below: 15pt,
    )[
      #line(length: 100%, stroke: 2.2pt + acc)
      #v(-1.8pt)
      #line(length: 100%, stroke: 0.5pt + bdr)
      #v(10.5pt)
      #grid(
        columns: (1fr, 39mm),
        column-gutter: 13pt,
        align: horizon,
        [
          #box(
            fill: acc,
            radius: 2.5pt,
            inset: (x: 9.5pt, y: 4pt),
          )[
            #text(font: f-sans, size: 11.0pt, fill: white, weight: "bold", tracking: 1.2pt)[#num]
          ]
          #block(width: 100%, above: 9pt, below: 9.5pt)[
            #set par(leading: 0.84em, justify: false)
            #text(font: f-display, size: 18.6pt, fill: rgb("#181614"), weight: "bold", tracking: 0.5pt)[#title]
          ]
          #box(
            width: 100%,
            fill: tint,
            stroke: (left: 2pt + acc),
            inset: (x: 10pt, y: 6.5pt),
            radius: (right: 2.5pt),
          )[
            #set par(leading: 0.88em, justify: false)
            #text(font: f-sans, size: 9.0pt, fill: acc, weight: "bold")[本章导览]#h(5pt)#text(font: f-serif, size: 9.4pt, fill: rgb("#2C2926"))[
              #for (idx, s) in sections.enumerate() [
                #if idx > 0 [#h(3pt)#text(fill: acc, weight: "bold")[·]#h(3pt)]#text(fill: acc, weight: "bold")[第 #(idx + 1) 节] #s
              ]
            ]
          ]
          #v(8.5pt)
          #block(width: 100%, below: 0pt)[
            #set text(font: f-kai, size: 10.3pt, fill: c-text)
            #set par(leading: 0.98em, justify: true)
            #text(font: f-sans, size: 9.7pt, fill: acc, weight: "bold")[【本章导言】]#h(2pt)#intro
            #if epigraph != none [
              #v(2pt)
              #align(right)[
                #text(font: f-kai, size: 9.4pt, fill: c-muted)[#epigraph]
              ]
            ]
          ]
        ],
        align(center + horizon)[
          #if img-path != none {
            let raw = measure(image(img-path))
            let aspect = raw.width / raw.height
            let w = calc.min(40mm.to-absolute(), 48mm.to-absolute() * aspect)
            image(img-path, width: w)
          }
        ],
      )
      #v(10pt)
      #line(length: 100%, stroke: 0.75pt + bdr)
    ]
  }
}

// ============================================================================
// 4. 2019 人教版标志性节首双招牌：`问题探讨` + `本节聚焦`
// ============================================================================
#let sec-title(sec-num, title, lbl: none) = context {
  let acc = book-accent.get()
  block(breakable: false, sticky: true, above: 22pt, below: 11pt)[
    #if lbl != none [#metadata(sec-num) #lbl]
    #grid(
      columns: (auto, 1fr),
      column-gutter: 11.5pt,
      align: horizon,
      box(
        fill: acc,
        radius: (top-left: 2pt, bottom-left: 2pt, top-right: 8pt, bottom-right: 2pt),
        inset: (x: 10.5pt, y: 5.2pt),
      )[
        #text(font: f-sans, size: 11.8pt, fill: white, weight: "bold", tracking: 1pt)[#sec-num]
      ],
      block[
        #set par(leading: 0.82em, justify: false)
        #text(font: f-display, size: 17.0pt, fill: rgb("#161616"), weight: "bold", tracking: 0.4pt)[#title]
      ],
    )
    #v(3.8mm)
    #line(length: 100%, stroke: 0.8pt + accent-border(acc))
  ]
}

// 节首双招牌组件（每章第1节或重点戏剧冲突节使用）
#let section-intro-panel(
  scenario: [],
  questions: (),
  focus: (),
) = context {
  let acc = book-accent.get()
  let tint = accent-tint(acc)
  let bdr = accent-border(acc)

  block(width: 100%, breakable: false, sticky: true, above: 6pt, below: 13.5pt)[
    #grid(
      columns: (1fr, 50mm),
      column-gutter: 6mm,
      align: top,
      // 左侧：人教版标志性【问题探讨】
      box(
        width: 100%,
        fill: tint,
        stroke: 0.7pt + bdr,
        radius: 3.5pt,
        inset: (x: 11pt, top: 2pt, bottom: 9.5pt),
      )[
        #box(
          fill: acc,
          radius: (bottom: 3pt),
          inset: (x: 8pt, y: 3pt),
        )[
          #text(font: f-sans, size: 9.8pt, fill: white, weight: "bold", tracking: 1pt)[问题探讨]
        ]
        #v(5pt)
        #block(width: 100%, below: 0pt)[
          #set text(font: f-kai, size: 10.6pt, fill: rgb("#26221E"))
          #set par(leading: 0.94em, spacing: 1.20em, justify: true)
          #h(2em)#scenario
        ]
        #if questions.len() > 0 [
          #v(5.5pt)
          #line(length: 100%, stroke: (paint: bdr, thickness: 0.55pt, dash: "dashed"))
          #v(4pt)
          #block(below: 4pt)[#text(font: f-sans, size: 9.8pt, fill: acc, weight: "bold")[讨论]]
          #set text(font: f-serif, size: 10.2pt, fill: c-text)
          #set par(leading: 0.86em, justify: true)
          #for (idx, q) in questions.enumerate() [
            #block(width: 100%, above: if idx == 0 { 0pt } else { 6.5pt }, below: 0pt)[
              #grid(
                columns: (auto, 1fr),
                column-gutter: 3.5pt,
                align: top,
                [#(idx + 1).],
                [#q],
              )
            ]
          ]
        ]
      ],

      // 右侧：人教版标志性【本节聚焦】
      box(
        width: 100%,
        fill: white,
        stroke: (top: 2.4pt + acc, left: 0.6pt + bdr, right: 0.6pt + bdr, bottom: 0.6pt + bdr),
        radius: (bottom: 3.5pt),
        inset: (x: 10pt, y: 8.5pt),
      )[
        #align(center)[
          #text(font: f-sans, size: 10.4pt, fill: acc, weight: "bold", tracking: 1.5pt)[本节聚焦]
        ]
        #v(4pt)
        #line(length: 100%, stroke: 0.5pt + bdr)
        #v(5.5pt)
        #set text(font: f-kai, size: 10.0pt, fill: rgb("#2C2824"))
        #set par(justify: false, leading: 0.84em)
        #for (idx, f) in focus.enumerate() [
          #block(width: 100%, above: if idx == 0 { 0pt } else { 6.5pt }, below: 0pt)[
            #grid(
              columns: (auto, 1fr),
              column-gutter: 4pt,
              align: top,
              text(fill: acc, weight: "bold")[▸],
              [#f],
            )
          ]
        ]
      ]
    )
  ]
}

// 轻量节首引子（去双框化，保留情境故事/问题感与极简看点，让版面呼吸）
#let section-lead(hook, focus: ()) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  block(width: 100%, breakable: false, sticky: true, above: 4pt, below: 11.5pt)[
    #box(
      width: 100%,
      stroke: (left: 2.2pt + acc),
      inset: (left: 10.5pt, right: 2pt, top: 2.5pt, bottom: 2.5pt),
    )[
      #set text(font: f-kai, size: 10.7pt, fill: rgb("#2B2620"))
      #set par(leading: 0.96em, justify: true, spacing: 1.15em)
      #hook
      #if focus.len() > 0 [
        #v(4.5pt)
        #text(font: f-sans, size: 9.0pt, fill: acc, weight: "bold")[本节看点：]
        #text(font: f-kai, size: 9.5pt, fill: c-muted)[#focus.join("  ·  ")]
      ]
    ]
  ]
}

// ============================================================================
// 5. 无框融合插图与正宗 2019 人教版旁栏体系（`旁栏思考` / `相关信息` / `学科交叉`）
// ============================================================================
// 自适应紧贴图像缩放器：精确按 min(max-w, max-h * 宽高比) 计算真实宽度，零幽灵高度盒、零框内白边
#let smart-image(img-path, max-w: 98%, max-h: 82mm, framed: false, bdr: none) = context layout(ly => {
  let raw = measure(image(img-path))
  let aspect = raw.width / raw.height
  let avail-w = if type(max-w) == ratio { ly.width * max-w } else { max-w.to-absolute() }
  let w = calc.min(avail-w, max-h.to-absolute() * aspect)
  let pic = image(img-path, width: w)
  align(center, if framed {
    box(radius: 3.5pt, clip: true, stroke: 0.65pt + bdr, pic)
  } else {
    pic
  })
})

// 整页跨栏王牌图版组件（专为《最后的晚餐》等史诗长卷提供独立破栏大画幅 + 近通栏居中解说）
#let hero-spread(
  title: "",
  kind: "与社会的联系",
  img-path: none,
  fig-id: none,
  img-caption: "",
  max-h: 94mm,
  bleed-x: 11mm,
  text-pad-x: 9mm,
  footer-content: none,
  body,
) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  pagebreak(weak: true)
  block(width: 100%, above: 0pt, below: 8pt)[
    #grid(
      columns: (auto, 1fr),
      column-gutter: 8pt,
      align: horizon,
      box(fill: acc, radius: 2pt, inset: (x: 8pt, y: 2.8pt))[
        #text(font: f-sans, size: 9.8pt, fill: white, weight: "bold", tracking: 1pt)[#kind]
      ],
      text(font: f-display, size: 13.8pt, fill: rgb("#181614"), weight: "bold")[#title],
    )
    #v(4pt)
    #line(length: 100%, stroke: 1.4pt + acc)
  ]
  if img-path != none [
    #block(width: 100%, breakable: false, above: 3pt, below: 7pt)[
      #pad(x: -bleed-x)[#smart-image(img-path, max-w: 100%, max-h: max-h)]
      #if img-caption != "" or fig-id != none [
        #v(4pt)
        #set text(font: f-kai, size: 9.5pt, fill: c-muted)
        #set par(leading: 0.78em, justify: false)
        #align(center)[#if fig-id != none [#text(font: f-sans, size: 9.3pt, fill: c-text)[图 #fig-id]　#img-caption] else [#img-caption]]
      ]
    ]
  ]
  block(width: 100%, below: 6pt)[
    #pad(x: text-pad-x)[
      #set text(font: f-kai, size: 10.3pt, fill: rgb("#292623"))
      #set par(leading: 0.90em, justify: true, spacing: 0.96em)
      #body
    ]
  ]
  if footer-content != none [
    #v(2pt)
    #line(length: 100%, stroke: (paint: bdr, thickness: 0.6pt, dash: "dashed"))
    #v(5pt)
    #footer-content
  ]
  pagebreak(weak: true)
}

#let blend-figure(img-path, fig-id: none, caption: "", max-h: 104mm, max-w: 100%, placement: none) = {
  let inner = block(
    width: 100%,
    breakable: false,
    above: if placement == none { 9.5pt } else { 0pt },
    below: if placement == none { 10.5pt } else { 0pt },
  )[
    #if img-path != none {
      smart-image(img-path, max-w: max-w, max-h: max-h)
    }
    #if caption != "" or fig-id != none [
      #v(5pt)
      #set text(font: f-kai, size: 9.7pt, fill: c-muted)
      #set par(leading: 0.78em, justify: false)
      #align(center)[#if fig-id != none [#text(font: f-sans, size: 9.4pt, fill: c-text)[图 #fig-id]　#caption] else [#caption]]
    ]
  ]
  if placement != none {
    figure(placement: placement, gap: 5pt, inner)
  } else {
    inner
  }
}

#let side-figure = blend-figure

// 实景摄影与胶片对比图组件（细线圆角紧贴裁切，符合 2019 人教版纪实配图规范）
#let photo-figure(img-path, fig-id: none, caption: "", max-h: 66mm, width: 88%, placement: none) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  let inner = block(
    width: 100%,
    breakable: false,
    above: if placement == none { 10pt } else { 0pt },
    below: if placement == none { 11pt } else { 0pt },
  )[
    #if img-path != none {
      smart-image(img-path, max-w: width, max-h: max-h, framed: true, bdr: bdr)
    }
    #if caption != "" or fig-id != none [
      #v(5pt)
      #set text(font: f-kai, size: 9.7pt, fill: c-muted)
      #set par(leading: 0.78em, justify: false)
      #align(center)[#if fig-id != none [#text(font: f-sans, size: 9.4pt, fill: c-text)[图 #fig-id]　#caption] else [#caption]]
    ]
  ]
  if placement != none {
    figure(placement: placement, gap: 5pt, inner)
  } else {
    inner
  }
}

// 去框化极简旁栏批注（透明融纸 + 左侧主题竖线，告别封闭色盒与框线疲劳）
#let side-note(kind: "相关信息", body) = context {
  let acc = book-accent.get()
  block(
    width: 100%,
    breakable: true,
    fill: none,
    stroke: (left: 1.8pt + acc),
    inset: (left: 9.5pt, right: 2pt, y: 2.5pt),
    above: 8.5pt,
    below: 8.5pt,
  )[
    #block(below: 3.5pt)[
      #if kind == "思考" [
        #box(
          height: 0.68em,
          baseline: 0em,
          align(horizon, circle(radius: 5pt, fill: acc, align(center + horizon, text(font: f-sans, size: 7pt, fill: white, weight: "bold")[?]))),
        )
        #h(3pt)
      ]
      #text(font: f-sans, size: 9.6pt, fill: acc, weight: "bold")[#kind]
    ]
    #set text(font: f-kai, size: 10.0pt, fill: rgb("#2F2B26"))
    #set par(leading: 0.90em, justify: true, spacing: 1.12em)
    #body
  ]
}

// 局部图文+旁栏伴生绕排（模拟人教版主栏+外侧旁栏视觉节奏！）
#let figure-aside(
  side: "right",
  fig-width: 60mm,
  img-path: none,
  fig-id: none,
  caption: "",
  max-h: 66mm,
  extra-card: none,
  body,
) = {
  let eff-w = calc.max(fig-width, 54mm)
  let eff-h = max-h
  let fig-col = [
    #if img-path != none [
      #blend-figure(img-path, fig-id: fig-id, caption: caption, max-h: eff-h, max-w: 100%)
    ]
    #if extra-card != none [
      #v(3pt)
      #extra-card
    ]
  ]
  block(width: 100%, above: 8.5pt, below: 10pt)[
    #if side == "left" {
      grid(columns: (eff-w, 1fr), column-gutter: 7mm, align: top, fig-col, body)
    } else {
      grid(columns: (1fr, eff-w), column-gutter: 7mm, align: top, body, fig-col)
    }
  ]
}

// 半文半图对称混排组件（图占约 44% 宽，文占约 51% 宽，打破通栏长文视觉疲劳）
#let half-split(
  side: "right",
  fig-width: 75mm,
  img-path: none,
  fig-id: none,
  caption: "",
  max-h: 96mm,
  framed: false,
  valign: horizon,
  extra-card: none,
  body,
) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  let fig-col = [
    #if img-path != none [
      #block(width: 100%, breakable: false)[
        #smart-image(img-path, max-w: 100%, max-h: max-h, framed: framed, bdr: bdr)
        #if caption != "" or fig-id != none [
          #v(4.5pt)
          #set text(font: f-kai, size: 9.5pt, fill: c-muted)
          #set par(leading: 0.78em, justify: false)
          #align(center)[#if fig-id != none [#text(font: f-sans, size: 9.2pt, fill: c-text)[图 #fig-id]　#caption] else [#caption]]
        ]
      ]
    ]
    #if extra-card != none [
      #v(4pt)
      #extra-card
    ]
  ]
  block(width: 100%, breakable: false, above: 9pt, below: 10.5pt)[
    #if side == "left" {
      grid(columns: (fig-width, 1fr), column-gutter: 6mm, align: valign, fig-col, body)
    } else {
      grid(columns: (1fr, fig-width), column-gutter: 6mm, align: valign, body, fig-col)
    }
  ]
}

#let spread-block(side: "left", sidebar: [], main: []) = {
  if side == "left" {
    grid(columns: (48mm, 1fr), column-gutter: 6mm, align: top, sidebar, main)
  } else {
    grid(columns: (1fr, 48mm), column-gutter: 6mm, align: top, main, sidebar)
  }
}

// 去框化 info-card：左竖线开放式资料批注（无整块填充背景）
#let info-card(glyph: "资", title: "相关信息", body) = context {
  let acc = book-accent.get()
  block(
    width: 100%,
    breakable: true,
    fill: none,
    stroke: (left: 2.0pt + acc),
    inset: (left: 11pt, right: 2pt, top: 3pt, bottom: 3pt),
    above: 9.5pt,
    below: 9.5pt,
  )[
    #block(breakable: false, sticky: true, below: 4pt)[
      #col-badge(glyph, color: acc) #h(4pt) #text(font: f-sans, size: 10.1pt, fill: acc, weight: "bold")[#title]
    ]
    #set text(font: f-kai, size: 10.3pt, fill: rgb("#2B2620"))
    #set par(leading: 0.92em, justify: true, spacing: 1.16em)
    #h(1.8em)#body
  ]
}

// ============================================================================
// 6. 通透 Outline 缺口胶囊公式/定理框（保留用户喜爱的宽松呼吸感，融合人教科学方法徽标）
// ============================================================================
#let outline-box(
  glyph: "律",
  title: "核心规律",
  stroke-color: none,
  mascot: none,
  tip: none,
  tip-title: "数理推论 · 高阶使用技巧",
  body,
) = context {
  let sc = if stroke-color != none { stroke-color } else { book-accent.get() }
  block(
    width: 100%,
    breakable: false,
    above: 12.5pt,
    below: 10pt,
  )[
    #box(
      width: 100%,
      radius: 5pt,
      fill: none,
      stroke: 0.9pt + sc,
      inset: (top: 14.5pt, bottom: 11pt, left: 14pt, right: 12.5pt),
    )[
      #place(top + left, dx: 0pt, dy: -22pt)[
        #box(fill: c-paper, inset: (x: 6pt, y: 1.5pt))[
          #col-badge(glyph, color: sc) #h(4pt) #text(font: f-sans, size: 10.8pt, fill: sc, weight: "bold")[#title]
        ]
      ]
      #set par(leading: 0.96em, justify: true, spacing: 1.24em)
      #set list(tight: false, spacing: 1.18em, body-indent: 0.45em)
      #set enum(tight: false, spacing: 1.18em, body-indent: 0.45em)
      #if mascot != none {
        grid(
          columns: (1fr, 25mm),
          column-gutter: 9pt,
          align: horizon,
          body,
          align(center + horizon, image(mascot, width: 24mm, height: 24mm, fit: "contain")),
        )
      } else {
        body
      }
      #if tip != none [
        #v(7.5pt)
        #line(length: 100%, stroke: (paint: accent-border(sc), thickness: 0.55pt, dash: "dashed"))
        #block(above: 7.5pt, below: 0pt)[
          #set text(font: f-kai, size: 10.3pt, fill: rgb("#2B2620"))
          #set par(leading: 0.90em, justify: true, spacing: 1.12em)
          #col-badge("技", color: sc) #h(3pt) #text(font: f-sans, size: 10.0pt, fill: sc, weight: "bold")[#tip-title：]#tip
        ]
      ]
    ]
  ]
}

#let theorem-box(name, statement, proof: none, mascot: none, tip: none, tip-title: "数理推论 · 高阶使用技巧") = {
  outline-box(glyph: "理", title: name, stroke-color: c-sci-blue, mascot: mascot, tip: tip, tip-title: tip-title)[
    #block(below: if proof != none { 8pt } else { 0pt })[#statement]
    #if proof != none [
      #line(length: 100%, stroke: (paint: c-sci-light, thickness: 0.55pt, dash: "dashed"))
      #block(above: 9pt)[
        #set text(font: f-kai, size: 10.6pt)
        #set par(leading: 0.92em, justify: true, spacing: 1.16em)
        #text(font: f-sans, size: 10.0pt, fill: c-sci-blue, weight: "bold")[【简证】]#h(2pt)#proof
      ]
    ]
  ]
}

// 标准人教版【例题】样式（方头标签 + 楷体解析，题干防孤行且允许长解析自然跨页）
#let example-box(num, title, problem, solution) = context {
  let acc = book-accent.get()
  block(
    width: 100%,
    breakable: true,
    stroke: (left: 2.2pt + accent-border(acc)),
    inset: (left: 13.5pt, y: 5pt),
    above: 10pt,
    below: 10pt,
  )[
    #set par(leading: 0.94em, justify: true, spacing: 1.18em)
    #block(breakable: false, sticky: true, below: 6.5pt)[
      #block(breakable: false, sticky: true, below: 5pt)[
        #box(height: 0.82em, baseline: 0.08em, align(horizon, box(fill: acc, radius: 2pt, inset: (x: 5pt, y: 1.4pt))[#text(font: f-sans, size: 9.6pt, fill: white, weight: "bold")[例题 #num]]))
        #h(4pt)
        #text(font: f-sans, size: 11.1pt, fill: acc, weight: "bold")[#title]
      ]
      #h(2em)#problem
    ]
    #block(above: 7pt)[
      #set text(font: f-kai, size: 10.6pt)
      #set par(leading: 0.90em, justify: true, spacing: 1.16em)
      #text(font: f-sans, size: 10.0pt, fill: acc, weight: "bold")[【解析】]#h(2pt)#solution
    ]
  ]
}

// 无框情境对谈带（保留拟人对话趣味，单轮不断裂，多轮可自然跨页，头像放大至 20mm）
#let dialogue-strip(title: none, ..turns) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  let pos-turns = turns.pos()
  block(width: 100%, breakable: true, above: 13.5pt, below: 13.5pt)[
    #if title != none [
      #block(breakable: false, sticky: true, below: 9pt)[
        #col-badge("剧", color: acc) #h(4pt) #text(font: f-sans, size: 10.6pt, fill: acc, weight: "bold")[#title]
      ]
    ]
    #for (idx, turn) in pos-turns.enumerate() [
      #let (avatar, speaker, words) = turn
      #block(width: 100%, breakable: false, above: if idx == 0 { 0pt } else { 9pt }, below: 0pt)[
        #grid(
          columns: (21mm, 1fr),
          column-gutter: 8pt,
          align: horizon,
          if avatar != none { image(avatar, width: 20mm, height: 20mm, fit: "contain") } else { [] },
          box(
            width: 100%,
            radius: 5pt,
            fill: rgb("#FFFEFA"),
            stroke: 0.65pt + bdr,
            inset: (x: 11.5pt, y: 8.5pt),
          )[
            #set text(size: 10.5pt)
            #set par(leading: 0.88em, justify: true, spacing: 1.12em)
            #text(font: f-sans, size: 10.0pt, fill: acc, weight: "bold")[#speaker：]#words
          ]
        )
      ]
    ]
  ]
}

// 轻量化【思考·讨论】栏目（左双色边界 + 开放纸面，无整块阴影背景）
#let discussion-box(title: "思考·讨论", body) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  block(
    width: 100%,
    breakable: true,
    fill: none,
    stroke: (left: 2.2pt + acc),
    inset: (left: 11.5pt, right: 4pt, top: 3.5pt, bottom: 3.5pt),
    above: 11.5pt,
    below: 11.5pt,
  )[
    #block(breakable: false, sticky: true, below: 5pt)[
      #box(
        height: 0.82em,
        baseline: 0.08em,
        align(
          horizon,
          box(fill: acc, radius: 2pt, inset: (x: 6pt, y: 1.8pt))[
            #text(font: f-sans, size: 9.6pt, fill: white, weight: "bold")[思考·讨论]
          ],
        ),
      )
      #if title != "思考·讨论" and title != "思考与讨论" [
        #h(5pt)
        #text(font: f-sans, size: 10.5pt, fill: acc, weight: "bold")[#title]
      ]
    ]
    #set text(size: 10.6pt)
    #set par(leading: 0.92em, justify: true, spacing: 1.16em)
    #body
  ]
}

// 开放式杂志级【科学漫步 / 与社会的联系】拓展阅读栏（顶部细彩线 + 底部细收尾线，无封闭边框）
#let science-walk(kind: "科学漫步", title: "", img-path: none, img-caption: none, max-h: 64mm, body) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  let is-wide = if img-path != none {
    let raw = measure(image(img-path))
    (raw.width / raw.height) >= 1.32
  } else {
    false
  }
  block(
    width: 100%,
    breakable: if img-path == none or is-wide { true } else { false },
    stroke: (top: 1.35pt + acc, bottom: 0.55pt + bdr),
    fill: none,
    inset: (x: 2pt, y: 9.5pt),
    above: 12pt,
    below: 12pt,
  )[
    #block(breakable: false, sticky: true, below: 7.5pt)[
      #grid(
        columns: (auto, 1fr),
        column-gutter: 8pt,
        align: horizon,
        box(fill: acc, radius: 2pt, inset: (x: 7pt, y: 2.5pt))[
          #text(font: f-sans, size: 10.0pt, fill: white, weight: "bold", tracking: 1pt)[#kind]
        ],
        text(font: f-display, size: 12.6pt, fill: rgb("#1E1C1A"), weight: "bold")[#title],
      )
    ]
    #set text(font: f-kai, size: 10.6pt, fill: rgb("#292623"))
    #set par(leading: 0.94em, justify: true, spacing: 1.18em)
    #set list(tight: false, spacing: 1.12em, body-indent: 0.45em)
    #set enum(tight: false, spacing: 1.12em, body-indent: 0.45em)
    #if img-path != none {
      if is-wide {
        block(width: 100%, breakable: false, below: 7pt)[
          #smart-image(img-path, max-w: 98%, max-h: max-h, framed: true, bdr: bdr)
          #if img-caption != none [
            #v(3pt)
            #align(center, text(font: f-kai, size: 9.5pt, fill: c-muted)[#img-caption])
          ]
        ]
        body
      } else {
        grid(
          columns: (1fr, 48mm),
          column-gutter: 6mm,
          align: top,
          body,
          blend-figure(img-path, caption: if img-caption != none { img-caption } else { "" }, max-h: 48mm, max-w: 100%),
        )
      }
    } else {
      body
    }
  ]
}

// ============================================================================
// 7. 小节标题、三线表、探究·实践与标准人教版【练习与应用（概念检测 + 拓展应用）】
// ============================================================================
#let sub-heading(title) = context {
  let acc = book-accent.get()
  block(breakable: false, sticky: true, above: 20.5pt, below: 10pt)[
    #set par(leading: 0.82em, justify: false)
    #text(font: f-sans, size: 12.6pt, fill: acc, weight: "bold", tracking: 0.3pt)[#title]
  ]
}

#let renjiao-table(columns: (), headers: (), inset-y: 6.5pt, ..cells) = context {
  let acc = book-accent.get()
  block(width: 100%, breakable: true, above: 9.5pt, below: 9.5pt)[
    #set text(size: 10.0pt)
    #set par(justify: false, leading: 0.82em, spacing: 1.05em)
    #show table.cell: set block(breakable: false)
    #table(
      columns: columns,
      align: (x, y) => {
        let col-w = columns.at(x, default: auto)
        if y == 0 or x == 0 {
          center + horizon
        } else if type(col-w) == ratio and col-w <= 16% {
          center + horizon
        } else {
          left + horizon
        }
      },
      inset: (x: 7.5pt, y: inset-y),
      stroke: (x, y) => (
        top: if y == 0 { 1.2pt + acc } else if y == 1 { 0.75pt + acc } else { 0.4pt + rgb("#E2D9C8") },
        bottom: 1.2pt + acc,
        left: none,
        right: none,
      ),
      fill: (x, y) => if y == 0 { accent-tint(acc) } else if calc.rem(y, 2) == 0 { c-tbl-alt } else { white },
      table.header(..headers.map(h => text(font: f-sans, size: 10.2pt, fill: acc, weight: "bold")[#h])),
      ..cells.pos(),
    )
  ]
}

#let lab-header(kind: "探究·实践", num: "", title: "", lbl: none) = context {
  let acc = book-accent.get()
  block(breakable: false, sticky: true, above: 19pt, below: 9.5pt)[
    #if lbl != none [#metadata(title) #lbl]
    #grid(
      columns: (auto, auto, 1fr),
      column-gutter: 9pt,
      align: horizon,
      box(fill: acc, radius: 2.5pt, inset: (x: 9.5pt, y: 4.5pt))[
        #text(font: f-sans, size: 10.8pt, fill: white, weight: "bold", tracking: 1pt)[
          #if kind == "实验活动" [探究·实践 #num] else [#kind #if num != "" [#num]]
        ]
      ],
      block[
        #set par(leading: 0.80em, justify: false)
        #text(font: f-display, size: 14.2pt, fill: rgb("#181818"), weight: "bold", tracking: 0.3pt)[#title]
      ],
      line(length: 100%, stroke: (paint: accent-border(acc), thickness: 0.9pt, dash: "dotted")),
    )
  ]
}

#let lab-sub(label) = context {
  let acc = book-accent.get()
  block(breakable: false, sticky: true, above: 14.5pt, below: 7.5pt)[
    #text(font: f-sans, size: 10.5pt, fill: acc, weight: "bold")[【#label】]
  ]
}

#let rounded-section-panel(glyph: "整", title: "", lbl: none, new-page: false, body) = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  if new-page { pagebreak(weak: true) } else { v(6pt) }
  block(width: 100%, breakable: true, above: 11pt, below: 9pt)[
    #block(breakable: false, sticky: true, below: 10pt)[
      #if lbl != none [#metadata(title) #lbl]
      #grid(
        columns: (auto, 1fr),
        column-gutter: 8pt,
        align: horizon,
        box(
          fill: acc,
          radius: 2.5pt,
          inset: (x: 11pt, y: 5pt),
        )[
          #text(font: f-sans, size: 11.4pt, fill: white, weight: "bold", tracking: 1pt)[#title]
        ],
        line(length: 100%, stroke: 1pt + bdr),
      )
    ]
    #body
  ]
}

// 2019 人教版【练习与应用】内设子标题与标准客观题组件（一、概念检测 + 二、拓展应用）
#let practice-sub(label) = context {
  let acc = book-accent.get()
  block(breakable: false, sticky: true, above: 13pt, below: 7.5pt)[
    #text(font: f-sans, size: 10.5pt, fill: acc, weight: "bold")[#label]
  ]
}

// 标准人教版括号判断题：题干 ............ （　　）
#let tf-q(num, statement) = block(width: 100%, breakable: false, above: 6.5pt, below: 6.5pt)[
  #set text(size: 11.1pt)
  #set par(leading: 0.88em, justify: true)
  #pad(left: 0.8em)[
    #grid(
      columns: (auto, 1fr, auto),
      column-gutter: (2pt, 8pt),
      align: (top, top, bottom),
      [（#num）],
      [#statement],
      text(font: f-serif)[（　　）],
    )
  ]
]

// 标准人教版四选一单选题（严格满足：题间距 > 选项行距 > 题干与选项间距 > 同选项折行内距）
#let mc-q(num, stem, a, b, c, d) = {
  let opt-cell(lbl, content) = grid(
    columns: (auto, 1fr),
    column-gutter: 3.5pt,
    align: top,
    [#lbl.],
    [#content],
  )
  block(width: 100%, breakable: false, above: 12pt, below: 12pt)[
    #set par(leading: 0.90em, justify: true)
    #block(width: 100%, below: 8.2pt)[
      #set text(size: 11.1pt)
      #grid(
        columns: (auto, 1fr),
        column-gutter: 4pt,
        align: top,
        [#num.],
        [#stem #h(1fr) #box[（　　）]],
      )
    ]
    #pad(left: 1.25em)[
      #set text(size: 10.5pt)
      #set par(leading: 0.76em, justify: false)
      #grid(
        columns: (1fr, 1fr),
        column-gutter: 14pt,
        row-gutter: 10.2pt,
        opt-cell("A", a), opt-cell("B", b),
        opt-cell("C", c), opt-cell("D", d),
      )
    ]
  ]
}

#let method-review-box(title: "", body) = {
  outline-box(glyph: "法", title: "科学方法：" + title)[
    #set text(font: f-kai, size: 10.0pt)
    #h(2em)#body
  ]
}

#let flow-diagram(steps: (), caption: "机制流程示意") = context {
  let acc = book-accent.get()
  let bdr = accent-border(acc)
  block(width: 100%, breakable: false, spacing: 10pt)[
    #for (idx, st) in steps.enumerate() [
      #rect(
        width: 100%,
        radius: 3.5pt,
        stroke: 0.75pt + bdr,
        fill: white,
        inset: (y: 7pt, x: 7pt),
      )[
        #align(center, text(font: f-serif, size: 9.0pt, fill: c-text)[#st])
      ]
      #if idx < steps.len() - 1 [
        #v(-4pt)
        #align(center, text(size: 8.8pt, fill: acc)[↓])
        #v(-4pt)
      ]
    ]
    #v(2pt)
    #align(center, text(font: f-kai, size: 8.7pt, fill: c-muted)[#caption])
  ]
}
