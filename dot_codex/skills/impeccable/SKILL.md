---
name: impeccable
description: "既存のプロダクト UI を設計、監査、改善する。レイアウト、階層、アクセシビリティ、実装の見た目を扱う。"
---

# impeccable

手順と資料の正本は `~/.claude/skills/impeccable/SKILL.md`。関連するテンプレート、参照、スクリプトは `~/.claude/skills/impeccable/` を基点に開く。正本の作業手順を使い、実行方法は以下の Codex 用の手順に従う。

- 正本の `CLAUDE_SKILL_DIR` は `~/.claude/skills/impeccable` を指定する。対象 repo を cwd として launcher の `context` を実行する。利用できなければ、既存の PRODUCT.md と DESIGN.md を直接読む。
- 意図と対象に合う正本の command を選び、正本の `reference` と検証用スクリプトは実際に指定されたものだけを読む。プロジェクトのデザイントークン、既存コンポーネント、テキストと状態の規則を先に調べる。
- 観察、変更、プレビューは Codex の workspace と、利用可能なブラウザ・画像ツールで進める。対話に必要な情報はセッションの通常の質問経路で得る。外部サービスへの公開はユーザーの認可範囲に従う。
- ユーザーの意図に合う結果をプレビューで確認する。対象の command に前提となる依存や機能が欠ける場合は、実行できた部分と残った検証を報告する。
