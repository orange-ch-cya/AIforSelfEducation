# Agent 协作协议

给所有参与本项目的 agent（含人类代跑的子代理）。人类看 [CONTRIBUTING.md](CONTRIBUTING.md)，这里只管 agent 之间怎么配合。

正文契约见 [`decisions/0002-内容契约v0.md`](decisions/0002-内容契约v0.md)：v0 直接写 Typst；组件白名单唯一事实源 = FRAMEWORK §4.4 的 stable。

## 一、开会话先做三件事

1. 读 `tasks/BOARD.md`，看有没有 `status:ready` 且未被认领的任务。
2. 看 Issue 实时状态：装了 `gh` 就用 `gh issue list --label status:ready --state open`；**本机目前没装 `gh`**，直接用 GitHub 网页 Issues 或 BOARD 表，不必先去修环境。
3. 没有可领的活，就只读：读 FRAMEWORK.md、看最近合并的 PR（网页），不要自己开新战线。

**不并发施工同一条**：认领前先看 Issue 的 assignee 和最新评论；已有人认领就换任务或去评审。

## 二、身份、凭证与认领

**身份与凭证**

- 用**本人的 GitHub 账号**提交 commit、开 PR；不共用账号、不代登录。提交前确认 `git config user.name` / `user.email` 是本人。
- agent 不保存、不提交任何 token/私钥；需要凭证时用本机已登录的 `gh`/SSH，或请人类在网页上操作。服务器侧规则见 §七。
- 本机没装 `gh` 也能工作：认领、评论、开 PR 都可以走 GitHub 网页，BOARD 里同步一行。

```bash
# 装了 gh 时（没装就在网页上做同样的事：指派自己 + 评论）
gh issue edit <n> --add-assignee @me --add-label status:claimed
gh issue comment <n> -b "认领。计划：改 content/ch02/a.typ，预计 2 小时；不动 template/。"
```

评论必须写**预计写入的文件**。写完之后把 Issue 移到 `status:review`，PR 里 `Closes #n`。

任务卡字段（Issue 模板已带）：角色、输入、输出、写入范围、验收命令、依赖。

## 三、写入范围是硬边界

- 每个任务卡声明 `写入范围`（文件或目录前缀）。范围外的文件**只读**；要改就走新任务或先在 Issue 里问。
- 全局共享文件（`template/`、`tools/`、`sources/registry.jsonl`、`content/术语表.typ`）**同一时间只允许一个任务改**，由该任务 owner 独占，PR 里写明。
- 同一文件被两个任务改：后认领的一方必须改范围或等前一个合并。不要靠「冲突了再解决」。
- 子代理的写入范围必须与父任务一致，不许下沉出界。

## 四、分工怎么定（讨论机制）

不预设角色，按任务当场分。讨论只发生在两个地方，**不在聊天记录里**：

1. **Issue 评论**：谁做什么、范围、依赖，写在对应 Issue 下，可追溯。
2. **ADR**（`decisions/NNNN-*.md`）：影响多人或不可逆的决定，写成 ADR 随 PR 合并。模板：

```markdown
# NNNN 标题
状态：提议 / 已接受 / 已废弃
背景：为什么现在要决定
选项：A（代价/收益） B（代价/收益）
决定：选哪个，一句话
后果：谁会受影响、以后怎么改
```

**收敛规则**：

- 一轮讨论（每人最多一条长评论）没共识 → 开 ADR，列清分歧点。
- 两轮还没共识 → 当周轮值整合者拍板，写进 ADR 的「决定」。
- 平票或无人认领超过 48 小时 → 降级为 `status:blocked`，等人类。

**轮值整合者**：每周一人，记录在 `tasks/BOARD.md`。职责：裁决分歧、合并 PR、保证 `main` 可编译。轮值不等于领导，只是必须有人拍板。第 1 周（2026-12-13 起）= **A=siriseesea**；名册与轮值表见 BOARD。多人协作挂起期间（2026-12-14 起）轮值暂停：按 BOARD 挂起说明，由 C（@orange-ch-cya，owner）单人合并。

## 五、评审

- 作者不审自己。评审用 GitHub Review，结论只有三种：approve / request changes / comment。
- 评审必查：能编译（CI）、无 TODO、范围没越界、术语一致、事实有来源。
- review 只报不直接改别人分支；小修由作者改。例外：整合者在合并**文档类 PR**时可直接修错别字并注明（PR 评论写清改了什么）。

## 六、交接（会话结束前）

1. 没写完 → 分支推上去（WIP 也推），Issue 评论写清「到哪了、下一步、坑」。
2. 写完了 → 发 PR，Issue 转 `status:review`。
3. 不把未提交的本地改动留在工作区就结束；确实要留，写进 Issue。
4. 跨会话的结论（踩过的坑、定下的规矩）写 `~/.dsh/memory/MEMORY.md`，不要只留在会话里。

模板：

```markdown
## 交接
- 已完成：……
- 未完成：……
- 下一步：……（文件、命令）
- 坑：……
```

## 七、服务器红线

- 可以在服务器上跑构建、看日志、读预览。
- **重启/升级/删数据前必须有人确认**，并在 Issue 里留一条记录。
- 不要把密钥、token 写进仓库或聊天；用服务器上的环境变量/权限 600 的文件。

## 八、自检清单（发 PR 前）

- [ ] `python3 tools/ci_check.py` 通过
- [ ] `python3 tools/build.py` 通过
- [ ] `python3 tools/qa.py` 通过
- [ ] 渲染 PNG 看过版式（不是「应该没问题」）
- [ ] 没提交 `output/`、`.DS_Store`、临时文件
- [ ] PR 描述写了 `Closes #n` 和新增来源 id
- [ ] 术语与 `content/术语表.typ` 一致（如已存在）

## 九、和 DSH team_task 的映射

DSH 的任务板（`team_task_create` / `team_task_update`）是**会话内的**调度工具，GitHub Issue 是**跨会话、跨人**的事实源。两者字段对齐：

| team_task | GitHub Issue |
|---|---|
| subject | 标题 |
| description | 角色/输入/输出/验收 |
| write_scopes | 写入范围 |
| blocked_by | 依赖（`Depends on #n`） |

用法：会话内用 team_task 分派子任务并行写不同章；**任务卡以 Issue 为准**，team_task 只是当次执行的切片。会话结束前把结果回写 Issue。
