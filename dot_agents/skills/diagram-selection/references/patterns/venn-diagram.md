# venn-diagram

## Suitable For
- 企画・提案・意思決定: 2 つの案・ツール・顧客層が、共通する機能・特性と、固有のものを見せる
- 経営・業務報告: 2〜3 つの組織・施策の担当範囲が重なる部分を見せる
- ソフトウェア・システム設計: 2 つのシステムの機能が重なる範囲を、統合・置き換えの前に見せる

## Unsuitable For
- 観点ごとの優劣・値の比較: `comparison-table`
- 項目を 2 つの観点の相対評価で置く: `two-by-two`
- 4 集合以上（対称にならず読めない）: 表か `comparison-table`
- 集合の大きさ（件数・金額）を面積で読ませる（ベン図は面積を表さない）: `bar-comparison`

## Input Requirements
- 集合 2〜3 個の定義（何の集合か 1 語で言える）
- 領域ごと（固有・共通）の要素の一覧。領域ごとに 1〜4 個
- 要素の所属が確認済みであること。所属が推測の要素は載せない
- 欠けたら描かない: 共通する要素が 0 件の時は、重ならないと本文で書く

## Selection Criteria
- 論点が「何が共通で、何が片方にしか無いか」
- 重なりの有無そのものが主張で、優劣はつけない

## Alternatives
- 組の外: `comparison-table` — 観点ごとの違いを値・定性で並べたい時
- 組の外: `scope-diagram` — 対象と対象外の境界とその基準を見せたい時

## Examples

### 企画・提案・意思決定: 現行ツールと新ツールの機能の重なり
- 元の情報: 現行ツールの機能は 月次レポート・画面の閲覧・ダッシュボード・権限管理。新ツールは ダッシュボード・権限管理・異常検知の通知・API 連携
- 主張（見出し）: 新ツールは、異常検知の通知と API 連携が増える代わりに、月次レポートと画面の閲覧が無くなる

```xml
<mxfile><diagram name="p"><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="t" value="新ツールは、異常検知の通知と API 連携が増える代わりに、&lt;br&gt;月次レポートと画面の閲覧が無くなる" style="text;html=1;whiteSpace=wrap;fontSize=16;fontStyle=1;align=left" vertex="1" parent="1"><mxGeometry x="30" y="10" width="520" height="50" as="geometry"/></mxCell>
<mxCell id="la" value="現行ツール" style="text;html=1;fontSize=14;fontStyle=1;align=center" vertex="1" parent="1"><mxGeometry x="60" y="75" width="140" height="24" as="geometry"/></mxCell>
<mxCell id="lb" value="新ツール" style="text;html=1;fontSize=14;fontStyle=1;align=center" vertex="1" parent="1"><mxGeometry x="370" y="75" width="140" height="24" as="geometry"/></mxCell>
<mxCell id="a" value="" style="ellipse;whiteSpace=wrap;html=1;fillColor=#9E9E9E;opacity=30;strokeColor=#616161" vertex="1" parent="1"><mxGeometry x="30" y="105" width="320" height="320" as="geometry"/></mxCell>
<mxCell id="b" value="" style="ellipse;whiteSpace=wrap;html=1;fillColor=#1976D2;opacity=30;strokeColor=#1976D2" vertex="1" parent="1"><mxGeometry x="220" y="105" width="320" height="320" as="geometry"/></mxCell>
<mxCell id="ea" value="現行だけ&lt;br&gt;・月次レポート&lt;br&gt;・画面の閲覧" style="text;html=1;fontSize=13;align=left" vertex="1" parent="1"><mxGeometry x="60" y="235" width="150" height="70" as="geometry"/></mxCell>
<mxCell id="eab" value="共通&lt;br&gt;・ダッシュボード&lt;br&gt;・権限管理" style="text;html=1;fontSize=13;align=left" vertex="1" parent="1"><mxGeometry x="232" y="235" width="115" height="70" as="geometry"/></mxCell>
<mxCell id="eb" value="新ツールだけ&lt;br&gt;・異常検知の通知&lt;br&gt;・API 連携" style="text;html=1;fontSize=13;fontStyle=1;fontColor=#0D47A1;align=left" vertex="1" parent="1"><mxGeometry x="362" y="235" width="150" height="70" as="geometry"/></mxCell>
</root></mxGraphModel></diagram></mxfile>
```

## Rendering
drawio（円は半透明にして、重なりが見えるようにする。領域ごとの要素は円の外に出さず、文字は別のテキストとして置く） → mmd venn-beta（beta の図種。領域内に要素を書くと折り返し・重なりが起きたので、集合名だけ・要素は本文に書く）

## Common Mistakes
- 重なりの文字が円の境界にかかる。共通の領域の幅を要素名より広く取る
- 集合の円の大きさで、要素の数や重要度を表す（ベン図は面積を表さない）。同じ大きさの円にする
- 共通の領域が空なのに、無理に重ねて描く。重ならない時は円を離す
- 3 集合で、7 領域のうち意味のある領域が 2〜3 しか無い。残りは空のまま描かず、2 集合に絞るか表にする
- 強調を複数の領域に付ける。主張に関わる 1 領域だけを色付き・太字にする

## 根拠
- Venn diagram（全領域を示す、多くは 2〜3 集合）: https://en.wikipedia.org/wiki/Venn_diagram
- Euler diagram（実際に存在する領域だけを描く違い）: https://en.wikipedia.org/wiki/Euler_diagram
