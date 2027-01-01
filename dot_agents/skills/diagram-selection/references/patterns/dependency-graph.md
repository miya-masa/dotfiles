# dependency-graph

## Suitable For
- ソフトウェア・システム設計: 移行・リリース・ビルドの手順を、依存から決まる実行順で見せる
- ソフトウェア・システム設計: モジュール・サービス間の循環した依存を見つけて示す
- 企画・提案・意思決定: 導入の前提条件（承認・契約・環境）のどれが先に要るかを見せる

## Unsuitable For
- 日付・期間つきの作業の予定（期限と重なりが論点）: `gantt`
- ある変更がどこに効くか（変更点から広がる向き）: `impact-map`
- 何でできているか、境界と接続: `architecture-overview` か C4 の図
- 一直線の段階: `process-steps`（分岐も依存も無い）

## Input Requirements
- 要素（作業・モジュール）と、要素どうしの依存の組（どれが先に要るか）
- 矢印の向きの約束を 1 行（「A → B は A が済んでから B を始める」か「A は B を呼ぶ」のどちらか 1 つ）
- 要素は 12 個まで。超えたら層やまとまりごとに図を分ける
- 欠けたら描かない: 依存が推測のものは、図に載せず本文で「未確認」と書く

## Selection Criteria
- 論点が「何が先に要るか」「循環していないか」「どれを並行できるか」
- 向きの約束を図に書いても読み手が迷わない数の要素に収まる

## Alternatives
- 紛らわしい組: selection-guide の「依存グラフ / 影響範囲図 / 構成図」
- 組の外: `gantt` — 依存に加えて期間・期限を読ませたい時

## Examples

### ソフトウェア・システム設計: 認証基盤の移行の実行順
- 元の情報: 移行の作業は 5 つ。利用者テーブルの移行 → 認証 API の切り替え → モバイルアプリと管理画面の更新（並行できる）→ 旧認証基盤の停止。向きは「A が済んでから B を始める」
- 主張（見出し）: 認証基盤の移行は、利用者テーブルの移行が済まないと何も始められない

```dot
// 約束: 矢印は「A -> B」で「A が済んでから B を始める」
digraph G {
  label="認証基盤の移行は、利用者テーブルの移行が済まないと何も始められない"; labelloc=t; fontsize=18; fontname="Noto Sans CJK JP";
  rankdir=LR; node [shape=box, style="rounded,filled", fillcolor="#f2f2f2", color="#9e9e9e", fontname="Noto Sans CJK JP"];
  edge [color="#616161"];
  db [label="利用者テーブルの移行", fillcolor="#ffe0b2", color="#e65100", penwidth=2];
  api [label="認証 API の切り替え"];
  app [label="モバイルアプリの更新"];
  web [label="管理画面の更新"];
  off [label="旧認証基盤の停止"];
  db -> api; api -> app; api -> web; app -> off; web -> off;
}
```

### ソフトウェア・システム設計: モジュールの循環した依存
- 元の情報: 注文は在庫を、在庫は請求を、請求は注文を呼ぶ。注文と請求は顧客も呼ぶ。向きは「A は B を呼ぶ（B が先に要る）」
- 主張（見出し）: 注文・在庫・請求が循環して呼び合っており、このままでは別々にリリースできない

```dot
// 約束: 矢印は「A -> B」で「A は B を呼ぶ（B が先に要る）」
digraph G {
  label="注文・在庫・請求が循環して呼び合っており、このままでは別々にリリースできない\n（赤い矢印が循環している呼び出し）"; labelloc=t; fontsize=18; fontname="Noto Sans CJK JP";
  rankdir=LR; node [shape=box, style="rounded,filled", fillcolor="#f2f2f2", color="#9e9e9e", fontname="Noto Sans CJK JP"];
  edge [color="#9e9e9e"];
  order [label="注文"]; stock [label="在庫"]; bill [label="請求"]; cust [label="顧客"];
  order -> stock [color="#c62828", penwidth=2.5];
  stock -> bill [color="#c62828", penwidth=2.5];
  bill -> order [color="#c62828", penwidth=2.5];
  order -> cust; bill -> cust;
}
```

## Rendering
fig 依存（sebas の問いのみ） → dot（`rankdir=LR`。循環があっても描ける） → mmd flowchart（循環の矢印を `linkStyle` で色分けする時は線の交差を確認する）

## Common Mistakes
- 矢印の向きの約束を書かない。同じ図でも「先に要る」と「呼ぶ」では矢印が逆になる
- 実行順の図に循環を残す。循環は問題として色を付けて見せ、実行順は出せないと書く
- 推移的な依存（A → B → C があるのに A → C）を全部引く。線が増えて読めなくなるので、直接の依存だけにする
- 依存の無い要素を、図の体裁のために線でつなぐ
- 12 個を超える要素を 1 図に詰める。層やサービスのまとまりで図を分ける

## 根拠
- Dependency graph（有向グラフ、循環が無ければ実行順が出る）: https://en.wikipedia.org/wiki/Dependency_graph
- Graphviz のレイアウトエンジン（dot は階層向き）: https://graphviz.org/docs/layouts/
