#!/usr/bin/env python3
"""内容质量检查（只查机器能判的，不替代人审）。

用法：
  python3 tools/qa.py                  # 正式模式：content/ 无正文 = 失败
  python3 tools/qa.py --allow-empty    # CI 过渡期：无正文放行并打印醒目提示
  python3 tools/qa.py --strict         # 正文过短（<500 字）也算失败

每条规则输出 PASS/FAIL/SKIP 与原因；任一条 FAIL 则 exit 1。规则：

  1. 正文存在（非 `_` 草稿、非术语表）
  2. 构建产物存在且页数 > 0（output/ 下与正文同构的 PDF）
  3. 正文无占位词（TODO/FIXME/待补/待定/占位…）
  4. 章首结构符合模板：import 主题 → #show: renjiao-book → #chapter-opener 四参数
  5. 引用断言能对上 sources/registry.jsonl（v0 还没有引用标注时跳过并说明）
  6. 术语一致性（content/术语表.typ 存在时；正文不得出现术语变体拼写）
  7. 素材不用绝对路径
  8. 正文长度（默认提醒，--strict 下算失败）

术语表格式约定（qa 只认这三种，避免猜）：
  - Typst 列表项：`- 注意力机制：把 query/key 映射到权重的计算`
  - 调用形式：`#term("注意力机制", ...)`（若以后模板提供）
  - 表格行：`| 注意力机制 | 说明 |`
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import Counter
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONTENT = ROOT / "content"
OUTPUT = ROOT / "output"
REGISTRY = ROOT / "sources" / "registry.jsonl"
GLOSSARY = CONTENT / "术语表.typ"
MIN_CHARS = 500

PLACEHOLDERS = re.compile(r"\b(TODO|FIXME|TBD|XXX)\b|待补|待定|占位|placeholder|待写|待完善", re.I)
ABS_PATH = re.compile(r'(image|include)\s*\(\s*"/(?:home|Users|tmp)')
IMPORT_THEME = re.compile(r'#\s*import\s+"([^"]*textbook-theme\.typ)"')
SHOW_BOOK = re.compile(r"#\s*show\s*:\s*renjiao-book\b")
USE_BOOK_WITH = re.compile(r"#\s*show\s*:\s*renjiao-book\.with\s*\(")
OPENER = re.compile(r"#chapter-opener\s*\(")
OPENER_ARGS = ("num", "title", "sections", "intro")
CITE_PATTERNS = (
    re.compile(r"\[\^(src-\d{4})\]"),                # 中间层 Markdown 写法，v0 预留
    re.compile(r"@(src-\d{4})\b"),                    # Typst 引用 @src-0001
    re.compile(r"#cite\(\s*<\s*(src-\d{4})\s*>"),      # Typst #cite(<src-0001>)
    re.compile(r"<(src-\d{4})>"),                    # Typst 脚注标签 <src-0001>
)
GLOSSARY_ITEM = re.compile(r"^\s*[-*+]\s+(.+?)\s*[：:]\s*\S")
GLOSSARY_CALL = re.compile(r'#term\(\s*"([^"]+)"')
GLOSSARY_ROW = re.compile(r"^\s*\|\s*([^|]+?)\s*\|")
GLOSSARY_HEADER_WORDS = {"术语", "词条", "名称", "说明", "term", "Term"}

STATUS_ICON = {"PASS": "✓", "FAIL": "✗", "SKIP": "-"}


@dataclass
class Result:
    status: str
    name: str
    detail: str


results: list[Result] = []


def add(status: str, name: str, detail: str) -> None:
    results.append(Result(status, name, detail))


# ---------------------------------------------------------------------------
# 小工具
# ---------------------------------------------------------------------------
def body_files() -> list[Path]:
    """正文文件：content/**/*.typ，去掉 _ 草稿与术语表。"""
    if not CONTENT.is_dir():
        return []
    return sorted(
        p for p in CONTENT.rglob("*.typ")
        if not p.name.startswith("_") and p.name != "术语表.typ"
    )


def line_of(src: str, pos: int) -> int:
    return src.count("\n", 0, pos) + 1


def rel_of(path: Path) -> str:
    try:
        return str(path.relative_to(ROOT))
    except ValueError:  # 外部路径（自测/临时目录）原样显示
        return str(path)


def read_text(path: Path) -> str:
    return path.read_text(encoding="utf-8")


def limited(items: list[str], limit: int = 3) -> str:
    shown = "；".join(items[:limit])
    if len(items) > limit:
        shown += f"；…等 {len(items)} 处"
    return shown


def count_pdf_pages(path: Path) -> int:
    """不依赖外部库数 PDF 页数：先数 /Type/Page 对象，再退回页面树 /Count。

    Typst 输出的 PDF 对象默认不压缩，两种特征都在；解析失败返回 0。
    """
    try:
        data = path.read_bytes()
    except OSError:
        return 0
    pages = len(re.findall(rb"/Type\s*/Page(?![A-Za-z])", data))
    if pages:
        return pages
    counts = [int(x) for x in re.findall(rb"/Count\s+(\d+)", data)]
    return max(counts) if counts else 0


def paren_block(src: str, open_idx: int) -> str:
    """从 `(` 开始取配平的括号内容（参数文本）。"""
    if open_idx < 0 or open_idx >= len(src) or src[open_idx] != "(":
        found = src.find("(", max(open_idx, 0))
        if found < 0:
            return ""
        open_idx = found
    depth = 0
    for i in range(open_idx, len(src)):
        ch = src[i]
        if ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return src[open_idx + 1:i]
    return src[open_idx + 1:]


def chapter_structure_issues(path: Path) -> list[str]:
    src = read_text(path)
    rel = rel_of(path)
    issues: list[str] = []

    m_import = IMPORT_THEME.search(src)
    m_show = SHOW_BOOK.search(src)
    m_opener = OPENER.search(src)
    if not m_import:
        issues.append(f"{rel}: 缺 `#import \"…/textbook-theme.typ\": *`")
    if not m_show:
        issues.append(f"{rel}: 缺 `#show: renjiao-book(...)` 套版")
    if not m_opener:
        issues.append(f"{rel}: 缺 `#chapter-opener(...)` 章首页")

    if m_import and m_show and m_import.start() > m_show.start():
        issues.append(f"{rel}: `#import` 应在 `#show` 之前")
    if m_show and m_opener and m_opener.start() < m_show.start():
        issues.append(f"{rel}: `#chapter-opener` 应在 `#show` 之后")
    if m_show and not USE_BOOK_WITH.search(src):
        issues.append(f"{rel}: 固定开头应为 `#show: renjiao-book.with(accent: …, vol-name: …)`")
    if m_opener:
        args = paren_block(src, m_opener.end() - 1)
        for name in OPENER_ARGS:
            if not re.search(rf"\b{name}\s*:", args):
                issues.append(f"{rel}: `#chapter-opener` 缺 `{name}:` 参数")
    return issues


def placeholder_hits(src: str) -> list[tuple[int, str]]:
    return [(line_of(src, m.start()), m.group(0)) for m in PLACEHOLDERS.finditer(src)]


def extract_citations(src: str) -> set[str]:
    refs: set[str] = set()
    for pattern in CITE_PATTERNS:
        refs.update(pattern.findall(src))
    return refs


def load_registry_ids() -> tuple[set[str] | None, str]:
    if not REGISTRY.is_file():
        return None, "sources/registry.jsonl 不存在"
    ids: set[str] = set()
    try:
        for lineno, line in enumerate(REGISTRY.read_text(encoding="utf-8").splitlines(), 1):
            if not line.strip():
                continue
            try:
                row = json.loads(line)
            except json.JSONDecodeError as exc:
                return None, f"registry.jsonl:{lineno} JSON 非法（{exc.msg}）"
            if isinstance(row, dict) and row.get("id"):
                ids.add(str(row["id"]))
    except OSError as exc:
        return None, f"registry.jsonl 读取失败：{exc}"
    return ids, ""


def glossary_terms(text: str) -> list[str]:
    terms: list[str] = []
    seen: set[str] = set()
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("//"):
            continue
        m = GLOSSARY_CALL.search(line)
        if not m:
            m = GLOSSARY_ITEM.match(line) or GLOSSARY_ROW.match(line)
        if not m:
            continue
        term = m.group(1).strip()
        if not term or term in GLOSSARY_HEADER_WORDS or re.fullmatch(r"[-:|\s]+", term):
            continue
        if term not in seen:
            seen.add(term)
            terms.append(term)
    return terms


# ---------------------------------------------------------------------------
# 规则 1：正文存在
# ---------------------------------------------------------------------------
def check_content_exists(files: list[Path], allow_empty: bool) -> None:
    if files:
        add("PASS", "正文存在",
            f"{len(files)} 篇：" + "、".join(rel_of(f) for f in files[:5])
            + (f" 等 {len(files)} 篇" if len(files) > 5 else ""))
        return
    hint = "content/ 下只有 _ 开头的草稿或没有 .typ；正式构建不允许空内容。"
    if allow_empty:
        add("PASS", "正文存在", "--allow-empty 放行：" + hint + "（仅限 M1 之前）")
    else:
        add("FAIL", "正文存在", hint + " 临时跑 CI 才用 --allow-empty。")


# ---------------------------------------------------------------------------
# 规则 2：构建产物存在且页数 > 0
# ---------------------------------------------------------------------------
def check_products(files: list[Path]) -> None:
    if not files:
        add("SKIP", "构建产物", "无正文，跳过")
        return
    missing: list[str] = []
    zero: list[str] = []
    total_pages = 0
    for src in files:
        pdf = OUTPUT / src.relative_to(CONTENT).with_suffix(".pdf")
        if not pdf.is_file():
            missing.append(rel_of(pdf))
            continue
        pages = count_pdf_pages(pdf)
        if pages <= 0:
            zero.append(rel_of(pdf))
        else:
            total_pages += pages
    if missing or zero:
        parts = []
        if missing:
            parts.append(f"缺 PDF：{limited(missing)}")
        if zero:
            parts.append(f"页数为 0/无法解析：{limited(zero)}")
        add("FAIL", "构建产物", "；".join(parts) + "（先跑 python3 tools/build.py）")
    else:
        add("PASS", "构建产物", f"{len(files)} 个 PDF，共 {total_pages} 页，均 ≥ 1 页")


# ---------------------------------------------------------------------------
# 规则 3：占位词
# ---------------------------------------------------------------------------
def check_placeholders(files: list[Path]) -> None:
    if not files:
        add("SKIP", "占位词", "无正文，跳过")
        return
    hits: list[str] = []
    for path in files:
        for line, word in placeholder_hits(read_text(path)):
            hits.append(f"{rel_of(path)}:{line} `{word}`")
    if hits:
        add("FAIL", "占位词", f"{len(hits)} 处：" + limited(hits))
    else:
        add("PASS", "占位词", "无 TODO/FIXME/待补/待定/占位类词")


# ---------------------------------------------------------------------------
# 规则 4：章首结构
# ---------------------------------------------------------------------------
def check_chapter_structure(files: list[Path]) -> None:
    if not files:
        add("SKIP", "章首结构", "无正文，跳过")
        return
    issues: list[str] = []
    for path in files:
        issues.extend(chapter_structure_issues(path))
    if issues:
        add("FAIL", "章首结构", f"{len(issues)} 处：" + limited(issues))
    else:
        add("PASS", "章首结构",
            "import 主题 → #show: renjiao-book.with(...) → #chapter-opener(num/title/sections/intro) 齐全")


# ---------------------------------------------------------------------------
# 规则 5：引用断言能对上 registry
# ---------------------------------------------------------------------------
def check_citations(files: list[Path]) -> None:
    refs: set[str] = set()
    for path in files:
        refs.update(extract_citations(read_text(path)))
    if not refs:
        add("SKIP", "引用断言",
            "正文 0 处 `[^src-NNNN]`/`@src-NNNN`/`#cite(<src-NNNN>)`/`<src-NNNN>` 标签；"
            "v0 直写 Typst 尚未接入引用，按约定跳过（M1 起必须接 sources/registry.jsonl）")
        return
    ids, err = load_registry_ids()
    if ids is None:
        add("FAIL", "引用断言", f"有 {len(refs)} 个引用，但无法核对来源：{err}")
        return
    unknown = sorted(refs - ids)
    if unknown:
        add("FAIL", "引用断言",
            f"{len(unknown)} 个引用 id 不在 registry：{limited(unknown)}；先登记来源再引用")
    else:
        add("PASS", "引用断言",
            f"{len(refs)} 个引用 id 全部对上 sources/registry.jsonl（{len(ids)} 条登记）")


# ---------------------------------------------------------------------------
# 规则 6：术语一致性（术语表存在时）
# ---------------------------------------------------------------------------
def check_glossary(files: list[Path]) -> None:
    if not GLOSSARY.is_file():
        add("SKIP", "术语一致性",
            "未找到 content/术语表.typ（FRAMEWORK §7 要求 M2 前建立），跳过")
        return
    terms = glossary_terms(read_text(GLOSSARY))
    if not terms:
        add("SKIP", "术语一致性",
            "术语表存在但没解析出条目（只认 `- 术语：定义`、`#term(\"术语\")`、`| 术语 |` 表格行），跳过")
        return
    if not files:
        add("PASS", "术语一致性", f"术语表 {len(terms)} 条；正文暂无内容")
        return

    duplicates = [t for t, n in Counter(terms).items() if n > 1]  # 已去重，保留分支以防改格式
    variants: list[str] = []
    hits = 0
    for path in files:
        src = read_text(path)
        for term in terms:
            # 允许字间空白/大小写差异，用来发现「同一术语的变体拼写」
            pattern = re.compile(r"[ \t]*".join(re.escape(ch) for ch in term), re.I)
            for m in pattern.finditer(src):
                hits += 1
                if m.group(0) != term:
                    variants.append(f"{rel_of(path)}:{line_of(src, m.start())} "
                                    f"`{m.group(0)}` ≠ 规范 `{term}`")
    if duplicates or variants:
        parts = []
        if duplicates:
            parts.append("重复条目：" + limited(duplicates))
        if variants:
            parts.append(f"{len(variants)} 处变体：" + limited(variants))
        add("FAIL", "术语一致性", "；".join(parts))
    else:
        add("PASS", "术语一致性", f"术语表 {len(terms)} 条；正文命中 {hits} 处，无变体拼写")


# ---------------------------------------------------------------------------
# 规则 7：素材绝对路径
# ---------------------------------------------------------------------------
def check_abs_paths(files: list[Path]) -> None:
    if not files:
        add("SKIP", "绝对路径", "无正文，跳过")
        return
    hits: list[str] = []
    for path in files:
        src = read_text(path)
        for m in ABS_PATH.finditer(src):
            hits.append(f"{rel_of(path)}:{line_of(src, m.start())} `{m.group(1)}(...)`")
    if hits:
        add("FAIL", "绝对路径", f"{len(hits)} 处用了绝对路径，应放 assets/ 走相对路径：" + limited(hits))
    else:
        add("PASS", "绝对路径", "素材引用均为相对路径")


# ---------------------------------------------------------------------------
# 规则 8：正文长度
# ---------------------------------------------------------------------------
def check_lengths(files: list[Path], strict: bool) -> None:
    if not files:
        add("SKIP", "正文长度", "无正文，跳过")
        return
    lengths = [(path, len(re.sub(r"\s", "", read_text(path)))) for path in files]
    short = [(rel_of(p), n) for p, n in lengths if n < MIN_CHARS]
    if not short:
        total = sum(len(read_text(p)) for p in files)
        add("PASS", "正文长度", f"{len(files)} 篇均 ≥ {MIN_CHARS} 字（共 {total} 字符）")
    elif strict:
        add("FAIL", "正文长度",
            f"{len(short)} 篇不足 {MIN_CHARS} 字：" + limited([f"{p}（{n} 字）" for p, n in short]))
    else:
        add("PASS", "正文长度",
            f"最短 {min(n for _, n in lengths)} 字；{len(short)} 篇 < {MIN_CHARS} 字"
            f"（提醒，--strict 下算失败）")


# ---------------------------------------------------------------------------
def print_results() -> int:
    print()
    for i, r in enumerate(results, 1):
        print(f"{STATUS_ICON[r.status]} {r.status:<4} [{i}/{len(results)}] {r.name} — {r.detail}")
    counts = Counter(r.status for r in results)
    print(f"\n结果：{counts['PASS']} PASS / {counts['FAIL']} FAIL / {counts['SKIP']} SKIP")
    if counts["FAIL"]:
        print("✗ 内容检查未通过")
        return 1
    suffix = f"（{counts['SKIP']} 项跳过，见上）" if counts["SKIP"] else ""
    print(f"✓ 内容检查通过{suffix}")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description="内容质量检查（机器能判的部分）")
    parser.add_argument("--allow-empty", action="store_true",
                        help="content/ 无正文时按通过处理（仅 CI 过渡期使用）")
    parser.add_argument("--strict", action="store_true", help="正文过短也判失败")
    args = parser.parse_args()

    files = body_files()
    if not files and args.allow_empty:
        print("⚠⚠ content/ 下没有正文，--allow-empty 放行。")
        print("   这只适用于 M1（第一篇正文）之前；M1 起必须去掉该开关，让空内容失败。\n")

    check_content_exists(files, args.allow_empty)
    check_products(files)
    check_placeholders(files)
    check_chapter_structure(files)
    check_citations(files)
    check_glossary(files)
    check_abs_paths(files)
    check_lengths(files, args.strict)

    return print_results()


if __name__ == "__main__":
    sys.exit(main())
