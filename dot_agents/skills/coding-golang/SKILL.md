---
name: coding-golang
description: Go のコード（.go）を書く・直す前に読む。構造体リテラルなどの規約と、build tag・modernize・生成物の確認を持つ。読むだけの調査では不要。テストは testing-golang も読む。
invocation: auto
ecc-imports:
  - upstream-commit: 4e66b2882da9afb9747468b08a253ca2f09c85f3
    upstream-path: skills/golang-patterns/SKILL.md
    sections-merged: []
    conflicts:
      - "When to Activate"
      - "Core Principles"
      - "Error Handling Patterns"
      - "Concurrency Patterns"
      - "Interface Design"
      - "Package Organization"
      - "Struct Design"
      - "Memory and Performance"
      - "Go Tooling Integration"
      - "Quick Reference: Go Idioms"
      - "Anti-Patterns to Avoid"
    imported-at: 2026-04-27T00:00:00+09:00
---

# Go Coder (coding-golang)

## 概要

汎用的なGo言語のコード作成を支援するスキル。対象リポジトリの Go version、既存アーキテクチャ、ライブラリ、生成方法を確認し、その規約を優先する。

## コード品質チェックリスト

コード作成時に以下を確認すること：

### 必須項目

- [ ] プロジェクトの既存規約に従っている
- [ ] コンテキストを伝播させている
- [ ] エクスポートされる要素にコメントを記述している
- [ ] 原子性が必要な複数の永続化操作が、対象データストアのトランザクション境界で保護されている

### 設計品質

- [ ] 処理条件を匿名 struct と文字列 SQL の組で汎用化していない（短い個別処理の方が読みやすければ個別に書く。テーブル駆動テストや局所 DTO の匿名 struct は対象外）
- [ ] 構造体リテラルは 1 属性 1 行で書いている（`T{A: 1, B: 2}` ではなく、各フィールドを改行して最後にもカンマを付ける。テストも対象。要素 1 つの literal と slice・map の literal は対象外。触っていない既存の行は直さない）





Go のシンボルの定義・参照は、`grep -n` で位置を掴んで必要な行範囲だけを読む。呼び出し元を漏れなく挙げる時（公開シンボルの改名・削除など）は `gopls references <file>:<行>:<列>` を module の中で使う（build tag 付きのファイルも見る時は `GOFLAGS=-tags=<tag>` を付ける）。ファイル全体を `cat` して探さない。

テスト作成時は testing-golang、レビュー時は reviewing-golang を発動すること。

## 入力の検査（go-playground/validator）

repo が validator（v10）を使う時、または入力の検査を足す・直す時は、次の境界で分ける。

タグで書く（独自タグを含む）: 項目 1 つの値だけで決まる規則。
- 必須（構造体に decode した後でも「無い」と分かるもの）、文字列の長さ、数値の範囲、値の候補（`oneof`）
- 形（正規表現・URL・メールアドレス）。決まった形は `RegisterValidation` の独自タグにする
- 配列の件数（`min`・`max`）と、要素ごとに同じ規則（`dive`）
- 候補や上限が既存の定数・変数にある時は、タグ文字列を定数から組み立てて `Var` で検査する（構造体タグに同じ語を手で書き写さない）

コードで書く:
- ほかの項目の値で変わる規則。`required_if` などの条件のタグは使わない
- 要素をまたぐ規則（重複、前後の大小）
- 外の状態に照らす規則（DB、定義、PATCH の前の値）。独自タグの中から外の状態を読まない
- JSON の読み取りの段の区別（項目が無い・`null`・値あり、未知の項目、型の違い）

組み合わせ方:
- 1 つの規則は、タグかコードのどちらか一方にだけ置く
- タグは公開の型・domain の型ではなく、検査用の型か `Var` に付ける
- validator の誤りは、1 か所の変換の層で API の誤りの形（キー・位置・文）にそろえる。タグと誤りのキーの対応表はその層の 1 か所に置く
- 誤りの文・キー・返す順が公開済みの応答に出ている時は、移した後も変えない。変えずに移せない規則はコードのまま残す

## Go ビルド検証

### ビルドタグ付きファイルの検証

変更ファイルに build constraint がある場合、実際の tag、対象 package、リポジトリの正規検証入口を確認する。その入口が tag を含まない場合は、実際の tag を渡して該当 package がコンパイルされる検証を追加する。

### 標準機能での簡潔化（modernize）

`maps.Copy` / `min` / `slices.Contains` 等で同じ意味を簡潔に書ける箇所は標準機能を使う。リポジトリの lint 設定に golangci-lint の `modernize` があればその入口を使い、無ければ Go 1.26 以降の `go fix -diff <変更package>` で診断する（go.mod の go version に合わない提案は出ない）。build tag 付きファイルは実際の tag を `-tags` で渡して対象に含める。変更範囲外の既存診断は一括修正しない。

### コード生成後の差分確認

対象リポジトリの生成入口を実行した後は `git status` で全出力先を確認し、必要な生成物の漏れや依頼外差分がないことを確かめる。
