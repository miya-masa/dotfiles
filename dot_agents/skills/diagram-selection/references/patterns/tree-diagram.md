# tree-diagram

## Suitable For
- 経営・業務報告: 組織（本部 - 部 - 課）や機能の分解を、親子の階層として見せる
- ソフトウェア・システム設計: 機能分解、画面の遷移の階層、ファイル・モジュールの構成を見せる
- 分類の網羅を示す節（どの分類にいくつ属するか）

## Unsuitable For
- 1 つの要素が複数の親を持つ関係（連携・兼務）: `concept-map` か `dependency-graph`
- 発想の途中の洗い出し: `mind-map`
- 問いを重複なく分解して調べる範囲を決める: `issue-tree`
- 親子に時間の順序や条件がある（条件を順に問う）: `decision-tree`

## Input Requirements
- 根が 1 つで、すべての要素の親が 1 つに決まっている
- 各階層の分け方の軸が 1 階層ごとに 1 つ（部署、機能、種別など）
- 階層は 3〜4 段まで、全体で 12 要素まで。超えたら一部を別の図に分ける
- 欠けたら描かない: 親が決まらない要素がある時は、その要素を本文に書く

## Selection Criteria
- 「何が何に含まれるか」が主張の中心で、読み手が上から下へ辿って全体の構成を掴む
- 強調したいのは 1 つの要素（欠員・未着手・変更対象など）だけ

## Alternatives
- 紛らわしい組: selection-guide の「ツリー図 / マインドマップ / イシューツリー / コンセプトマップ」
- 組の外: `architecture-overview` — 親子ではなく、境界と接続（何がどこにつながるか）を見せる時

## Examples

### 経営・業務報告: 営業本部の組織のうち、新設の課だけ人員が足りない
- 元の情報: 営業本部の下に 3 部（国内営業・海外営業・営業企画）、その下に 6 課。国内営業部の「法人 2 課」は今期の新設で、定員に対して欠員 3
- 主張（見出し）: 営業本部は 3 部 6 課で、新設の法人 2 課だけ人員が足りない

```mermaid
---
title: 営業本部は 3 部 6 課で、新設の法人 2 課だけ人員が足りない
---
flowchart TD
    H["営業本部"] --> D1["国内営業部"]
    H --> D2["海外営業部"]
    H --> D3["営業企画部"]
    D1 --> S1["法人 1 課"]
    D1 --> S2["法人 2 課（新設・欠員 3）"]
    D2 --> S3["北米課"]
    D2 --> S4["アジア課"]
    D3 --> S5["企画課"]
    D3 --> S6["営業支援課"]
    classDef plain fill:#f2f2f2,stroke:#9e9e9e,color:#333
    classDef focus fill:#ffe0b2,stroke:#e65100,color:#333,stroke-width:2px
    class H,D1,D2,D3,S1,S3,S4,S5,S6 plain
    class S2 focus
```

### ソフトウェア・システム設計: 問い合わせ管理の機能の分解
- 元の情報: 問い合わせ管理の機能は「受付（メール・フォーム・チャット連携）」「対応（担当割り当て・回答テンプレート）」「分析（件数・対応時間の集計）」の 3 領域。チャット連携だけ未着手
- 主張（見出し）: 問い合わせ管理は 3 領域に分かれ、チャット連携だけが未着手

```dot
digraph G {
  label="問い合わせ管理は 3 領域に分かれ、チャット連携だけが未着手"; labelloc=t; fontsize=18; fontname="Noto Sans CJK JP";
  rankdir=LR; node [shape=box, style="rounded,filled", fillcolor="#f2f2f2", color="#9e9e9e", fontname="Noto Sans CJK JP"];
  edge [color="#9e9e9e", arrowhead=none];
  root [label="問い合わせ管理"];
  a [label="受付"]; b [label="対応"]; c [label="分析"];
  a1 [label="メール受信"]; a2 [label="フォーム受信"]; a3 [label="チャット連携\n（未着手）", fillcolor="#ffe0b2", color="#e65100", penwidth=2];
  b1 [label="担当割り当て"]; b2 [label="回答テンプレート"];
  c1 [label="件数の集計"]; c2 [label="対応時間の集計"];
  root -> a; root -> b; root -> c;
  a -> a1; a -> a2; a -> a3; b -> b1; b -> b2; c -> c1; c -> c2;
}
```

## Rendering
fig 木（sebas の問いのみ） → mmd flowchart（組織は `TD`、深い階層は `LR`） → dot（`rankdir=LR`） → テキストの木（ファイル構成のように短い名前だけの時）

## Common Mistakes
- 1 つの要素に 2 本の矢印を引く（親が 2 つ）。親が 2 つになるなら、ツリーではなくコンセプトマップか依存グラフ
- 兄弟の分け方が混ざる（「国内 / 海外 / 営業企画」と「新規 / 既存」を同じ階層に置く）。各階層の軸を 1 つに揃える
- 階層が 5 段以上、または 1 図 13 要素以上になる。抽象度を上げるか、枝ごとに図を分ける
- 全要素に色を付ける。強調は 1 要素だけで、ほかは灰色にする
- 横幅が足りず小さい文字になる。親が多い階層は `LR` にして縦に並べる

## 根拠
- Tree structure（親は 1 つで経路が唯一）: https://en.wikipedia.org/wiki/Tree_structure
- Microsoft SmartArt（階層の図の位置づけ）: https://support.microsoft.com/en-us/office/choose-a-smartart-graphic-e9a7a134-f8a5-4251-aba2-93f96b88644d
