# causal-loop

## Suitable For
- ソフトウェア・システム設計: 技術的負債・手戻り・運用負荷など、悪循環の構造を見せる
- 企画・提案・意思決定: 施策が遅れて効く・意図しない逆効果を、フィードバックと遅れで説明する
- 経営・業務報告: 残業・採用・品質のように、互いに影響し合う要因の循環を示す

## Unsuitable For
- 起点から結果への一本道: `causal-chain`
- 調べた原因の候補を分類して見せる: `fishbone`
- 実測値の推移を見せる: `line-trend`
- 循環が無い要因の一覧: 表か `issue-tree`

## Input Requirements
- 変数 3〜6 個。時間とともに増減する量を名詞で（「納期の圧力」「手戻りの作業量」）。動詞や状態語にしない
- 変数どうしの影響の向きと符号（同じ向きに動く = +、逆向きに動く = -）。根拠付き
- 閉じたループが 1〜2 本。ループの種類（強め合う R / 打ち消す B）は符号の数から決める
- 遅れがある影響は、その旨と目安の長さ。欠けたら描かない: 影響の向きや符号が推測の線は載せず、本文で述べる

## Selection Criteria
- 論点が「要因が循環して強め合う・打ち消し合う」こと、または「遅れがあるため効くのが遅い」こと
- 読み手に循環の構造を理解してもらい、どこで断つかを議論する

## Alternatives
- 紛らわしい組: selection-guide の「因果の連鎖 / 特性要因図 / イシューツリー / 因果ループ図」
- 組の外: `line-trend` — 循環の構造ではなく、結果の推移（実測）を見せる時

## Examples

### ソフトウェア・システム設計: 期限と手戻りの悪循環
- 元の情報: 納期の圧力が高いと確認作業を省く。確認を省くと欠陥が混入する。欠陥は数週間遅れて手戻りの作業量を増やす。手戻りが増えると納期の圧力が高まる。すべての影響は同じ向き（+）
- 主張（見出し）: 期限に追われて確認を省くと、手戻りが増えて、さらに期限に追われる悪循環になる

```dot
// 符号: + は同じ向きに動く、- は逆向きに動く。R は強め合うループ。遅れは「‖ 遅れ」を付けた矢印
// 実行: neato -Tpng -Gsplines=curved
digraph G {
  label="期限に追われて確認を省くと、手戻りが増えて、さらに期限に追われる悪循環になる"; labelloc=t; fontsize=18; fontname="Noto Sans CJK JP";
  node [shape=plaintext, fontname="Noto Sans CJK JP", fontsize=16]; edge [fontname="Noto Sans CJK JP", fontsize=14, color="#616161"];
  a [label="納期の圧力", pos="2.5,3.2!"]; b [label="確認作業の省略", pos="5,1.6!"]; c [label="欠陥の混入", pos="2.5,0!"]; d [label="手戻りの作業量", pos="0,1.6!"];
  a -> b [label="+ "]; b -> c [label="+ "]; c -> d [label="+\n‖ 遅れ\n（数週間）"]; d -> a [label="+ "];
  r [label="R\n悪循環", shape=circle, color="#c62828", fontcolor="#c62828", style=bold, fontsize=14, width=0.8, pos="2.5,1.6!"];
}
```

### 企画・提案・意思決定: 要員の追加と進捗の遅れ
- 元の情報: 進捗の遅れが大きいと要員を追加する。要員の追加は、教育に 1 か月かかったあとで進捗の速さを上げる。進捗の速さが上がると進捗の遅れは小さくなる（逆向き）
- 主張（見出し）: 要員を追加すると進捗の遅れは戻るが、教育に 1 か月かかるため効き始めが遅い

```dot
// 実行: neato -Tpng -Gsplines=curved
digraph G {
  label="要員を追加すると進捗の遅れは戻るが、教育に 1 か月かかるため効き始めが遅い"; labelloc=t; fontsize=18; fontname="Noto Sans CJK JP";
  node [shape=plaintext, fontname="Noto Sans CJK JP", fontsize=16]; edge [fontname="Noto Sans CJK JP", fontsize=14, color="#616161"];
  a [label="進捗の遅れ", pos="1,2.5!"]; b [label="要員の追加", pos="5,2.5!"]; c [label="進捗の速さ", pos="3,0!"];
  a -> b [label="+ "]; b -> c [label="+\n‖ 遅れ\n（教育に 1 か月）"]; c -> a [label="- "];
  r [label="B\n遅れを戻す", shape=circle, color="#1565c0", fontcolor="#1565c0", style=bold, fontsize=14, width=0.9, pos="3,1.5!"];
}
```

## Rendering
dot（`neato -Gsplines=curved`。変数の位置を `pos="x,y!"` で固定して、ループが円に見えるようにする。ループの種類を中央に置く。遅れは辺のラベルに「‖ 遅れ（長さ）」と書く） → drawio（遅れの記号を矢印の線の上に描く時）

## Common Mistakes
- 符号を付けない、または逆に付ける。作図後にループを読み上げ、逆符号の数が偶数なら R、奇数なら B であることを確かめる
- 変数を動詞や状態語にする（「遅れる」「忙しい」）。増減する量の名詞にする
- 遅れがあるのに書かない。遅れは短い線の記号とラベルで矢印に付ける
- 一直線の因果を、循環のように見せるために末尾から先頭へ矢印を引く。戻る影響が元の情報に無いなら、循環にしない
- ループを 3 本以上詰める。1 図 1〜2 本にして、変数は 6 個までにする
- 実際の値と認知された値を混ぜる（「進捗」と「進捗の報告」）。どちらの量かを変数名で区別する

## 根拠
- Causal loop diagram（符号・R/B ループ・遅れ）: https://en.wikipedia.org/wiki/Causal_loop_diagram
- Kim, Guidelines for Drawing Causal Loop Diagrams: https://thesystemsthinker.com/wp-content/uploads/2016/01/PG03E-Guidelines-for-Drawing-Causal-Loop-Diagrams.pdf
