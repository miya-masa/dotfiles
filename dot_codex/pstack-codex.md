# pstack を Codex で動かす

pstack の skill は Cursor の名前で書かれている。Codex で `$poteto-mode` を使う時は、会話ごとに 1 回この文書を読み、skill に出てくる Cursor・Claude Code の名前を下の表で読み替える。poteto-mode が読めと言う `docs/harness/claude-code.md` の代わりがこの文書になる。表に無い項目は渡さず、渡さなかったことを 1 行書く。

pstack は普段の Claude Code（`~/.claude`）に入れた plugin を使う。chezmoi の script（`run_onchange_after_37-link-codex-pstack-skills.sh`）が、その最新版を次のように張る。

```text
~/.codex/pstack           -> ~/.claude/plugins/cache/cursor-plugins/pstack/<最新版>
~/.codex/skills/<name>    -> ~/.claude/plugins/cache/cursor-plugins/pstack/<最新版>/skills/<name>
```

`<pstack>` は `~/.codex/pstack` のこと。skill の中の `../<name>/SKILL.md` は `~/.codex/skills/<name>/SKILL.md`、poteto-mode の folder は `~/.codex/skills/poteto-mode`（`worker.md` と `playbooks/` がある）。

## 道具

| Cursor・Claude Code | Codex |
| --- | --- |
| `Task`・`Agent` | `spawn_agent`。下の「subagent の項目」に従う。結果は `wait_agent` で受け取る |
| `AskQuestion`・`AskUserQuestion` | sebas から起動されたメイン（agent 名 `main-<slug>`）は、起動時の指示にある ask-sebas の手順で `sebas ask send` を使う。それ以外は pane に文で聞く |
| todolist の道具、TodoWrite | 会話に `update_plan` があれば使う。無ければ返答の中に一覧を持ち、段ごとに直す |
| 別の pstack skill（`/name`、「**name** skill」） | `~/.codex/skills/<name>/SKILL.md` を読んで従う。ユーザーに打ってもらう時は `$<name>` と書く |
| `Grep`・`Glob` | shell の `rg` |

## subagent の項目

`fork_turns`・`agent_type`・`model`・`reasoning_effort` を毎回渡す。model と effort の値は下の「モデル」の表から決める（review-policy.md の値は使わない）。例（message は実際の kickoff に置き換える）:

```json
{"task_name":"review","agent_type":"reviewer","model":"gpt-6.3-astra","reasoning_effort":"high","fork_turns":"none","message":"対象・依頼の原文・差分を持つ自己完結した kickoff。日本語で返す。"}
```

role の toml（`~/.codex/agents/*.toml`）は model を持たないので、渡さないと既定の `gpt-6.2-sol` / `medium` で動く。

| Cursor・Claude Code | Codex |
| --- | --- |
| 新しい subagent（fresh） | `fork_turns: "none"`。親の会話を継がせない |
| `pstack:poteto-agent`、`generalPurpose`・`general-purpose` | `agent_type: "worker"`。kickoff の 1 行目は `Read ~/.codex/skills/poteto-mode/worker.md before anything else.`、続けて `~/.codex/skills/poteto-mode/SKILL.md` を読ませ、その path を書く |
| `pstack:comment-sicko` | `agent_type: "reviewer"`。kickoff で `~/.codex/pstack/agents/comment-sicko.md` を読ませる |
| `readonly: true`、`Explore` | `agent_type: "explorer"`（読み取り専用） |
| `run_in_background: true` | 渡さない。`spawn_agent` は待たずに返る |
| `resume` | 新しく起動し、前の結果を kickoff に貼る |
| `environment: "cloud"`、`isolation: "worktree"` | 起動する前に自分で worktree を作り、その path を kickoff に書く |
| `environment: "local"`、`cloud_base_branch` | 渡さない。base は kickoff に書く |
| `file_attachments` | path を kickoff に並べる |

`worker` は commit・push・外への書き込みと subagent の起動をしない（`~/.codex/agents/worker.toml`）。pstack が subagent に commit・PR を頼む手順は、受け取った差分を確かめてからメインが行う。

## モデル

役ごとの行は `~/.claude/rules/pstack-models.md`、仕事ごとの表は `~/.claude/rules/pstack.md` の「サブエージェントのモデル」にある。Codex はどちらも自動では読まないので、subagent を起動する前に読み、値を次の表で Codex のモデルに置き換える。Claude と同じ役に同じ格のモデルを当てる。

| Claude の値 | Codex の `model` / `reasoning_effort` | 主な役 |
| --- | --- | --- |
| `opus high` | `gpt-6.3-astra` / `high` | feature・refactoring・bug-fix・perf-issue・hillclimb・judgment and prose、独立レビュー |
| `sonnet high` | `gpt-6.2-sol` / `high` | 渡した材料からの下書き、範囲の決まった小さな実装 |
| `sonnet medium` | `gpt-6.2-sol` / `medium` | swarm workers、事実集め・棚卸し、手順の決まった確認 |
| `haiku medium`（`Explore`） | `gpt-6.1-terra` / `medium` | コードの場所・呼び出しを探す |
| `fable`（effort を問わない） | `gpt-6.3-astra` / `xhigh` | arena・interrogate の席 |
| `inherit-parent`・`auto`、`gemini-*` | `model` と `reasoning_effort` を渡さず、メインと同じモデルで動かす（そう書く） | panel の席 |

- Cursor の slug（`claude-opus-<version>-xhigh-fast` など）は family を上の表で置き換え、effort はそのまま使う。`-fast` は捨てる（Codex は `service_tier="default"`）。
- poteto-mode の「同じ family のまま effort だけ動かす」より、上の表と `pstack.md` の表を優先する。どれにも当たらない仕事は役の行に従う。
- panel は Codex だと別の vendor の席を作れない。席の数は保ち、そう書く。

## 規則と承認

`~/.claude/rules/pstack.md` を読んで従う（承認、外部 I/F の判断点、独立レビューと重点、決めた前提の見せ方）。その文書の「Claude Code の権限プロンプト」は Codex の承認の画面に、`/pstack:poteto-mode` は `$poteto-mode` に読み替える。`~/.codex/AGENTS.md` の規則は、その文書と食い違わない範囲でそのまま効く。

## setup-pstack

Codex では流さない。モデルの行は chezmoi の `dot_claude/rules/pstack-models.md` で直し、Codex の値は上の表で決まる。

## 道と記録

| Cursor・Claude Code | Codex |
| --- | --- |
| `.cursor/rules/*.mdc`、`CLAUDE.md` | `AGENTS.md` |
| `~/.cursor/plugins/`、`~/.claude/plugins/` | `~/.codex/pstack` |
| `https://github.com/cursor/plugins/blob/main/pstack/<path>` | `~/.codex/pstack/<path>` があればそれを読み、取りに行かない |
| 会話記録（`~/.cursor/projects/…`、`~/.claude/projects/…`） | `~/.codex/sessions/<年>/<月>/<日>/rollout-*.jsonl`。今の会話は最も新しいもの |

## Codex に無いもの

Cursor Automations、Bugbot の起動・待ち、Cursor の cloud agent、`cursor-team-kit` の skill（`/deslop`・`control-ui`・`control-cli`）、Claude Code の hook・plugin・mod は Codex に無い。その手順に来たら `Codex では省く: <手順>。<理由>。` と 1 行書いて次へ進む。止まらず、聞かず、やり直さない。後の手順が省いた手順の成果（URL や鍵）を要る時は、仮の値を置いてその行に名前を書く。PR・MR を出す手順は、手順に書かれた `gh`・`glab` のコマンドで行う（省くのではないので行は書かない）。
