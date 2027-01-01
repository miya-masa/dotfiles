# impact-map

## Suitable For
- ソフトウェア・システム設計: 型・API・設定の変更が、どの呼び出し元・処理に効くかを見せる
- 経営・業務報告: 名称・料金・規程の変更が、帳票・画面・連携のどこに効くかを見せる
- 変更のレビューで「効かない先」も示して、確認の範囲を絞る

## Unsuitable For
- 何が先に要るか・実行の順: `dependency-graph`
- 影響の大きさを等級で並べて優先順位を付ける: `risk-matrix`
- 変更の前後の構造の差: `before-after`

## Input Requirements
- 変更点が 1 つ（複数あれば図を分ける）
- 効く先の一覧と、先ごとの効き方（修正が必要 / 確認のみ / 影響なし）と、そう判断した理由
- 影響なしの先は、確認した根拠がある時だけ載せる（確認していない先は載せず、未確認と書く）
- 先は 12 個まで

## Selection Criteria
- 論点が「この変更でどこを直し、どこは直さなくてよいか」で、変更点から先へ向かう 1 方向の話
- 効き方の大小を線の太さと種類で見せる価値がある

## Alternatives
- 紛らわしい組: selection-guide の「依存グラフ / 影響範囲図 / 構成図」
- 組の外: `risk-matrix` — 変更ではなく、複数のリスクの重さを比べる時

## Examples

### 経営・業務報告: 料金プランの名称変更の影響
- 元の情報: 「標準」を「スタンダード」に改名する。請求書 PDF と顧客向け管理画面は名称を表示しているので修正が必要。問い合わせ対応の案内文は担当者が確認する。会計システムへの連携（プランは ID で受け渡し）と利用状況の集計は名称を使わないので影響なし
- 主張（見出し）: 料金プランの名称を変えると、請求書と顧客画面を直す必要があり、会計連携は直さなくてよい

```mermaid
---
title: 料金プランの名称を変えると、請求書と顧客画面を直す必要があり、会計連携は直さなくてよい
---
flowchart LR
    C["変更: プランの名称<br/>標準 → スタンダード"]
    A["請求書 PDF の表記"]
    B["顧客向け管理画面"]
    D["問い合わせ対応の案内文"]
    E["会計システムへの連携<br/>（プランは ID で受け渡し）"]
    F["利用状況の集計"]
    C ==>|修正が必要| A
    C ==>|修正が必要| B
    C -->|確認のみ| D
    C -.->|影響なし| E
    C -.->|影響なし| F
    classDef plain fill:#f2f2f2,stroke:#9e9e9e,color:#333
    classDef focus fill:#ffe0b2,stroke:#e65100,color:#333,stroke-width:2px
    classDef none fill:#fff,stroke:#bdbdbd,color:#9e9e9e,stroke-dasharray:4 3
    class C focus
    class A,B,D plain
    class E,F none
    linkStyle 0,1 stroke:#e65100,stroke-width:3px
    linkStyle 3,4 stroke:#bdbdbd
```

### ソフトウェア・システム設計: ユーザー ID の型変更の影響
- 元の情報: ユーザー ID を数値から文字列に変える。注文・決済・通知の API は ID を数値として比較しているので修正が必要。夜間バッチは文字列として読むだけなので確認のみ。監査ログは ID を保存しないので影響なし
- 主張（見出し）: ユーザー ID を数値から文字列に変えると、3 つの API が壊れ、バッチは確認だけで済む

```dot
digraph G {
  label="ユーザー ID を数値から文字列に変えると、3 つの API が壊れ、バッチは確認だけで済む"; labelloc=t; fontsize=18; fontname="Noto Sans CJK JP";
  rankdir=LR; nodesep=0.45; node [shape=box, style="rounded,filled", fillcolor="#f2f2f2", color="#9e9e9e", fontname="Noto Sans CJK JP"]; edge [fontname="Noto Sans CJK JP", fontsize=11];
  chg [label="変更: ユーザー ID の型\n（数値 → 文字列）", fillcolor="#ffe0b2", color="#e65100", penwidth=2];
  a [label="注文 API"]; b [label="決済 API"]; c [label="通知 API"]; d [label="夜間バッチ"]; e [label="監査ログ", fillcolor="white", color="#bdbdbd", fontcolor="#9e9e9e", style="rounded,dashed"];
  chg -> a [penwidth=3, color="#e65100", label="修正が必要"];
  chg -> b [penwidth=3, color="#e65100", label="修正が必要"];
  chg -> c [penwidth=3, color="#e65100", label="修正が必要"];
  chg -> d [color="#616161", label="確認のみ"];
  chg -> e [style=dashed, color="#bdbdbd", fontcolor="#9e9e9e", label="影響なし", arrowhead=none];
}
```

## Rendering
fig 影響（sebas の問いのみ） → mmd flowchart（効き方は `linkStyle` の太さと破線で分ける） → dot（`rankdir=LR`、`penwidth` で太さを分ける） → drawio

## Common Mistakes
- 影響なしを確認していないのに破線で載せる。確認した根拠（ID で受け渡し、など）を先のラベルに書く
- 効き方の違いを色だけで表す。太さと線種も変え、辺のラベルに「修正が必要 / 確認のみ / 影響なし」と書く
- 変更点から出る矢印と、依存の向きの矢印を混ぜる（向きは常に変更点から先）
- 先を網羅しようとして 13 個以上にする。影響する先を優先し、影響なしは代表的な 1〜2 個にとどめる
- 強調を全部の先に付ける。変更点の 1 か所だけに色を付け、修正が必要な線は橙で太くする

## 根拠
- Dependency graph（影響範囲の見方）: https://en.wikipedia.org/wiki/Dependency_graph
- Graphviz のレイアウトエンジン: https://graphviz.org/docs/layouts/
