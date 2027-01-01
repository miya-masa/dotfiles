# problem-solution

## Suitable For
- 企画・提案・意思決定: 洗い出した複数の問題に、それぞれ打ち手と見込みの効果を 1 対 1 で対応させて提案する
- 経営・業務報告: 課題ごとの対策と効果（実績・見込み）を、1 枚にまとめて報告する
- ソフトウェア・システム設計: 開発・運用の課題と改善策を、効果とともに並べる

## Unsuitable For
- 打ち手の案どうしの得失を比べる: `tradeoff-table`
- 打ち手を時期の順に並べる: `roadmap`
- 問題の原因の分析（原因はまだ確定していない）: `fishbone` か `issue-tree`
- 変更の前後の構造の差: `before-after`

## Input Requirements
- 問題 2〜5 個。それぞれに打ち手が 1 つ、効果（見込みの値か、確認済みの結果）が 1 つ
- 効果は測れる形（日数・時間・件数）で書く。測れない効果は「見込み」と書く
- 問題・打ち手・効果の対応が 1 対 1 に決まっている
- 欠けたら描かない: 打ち手の無い問題は、問題のまま本文で別に述べる

## Selection Criteria
- 論点が「どの問題に何を打ち、何が良くなるか」
- 項目数が少なく（2〜5）、行ごとに 1 組で読める

## Alternatives
- 組の外: `tradeoff-table` — 1 つの問題への複数の打ち手の得失を比べる時
- 組の外: `roadmap` — 打ち手の実施の順序・時期を見せる時

## Examples

### 企画・提案・意思決定: 納品の遅れの問題と対策（表）
- 元の情報: 遅延の原因は、レビュー待ちが平均 3 日、テスト環境の取り合い、リリース作業が手作業。対策はそれぞれ、レビュアーを 2 人制にして待ちを 1 日までにする、環境をブランチごとに自動で作る、手順をスクリプト化する。見込みはリードタイムが 3 日、0.5 日短くなる、作業が 2 時間から 10 分
- 主張（見出し）: 遅延の 3 つの問題のうち、レビュー待ちへの打ち手が最も効果が大きい

```markdown
| 問題 | 打ち手 | 効果（見込み） |
|---|---|---|
| **レビュー待ちが平均 3 日** | **レビュアー 2 人制、待ちは 1 日まで** | **リードタイムが 3 日短くなる** |
| テスト環境の取り合いで待つ | テスト環境をブランチごとに自動で作る | 0.5 日短くなる |
| リリース作業が手作業 | 手順をスクリプト化し、自動で実行 | 作業が 2 時間から 10 分になる |
```

### ソフトウェア・システム設計: 同じ内容を図で渡す
- 元の情報: 上と同じ
- 主張（見出し）: 遅延の 3 つの問題のうち、レビュー待ちへの打ち手が最も効果が大きい

```xml
<mxfile><diagram name="p"><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="n1" value="遅延の 3 つの問題のうち、レビュー待ちへの打ち手が最も効果が大きい" style="text;html=1;whiteSpace=wrap;fontSize=13;fontSize=16;fontStyle=1;align=left;" vertex="1" parent="1"><mxGeometry x="30" y="10" width="760" height="30" as="geometry"/></mxCell>
<mxCell id="n2" value="問題" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="30" y="60" width="260" height="24" as="geometry"/></mxCell>
<mxCell id="n3" value="打ち手" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="330" y="60" width="260" height="24" as="geometry"/></mxCell>
<mxCell id="n4" value="効果（見込み）" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="630" y="60" width="260" height="24" as="geometry"/></mxCell>
<mxCell id="n5" value="レビュー待ちが平均 3 日" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="30" y="95" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n6" value="レビュアー 2 人制、待ちは 1 日まで" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="330" y="95" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n7" value="リードタイムが 3 日短くなる" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=2;rounded=1;" vertex="1" parent="1"><mxGeometry x="630" y="95" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n8" style="endArrow=block;endFill=1;strokeColor=#616161;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="290" y="130" as="sourcePoint"/><mxPoint x="330" y="130" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="n9" style="endArrow=block;endFill=1;strokeColor=#616161;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="590" y="130" as="sourcePoint"/><mxPoint x="630" y="130" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="n10" value="テスト環境の取り合いで待つ" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="30" y="190" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n11" value="テスト環境をブランチごとに自動で作る" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="330" y="190" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n12" value="待ちが無くなる（0.5 日短くなる）" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="630" y="190" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n13" style="endArrow=block;endFill=1;strokeColor=#616161;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="290" y="225" as="sourcePoint"/><mxPoint x="330" y="225" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="n14" style="endArrow=block;endFill=1;strokeColor=#616161;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="590" y="225" as="sourcePoint"/><mxPoint x="630" y="225" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="n15" value="リリース作業が手作業" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="30" y="285" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n16" value="手順をスクリプト化し、自動で実行" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="330" y="285" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n17" value="作業が 2 時間から 10 分になる" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="630" y="285" width="260" height="70" as="geometry"/></mxCell>
<mxCell id="n18" style="endArrow=block;endFill=1;strokeColor=#616161;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="290" y="320" as="sourcePoint"/><mxPoint x="330" y="320" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="n19" style="endArrow=block;endFill=1;strokeColor=#616161;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="590" y="320" as="sourcePoint"/><mxPoint x="630" y="320" as="targetPoint"/></mxGeometry></mxCell>
</root></mxGraphModel></diagram></mxfile>
```

## Rendering
fig 問題と解決（sebas の問いのみ） → 表（問題・打ち手・効果の 3 列。効果が最大の行を太字にする） → drawio（問題 → 打ち手 → 効果を横の矢印でつなぐ。効果が最大の行だけ強調する）

## Common Mistakes
- 問題の列に打ち手を混ぜる、または打ち手の列に原因を書く。列ごとに 1 種類の内容にする
- 効果を「改善する」のような測れない語で書く。測れない時は「見込み」と書き、値を示せる行だけ値にする
- 元の情報に無い打ち手や効果を、問題の数を合わせるために足す
- すべての行を強調する。主張（最も効果が大きい）に関わる 1 行だけを強調する
- 6 行以上を詰める。効果の大きい順に 5 行までにし、残りは本文か別の表にする
- 問題が原因の分析の途中のものまで載せる。原因が確定した問題だけ載せる

## 根拠
- Analysis Function, Data visualisation: charts（図の主張を先に書く・正確な値は表）: https://analysisfunction.civilservice.gov.uk/policy-store/data-visualisation-charts
- Issue trees, hypothesis trees and MECE（打ち手の網羅の確認）: https://thinkinsights.net/playbooks/problem-structuring-hypothesis-driven-consulting-playbook-issue-trees-mece
