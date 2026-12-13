# 协作规范

## 第一次开机（做一次）

```bash
# 1. 在 GitHub 新建私有仓库 ai-textbook，把三人加为 collaborator
# 2. 本地
git init -b main
git add .
git commit -m "chore: 初始化模板与协作基建"
git remote add origin git@github.com:<org>/ai-textbook.git
git push -u origin main

# 3. 分支保护：Settings → Branches → main 要求 PR + 1 review + CI 通过
# 4. 服务器部署：见 server/README.md（用只读 deploy key 拉仓库）
```

TypeScript 无需安装；Typst 用仓库自带的 `vendor/typst`（Linux x86_64）。Mac/Windows 各自装同版本 `typst-cli`。

## 分支与提交

| 改动 | 分支名 | 例子 |
|---|---|---|
| 章节正文 | `chNN-<名>-<slug>` | `ch01-zhang-基础概念` |
| 模板/工具/服务器 | `feat-<slug>` `fix-<slug>` | `fix-标题压线` |
| 紧急修 | `hotfix-<slug>` | `hotfix-断行` |

- 提交信息：`类型: 中文简述`，类型取 `feat|fix|docs|style|refactor|chore|content`。
- 一个 PR 只做一件事，超过 400 行拆分。
- **禁止直推 `main`**。合并用 squash，合并后删分支。

## 写作规范（v0：直接写 Typst）

当前不写 Markdown 中间层，正文直接写 Typst，因为组件已经在本机验证编译通过。等 `tools/md2typ` 做出来再批量迁移。

- 一篇正文 = 一个 `content/chNN/slug.typ`，开头固定：

```typst
#import "../../template/textbook-theme.typ": *
#show: renjiao-book.with(accent: c-gold, vol-name: "必修 第一册")
```

- **只用 stable 组件**（模板已导出，顺序即出现顺序）：
  `chapter-opener` `sec-title` `section-intro-panel` `p` `sub-heading` `outline-box`
  `theorem-box` `example-box` `side-note` `science-walk` `dialogue-strip` `lab-header`
  `lab-sub` `practice-sub` `tf-q` `mc-q` `renjiao-table` `smart-image` `blend-figure`
  `photo-figure` `half-split` `spread-block` `flow-diagram` `method-review-box` `discussion-box`
- 章节级组件（`book-cover` `inner-title-page` `copyright-page` `toc-*`）只在整书入口用，不写进章文件。
- 一页内正文不超过 3 个并列组件块；例题必须带「解析」段；公式框后必须有一句人话解释。
- 事实句必须有出处：来源先登记到 `sources/registry.jsonl`，PR 描述里写新增的 `src-XXXX`。自动校验等 `tools/src-check.py`，在此之前人工查。

## 评审规则

- 作者不能自审自合；另一人 review，另一个人合并（三人时合并人 = 第三人，两人时合并人 = reviewer）。
- Reviewer 看四件事：能不能编译、有没有事实硬伤、教学顺序对不对、术语是否与术语表一致。
- CI 红了先修，不要先合并再修（`main` 必须永远可编译）。

## 资产规则

- 图片 >2 MB 必须走 Git LFS（`.gitattributes` 已配）；单文件 >50 MB 不进仓库，放服务器或图床，正文引用 URL + 快照。
- 优先矢量（SVG）和脚本生成（`tools/figures/`），不要手绘 PNG。
- `output/`、`*.pdf`（除 `assets/` 内已有图）不进 git。

## 发布

- 每次 `main` 更新由服务器自动构建，预览站地址见 `server/README.md`。
- 给外部的 PDF：打 tag（`v0.1`），服务器把成品复制到 `output/release/<tag>/`，人工检查后下载分发。

## 禁止

- 不提交 `_smoke.typ` 之外的测试稿到 `main`。
- 不改 `vendor/` 里的二进制版本（升级要单独 PR 并全体确认）。
- 不在 PR 里顺手重构无关文件。
