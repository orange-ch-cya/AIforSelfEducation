# 来源登记

正文里每个事实句都要能追到这里的某一行。格式 JSON Lines，一行一条：

```json
{"id":"src-0001","title":"AI-Xue 项目仓库","url":"https://github.com/aporiafox/AI-Xue","fetched_at":"2026-12-13","sha256":"<快照文件哈希>","kind":"repo","snapshot":"snapshots/src-0001.md","used_in":["blueprint/ch01.md","content/ch01.typ"]}
```

| 字段 | 说明 |
|---|---|
| `id` | `src-` + 4 位序号，全局唯一，按登记顺序递增 |
| `title` | 人看得懂的名字 |
| `url` | 原始地址 |
| `fetched_at` | 抓取日期（快照时间） |
| `sha256` | 快照文件的内容哈希；正文引用的是快照，不是活链接 |
| `kind` | `repo` `paper` `doc` `news` `book` `video` `other` |
| `snapshot` | 快照文件相对路径，如 `snapshots/src-0002.md`；`tools/ci_check.py` 按此校验 |
| `used_in` | 用到它的文件，方便反查 |

快照放 `sources/snapshots/src-NNNN.md`（网页转纯文本；PDF 原件用 `.pdf`），`registry.jsonl` 的 `snapshot` 字段写相对路径；大文件走 LFS 或压缩。

规则：

- 先登记再写正文。没有登记就引用，等于没引用。
- 链接三个月后可能变，快照 + 哈希才是可复现的那份。
- 来源失效时把 `kind` 旁标注 `stale: true`，不要直接删——删了正文就断链。
- 抓取脚本归 T05 任务，未完成前手动登记也接受。
