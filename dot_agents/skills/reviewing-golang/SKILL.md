---
name: reviewing-golang
description: Goコードレビューや修正後検証で使用。並行処理、goroutineリーク、エラー処理、リソース管理を確認する。
invocation: auto
ecc-imports:
  - upstream-commit: 4e66b2882da9afb9747468b08a253ca2f09c85f3
    upstream-path: agents/go-reviewer.md
    sections-merged: []
    conflicts:
      - "Review Priorities"
      - "Diagnostic Commands"
      - "Approval Criteria"
    imported-at: 2026-04-27T00:00:00+09:00
---

# Go Code Reviewer (reviewing-golang)

## Overview

Go特有の観点でコードレビューを行うスキル。プロダクトコード・テストコード両方に対応し、coding-golangとtesting-golangスキルの規約に準拠しているかも確認する。

## 関連スキルへの参照

| スキル             | 確認内容                                                     |
| ------------------ | ------------------------------------------------------------ |
| **coding-golang**  | プロダクトコードの規約（コンテキスト伝播、トランザクション境界、modernize 等） |
| **testing-golang** | テストコードの規約（アサーション、モック、テーブル駆動テスト等） |

レビュー対象がプロダクトコードなら coding-golang、テストコードなら testing-golang の規約に準拠しているかも確認する。

変更したシンボルの呼び出し元・実装・参照は `gopls references` / `gopls implementation`（`<file>:<行>:<列>`）で引き、影響範囲を grep の文字列一致で推測しない。

## レビュー観点

### 1. Go特有の問題（最重要）

| カテゴリ               | 確認項目                                       |
| ---------------------- | ---------------------------------------------- |
| **ゴルーチン安全性**   | リーク、無制限生成、競合状態                   |
| **チャネル**           | デッドロック、クローズ忘れ、nil送受信          |
| **リソース管理**       | Close()呼び出し、defer使用、コネクションプール |
| **エラーハンドリング** | 無視されたエラー、rows.Err()、ラッピング       |
| **コンテキスト**       | 伝播、キャンセル対応、タイムアウト             |
| **同期**               | Mutex unlock漏れ、WaitGroup誤用、sync.Once     |

### 2. テストコード（該当する場合）

- 複数ケースでのテーブル駆動テストの適否
- 対象リポジトリの assertion 方針との整合
- エッジケースのカバー
- モックの適切な使用

### 3. セキュリティ

- SQLインジェクション
- 入力バリデーション
- 機密情報の扱い
- 対象リポジトリの security tooling と CI に従う
- 外部呼び出しが caller の deadline / cancellation 方針に従い、無制限に待たないこと
- 必須設定が対象リポジトリの設定ロード規約に従って検証されること

## 必須チェックリスト

レビュー時に以下を確認する：

### Critical

- [ ] sql.Rows, sql.Conn, http.Response.Body などがClose()されているか
- [ ] ゴルーチンが適切に終了するか（リーク防止）
- [ ] Mutexのunlockがすべてのパスで保証されているか
- [ ] エラーが無視されていないか
- [ ] コンテキストが適切に伝播されているか
- [ ] 原子性が必要な複数の永続化操作が、対象データストアのトランザクション境界で保護されているか
- [ ] 競合を避ける必要がある読み取り→判断→書き込みが、適切な同期・トランザクション境界内にあるか

### Critical（並行ライフサイクル — 状態遷移・クリーンアップ・リソースライフサイクルを含む修正の場合）

修正が状態遷移、クリーンアップ処理、リソースのライフサイクル管理に関わる場合、並行して確立された新しい状態を古い cleanup が上書きしないこと、cleanup のべき等性、goroutine の終了を確認する。

### High（重要）

- [ ] チャネル操作でデッドロックの可能性がないか
- [ ] 並行処理でデータ競合がないか
- [ ] for loop内でのtime.After使用がないか（go.mod の go が 1.22 以前の場合。1.23 以降はリークしない）
- [ ] nilインターフェースのチェックが正しいか

### Medium

- [ ] HTTP Clientにタイムアウトが設定されているか
- [ ] deferの実行順序が意図通りか
- [ ] エラーに適切なコンテキストが付与されているか
- [ ] 追加・変更した構造体リテラルが 1 属性 1 行か（coding-golang の設計品質）

## 出力フォーマット

レビュー結果は以下の形式で整理すること：

```markdown
## レビュー結果

### Critical Issues

- [行番号] 問題の説明と修正案

### High Priority

- [行番号] 問題の説明と修正案

### Medium Priority

- [行番号] 問題の説明と修正案

### Suggestions

- 改善提案

### 確認事項

- coding-golang/testing-golang 規約への準拠: [OK/要修正]
- プロジェクト固有の規約: [OK/要修正/未確認]
```
