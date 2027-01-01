# scope-diagram

## Suitable For
- 企画・提案・意思決定: 今回の施策・改修・調査で、何を対象にし、何を対象外にするかを合意する
- 経営・業務報告: 取り組みの対象部門・対象業務と、対象外にした範囲とその理由を見せる
- ソフトウェア・システム設計: 設計・移行の対象機能と、今回は扱わない機能の境界を見せる

## Unsuitable For
- 境界の内側の構成（何がどうつながるか）: `architecture-overview` か `c4-context`
- 項目ごとの前後の差: `diff-table` か `before-after`
- 時期で分ける範囲（今期 / 来期）: `roadmap`

## Input Requirements
- 対象の項目一覧と、対象外の項目一覧（対象外にも 2〜3 個の例が要る）
- 境界の基準（対象と対象外を分ける 1 つの問い）。基準が言えない境界は図にしない
- 対象外の項目ごとに、基準に照らした理由（1 行）
- 項目は全体で 12 個まで

## Selection Criteria
- 論点が「どこまでやり、どこからやらないか」で、読み手が範囲を確認・合意する
- 境界の基準を 1 行で言い切れる

## Alternatives
- 組の外: `architecture-overview` — 範囲の合意ではなく、範囲の中の構成を見せる時
- 組の外: `venn-diagram` — 2 つの集合が重なる部分を見せる時

## Examples

### 企画・提案・意思決定: 申請業務の改修の対象と対象外
- 元の情報: 改修の対象は経費精算・休暇申請・備品の購入申請。取引先への発注（社外の取引先が承認に関わる）、顧客への請求（社外の顧客が支払う）、外部委託先の稼働報告（社外の委託先が入力する）は対象外。基準は「申請から承認までに社外の相手が入らないか」
- 主張（見出し）: 今回の改修は、社内で完結する申請業務の 3 つに限り、社外が関わる業務は対象外にする

```xml
<mxfile><diagram name="p"><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="n1" value="今回の改修は、社内で完結する申請業務の 3 つに限り、社外が関わる業務は対象外にする" style="text;html=1;whiteSpace=wrap;fontSize=13;fontSize=16;fontStyle=1;align=left;" vertex="1" parent="1"><mxGeometry x="30" y="10" width="760" height="30" as="geometry"/></mxCell>
<mxCell id="n2" value="" style="whiteSpace=wrap;html=1;fontSize=13;rounded=1;fillColor=none;strokeColor=#E65100;strokeWidth=2;dashed=1;" vertex="1" parent="1"><mxGeometry x="30" y="100" width="370" height="260" as="geometry"/></mxCell>
<mxCell id="n3" value="対象: 社内で完結する申請業務" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;fontColor=#E65100;" vertex="1" parent="1"><mxGeometry x="45" y="106" width="340" height="24" as="geometry"/></mxCell>
<mxCell id="n4" value="経費精算" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=1;rounded=1;" vertex="1" parent="1"><mxGeometry x="60" y="145" width="310" height="50" as="geometry"/></mxCell>
<mxCell id="n5" value="休暇申請" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=1;rounded=1;" vertex="1" parent="1"><mxGeometry x="60" y="213" width="310" height="50" as="geometry"/></mxCell>
<mxCell id="n6" value="備品の購入申請" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=1;rounded=1;" vertex="1" parent="1"><mxGeometry x="60" y="281" width="310" height="50" as="geometry"/></mxCell>
<mxCell id="n7" value="対象外" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="460" y="106" width="300" height="24" as="geometry"/></mxCell>
<mxCell id="n8" value="取引先への発注&lt;br&gt;社外の取引先が承認に関わる" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="440" y="145" width="330" height="50" as="geometry"/></mxCell>
<mxCell id="n9" value="顧客への請求&lt;br&gt;社外の顧客が支払う" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="440" y="213" width="330" height="50" as="geometry"/></mxCell>
<mxCell id="n10" value="外部委託先の稼働報告&lt;br&gt;社外の委託先が入力する" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="440" y="281" width="330" height="50" as="geometry"/></mxCell>
<mxCell id="n11" value="境界の基準: 申請から承認までに社外の相手が入らないか" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="30" y="375" width="740" height="24" as="geometry"/></mxCell>
</root></mxGraphModel></diagram></mxfile>
```

### 経営・業務報告: 同じ範囲を表で渡す
- 元の情報: 上と同じ。図にせず、貼り付け先が表だけの場合
- 主張（見出し）: 今回の改修は、社内で完結する申請業務の 3 つに限る

```markdown
| 区分 | 項目 | 境界の基準（申請から承認までに社外の相手が入らないか）に照らした理由 |
|---|---|---|
| 対象 | 経費精算 | 社内の申請者と承認者だけ |
| 対象 | 休暇申請 | 社内の申請者と承認者だけ |
| 対象 | 備品の購入申請 | 社内の申請者と承認者だけ |
| 対象外 | 取引先への発注 | 社外の取引先が承認に関わる |
| 対象外 | 顧客への請求 | 社外の顧客が支払う |
| 対象外 | 外部委託先の稼働報告 | 社外の委託先が入力する |
```

## Rendering
fig 範囲（sebas の問いのみ） → drawio（対象は破線の枠の中、対象外は枠の外。基準を図の下に 1 行で書く） → 表（区分・項目・理由の 3 列。出力先が表だけの時）

## Common Mistakes
- 境界の基準を書かず、対象と対象外だけを並べる。基準が無いと、境界上の項目が出た時に判断できない
- 対象外を書かない（対象だけの図）。範囲の合意は対象外を見せて初めて成り立つ
- 対象外の理由が「今回は見送る」のような日程の理由で、基準と食い違う。基準で分けられない項目は、別の理由の欄を作る
- 枠の外に対象外以外（参考の項目）を置いて、どれが対象外か曖昧になる
- 対象外の項目まで色付きにする。対象を強調し、対象外は灰色にする

## 根拠
- C4 Model の図のチェックリスト（図のスコープが分かること）: https://c4model.com/diagrams/checklist
- Analysis Function, Data visualisation: charts（図の主張を先に決める）: https://analysisfunction.civilservice.gov.uk/policy-store/data-visualisation-charts
