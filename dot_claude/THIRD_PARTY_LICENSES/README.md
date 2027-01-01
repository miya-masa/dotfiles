# Third-Party Licenses

このディレクトリには、本リポジトリに含まれるサードパーティ由来コードのライセンス情報を格納する。

## ECC (everything-claude-code)

`dot_claude/` 配下の以下のファイル群は ECC（everything-claude-code, MIT License）から部分取り込みしたもの。

- 個別ファイルの出自は frontmatter の `ecc-source:` または `ecc-imports:` キーで識別可能
- 取り込み base commit: `4e66b2882da9afb9747468b08a253ca2f09c85f3`
- LICENSE 全文: `everything-claude-code-LICENSE.md`

ECC のライセンスは MIT 前提で運用する。

## yomiyasu

`dot_agents/skills/proofreading-ja/yomiyasu/` は yomiyasu（https://github.com/nanaism/yomiyasu）の `skills/yomiyasu/` を改変せずに写したもの。

- 取り込み commit: `db78b9b`（3.1.0）
- LICENSE 全文: `dot_agents/skills/proofreading-ja/yomiyasu/LICENSE`（MIT）と `UNICODE-LICENSE.txt`（UNICODE LICENSE V3）
- 版を上げる手順: `dot_agents/skills/proofreading-ja/SKILL.md` の 4 節

## Impeccable

`dot_claude/skills/impeccable/` と `dot_claude/agents/impeccable-*.md` は Impeccable（https://github.com/pbakaus/impeccable、Apache License 2.0）から取り込んだもの。

- LICENSE 全文: `dot_claude/skills/impeccable/LICENSE`
- 元の配布物が含む第三者由来の部分: `dot_claude/skills/impeccable/NOTICE.md`

## agent-browser

`dot_agents/skills/agent-browser/` は agent-browser（https://github.com/vercel-labs/agent-browser、Apache License 2.0）の skill から取り込み、手を加えたもの。LICENSE 全文は `Apache-2.0.txt`。

## herdr

`dot_agents/skills/herdr/` は herdr（https://github.com/herdrdev/herdr、Apache License 2.0）の skill から取り込んだもの。LICENSE 全文は `Apache-2.0.txt`。

## 1password

`dot_agents/skills/1password/` は openclaw（https://github.com/openclaw/openclaw、MIT License）の skill をもとに書き直したもの。取り込み commit は `SKILL.md` の frontmatter にある。LICENSE 全文は `openclaw-LICENSE.txt`。

## LazyVim starter

`dot_config/nvim/init.lua` と `dot_config/nvim/lua/config/lazy.lua` は LazyVim starter（https://github.com/LazyVim/starter、Apache License 2.0）の雛形から始め、`lazy.lua` に手を加えたもの。LICENSE 全文は `Apache-2.0.txt`。


