---
name: writing-report
description: "調査・検証の報告、意思決定記録、提案、Runbook や手順書を、読み手と判断に合わせて構成する。"
---

# writing-report

手順と資料の正本は `~/.claude/skills/writing-report/SKILL.md`。関連するテンプレート、参照、スクリプトは `~/.claude/skills/writing-report/` を基点に開く。正本の作業手順を使い、実行方法は以下の Codex 用の手順に従う。

- 正本の手順に沿って、読み手が判断することと、理解・実行に必要な証跡を定める。文書の種類に合う参照、対象が文書サービスのページなら配置の参照を読む。
- 図を足す場合は `diagram-selection` を使う。実際の結果を確認し、重要な本文を `proofreading-ja` で仕上げる。読みやすさレビューを委譲する場合は Codex の現行 review policy に従う。
- 文書サービスへ反映する場合、`~/.codex/AGENTS.md` の表に skill があればそれを、無ければ接続済みの連携を使い、認可された場所だけに反映する。
