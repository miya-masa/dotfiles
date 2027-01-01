# concept-map

## Suitable For
- ソフトウェア・システム設計: 運用・設計の考え方で、要因・方針・結果が互いにどうつながるかを文として読ませる
- 企画・提案・意思決定: 提案の前提になる概念（顧客・価値・施策）どうしの関係を、読み手と合わせる
- 枝どうしをつなぐ関係（クロスリンク）がある説明

## Unsuitable For
- 親が 1 つの分類・分解: `tree-diagram`
- 発想の洗い出し: `mind-map`
- 因果が循環して強め合う・打ち消し合う: `causal-loop`
- データの項目と多重度: `er-diagram`

## Input Requirements
- 焦点の問い 1 つ（「なぜ〜か」「〜はどう決まるか」）。範囲の判断に使う
- 概念（名詞）の一覧（6〜12 個）
- 概念と概念をつなぐ動詞を含むリンク語。すべての線にリンク語がある
- 欠けたら描かない: リンク語が決められない線は、関係が確かでないので載せない

## Selection Criteria
- 「A は B を〜する」という命題の連なりとして読ませたい
- 1 つの概念から複数の線が出入りし、木にならない

## Alternatives
- 紛らわしい組: selection-guide の「ツリー図 / マインドマップ / イシューツリー / コンセプトマップ」
- 組の外: `er-diagram` — 概念ではなくデータの項目と関係の多重度を設計する時

## Examples

### ソフトウェア・システム設計: 通知を絞ると見逃しが減る理由
- 元の情報: 通知の絞り込みは通知の件数と誤報を減らす。件数は担当者を疲れさせ、誤報は慣れさせる。担当者は重大な通知を見逃す。絞り込みは重大な通知を残す。焦点の問いは「通知を絞ると、なぜ障害の見逃しが減るのか」
- 主張（見出し）: 通知を絞ると、担当者の疲れと慣れが減り、重大な通知を見逃さなくなる

```dot
// 焦点の問い: 通知を絞ると、なぜ障害の見逃しが減るのか
digraph G {
  label="通知を絞ると、担当者の疲れと慣れが減り、重大な通知を見逃さなくなる\n（焦点の問い: 通知を絞ると、なぜ障害の見逃しが減るのか）"; labelloc=t; fontsize=16; fontname="Noto Sans CJK JP";
  rankdir=LR; node [shape=box, style="rounded,filled", fillcolor="#f2f2f2", color="#9e9e9e", fontname="Noto Sans CJK JP"];
  edge [color="#616161", fontname="Noto Sans CJK JP", fontsize=12];
  rule [label="通知の絞り込み"]; cnt [label="通知の件数"]; fal [label="誤報"]; man [label="担当者"]; imp [label="重大な通知", fillcolor="#ffe0b2", color="#e65100", penwidth=2];
  rule -> cnt [label="減らす"]; rule -> fal [label="減らす"];
  cnt -> man [label="疲れさせる"]; fal -> man [label="慣れさせる"];
  man -> imp [label="見逃す"];
  rule -> imp [label="残す", style=dashed, constraint=false];
}
```

## Rendering
dot（`rankdir=LR`。リンク語は辺のラベル。焦点の問いは図のタイトルに書く） → drawio（配置を手で整えたい時）

## Common Mistakes
- 線にリンク語を付けない（付けないと、ただのマインドマップ）。「関連」のような中身の無い語も避け、動詞で書く
- 概念を文（長い句）にする。概念は名詞か短い名詞句にし、動作はリンク語に置く
- 焦点の問いを決めずに、思いつく概念を足し続ける。問いに答えない概念は外す
- クロスリンク（別の枝をつなぐ線）を全部の組み合わせに引く。意味のある 1〜2 本だけにする
- 読んだ時の命題が元の情報と食い違う（向きが逆で「慣れさせる」が「慣れる」になる等）。線ごとに 1 文で読み上げて確かめる

## 根拠
- Novak & Cañas, The Theory Underlying Concept Maps（命題・リンク語・焦点質問・クロスリンク）: https://cmap.ihmc.us/docs/theory-of-concept-maps
- IHMC Concept Maps（構成要素）: https://cmap.ihmc.us/docs/conceptmap.php
- Concept map（マインドマップとの違い）: https://en.wikipedia.org/wiki/Concept_map
