# swimlane

## Suitable For
- 業務の流れが申請者・承認者・経理のように複数の担当をまたぎ、受け渡しの待ちや手戻りが論点（経営・業務報告、業務改善の提案）
- 担当ごとの責任の範囲を示し、どの受け渡しで時間がかかるかを見せたい
- システムとチームが混ざる運用手順で、どちらの作業かを分けて見せたい（技術設計書の運用フロー）

## Unsuitable For
- 担当が論点でなく、分岐や繰り返しが主（`flowchart`）
- システム間の呼び出しと応答の順序・待ちが論点（`sequence-diagram`）
- 担当が 1 つだけ、または 6 主体以上（担当の絞り込みか、図の分割。1 つなら `flowchart` か `process-steps`）
- 手順の日付・期間・期限が論点（`gantt`）

## Input Requirements
- 主体（チーム・システム）が 2〜5 つ
- 手順ごとに担当する主体が 1 つ（1 つの手順を 2 つの主体にまたがらせない）
- 手順の順序と、主体をまたぐ受け渡し
- 待ちや手戻りを強調するなら、その受け渡しが最も大きいと言える根拠（測った待ち時間、件数など）
- 担当が決まらない手順があれば描かず、決まっていない手順を本文に書く

## Selection Criteria
- 主張が「誰の作業か」「どの受け渡しが詰まるか」にある
- 受け渡しが 2 回以上あり、担当を消すと読み手が失うものがある

## Alternatives
- 紛らわしい組: selection-guide の「段階の列 / フローチャート / シーケンス図 / スイムレーン図」
- 組の外: `sequence-diagram` — 主体がシステムで、呼び出しと応答の往復が論点の時

## Examples

### 経営・業務報告: 経費精算で最も待ちが長いのは申請者から上長への受け渡し
- 元の情報: 経費精算は、申請者が申請し、上長が承認し、経理が金額と領収書を確認して支払う。上長が差し戻すと申請者に戻る。直近 3 か月の計測で、申請から上長の承認までの待ちは平均 3 日で、3 つの受け渡しの中で最も長い。
- 主張（見出し）: 経費精算の遅れは、申請者から上長への受け渡しの承認待ち（平均 3 日）に集中している。

```xml
<mxfile>
  <diagram name="swimlane">
    <mxGraphModel dx="800" dy="500" grid="0" page="1" pageWidth="850" pageHeight="500">
      <root>
        <mxCell id="0"/>
        <mxCell id="1" parent="0"/>
        <mxCell id="title" value="経費精算の遅れは、申請者から上長への承認待ち（平均 3 日）に集中している" style="text;html=1;fontSize=16;fontStyle=1;align=left;" vertex="1" parent="1"><mxGeometry x="0" y="10" width="780" height="30" as="geometry"/></mxCell>
        <mxCell id="L1" value="申請者" style="swimlane;horizontal=0;startSize=30;fontSize=14;fillColor=#f3f4f6;strokeColor=#9ca3af;" vertex="1" parent="1"><mxGeometry x="0" y="60" width="780" height="110" as="geometry"/></mxCell>
        <mxCell id="L2" value="上長" style="swimlane;horizontal=0;startSize=30;fontSize=14;fillColor=#f3f4f6;strokeColor=#9ca3af;" vertex="1" parent="1"><mxGeometry x="0" y="170" width="780" height="110" as="geometry"/></mxCell>
        <mxCell id="L3" value="経理" style="swimlane;horizontal=0;startSize=30;fontSize=14;fillColor=#f3f4f6;strokeColor=#9ca3af;" vertex="1" parent="1"><mxGeometry x="0" y="280" width="780" height="110" as="geometry"/></mxCell>
        <mxCell id="s1" value="経費を申請する" style="rounded=1;fontSize=14;fillColor=#ffffff;strokeColor=#6b7280;" vertex="1" parent="L1"><mxGeometry x="60" y="30" width="140" height="50" as="geometry"/></mxCell>
        <mxCell id="s2" value="申請を承認する" style="rounded=1;fontSize=14;fillColor=#ffffff;strokeColor=#6b7280;" vertex="1" parent="L2"><mxGeometry x="260" y="30" width="140" height="50" as="geometry"/></mxCell>
        <mxCell id="s3" value="金額と領収書を確認する" style="rounded=1;fontSize=14;fillColor=#ffffff;strokeColor=#6b7280;" vertex="1" parent="L3"><mxGeometry x="370" y="30" width="170" height="50" as="geometry"/></mxCell>
        <mxCell id="s4" value="支払う" style="rounded=1;fontSize=14;fillColor=#ffffff;strokeColor=#6b7280;" vertex="1" parent="L3"><mxGeometry x="660" y="30" width="90" height="50" as="geometry"/></mxCell>
        <mxCell id="e1" value="申請（承認待ち 平均 3 日）" style="edgeStyle=orthogonalEdgeStyle;rounded=0;strokeWidth=3;strokeColor=#b91c1c;fontSize=13;fontColor=#b91c1c;fontStyle=1;exitX=1;exitY=0.5;exitDx=0;exitDy=0;entryX=0.5;entryY=0;entryDx=0;entryDy=0;labelBackgroundColor=#ffffff;" edge="1" parent="1" source="s1" target="s2"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e2" value="承認済みの申請" style="edgeStyle=orthogonalEdgeStyle;rounded=0;strokeColor=#6b7280;fontSize=13;exitX=1;exitY=0.5;exitDx=0;exitDy=0;entryX=0.5;entryY=0;entryDx=0;entryDy=0;labelBackgroundColor=#ffffff;" edge="1" parent="1" source="s2" target="s3"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e3" value="確認済み" style="edgeStyle=orthogonalEdgeStyle;rounded=0;strokeColor=#6b7280;fontSize=13;exitX=1;exitY=0.5;exitDx=0;exitDy=0;entryX=0;entryY=0.5;entryDx=0;entryDy=0;labelBackgroundColor=#ffffff;" edge="1" parent="1" source="s3" target="s4"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="e4" value="差し戻し" style="edgeStyle=orthogonalEdgeStyle;rounded=0;strokeColor=#9ca3af;dashed=1;fontSize=13;exitX=0;exitY=0.5;exitDx=0;exitDy=0;entryX=0.5;entryY=1;entryDx=0;entryDy=0;labelBackgroundColor=#ffffff;" edge="1" parent="1" source="s2" target="s1"><mxGeometry relative="1" as="geometry"/></mxCell>
        <mxCell id="note" value="赤の太線: 3 つの受け渡しのうち、待ちが最も長いもの" style="text;html=1;fontSize=13;fontColor=#b91c1c;align=left;" vertex="1" parent="1"><mxGeometry x="0" y="400" width="500" height="24" as="geometry"/></mxCell>
      </root>
    </mxGraphModel>
  </diagram>
</mxfile>
```

## Rendering
drawio（レーンは `swimlane;horizontal=0` のコンテナ、手順の箱はそのレーンの子にして座標をレーン内で持つ） → Mermaid flowchart（`subgraph` をレーンにする。`swimlane-beta` は構文が変わりうる beta なので GitHub 等で描けない場合がある）

## Common Mistakes
- 元の情報に無い手順・担当・受け渡しを足す（承認の前に確認者を置くなど）。矢印は元の情報の受け渡しと 1 本ずつ突き合わせる
- 1 つの手順を 2 本のレーンにまたがせる。担当を 1 つに決め、決まらない手順は描かずに本文へ書く
- 手順の箱が主役になり、レーンをまたぐ矢印を目立たせない。一番大事なのは受け渡しで、待ちや手戻りが最も大きい 1 本だけに色を付ける
- 全部の受け渡しに色を付ける。強調が 1 か所でなくなり、どこが詰まるかが読めない
- レーンの名前を内部の識別子にする（`svc_approval` など）。読み手の言葉の役割名にして、左端に書く
- 待ちの根拠が無いのに「ここで詰まる」と強調する。根拠となる計測値を矢印の脇に添えるか、強調をやめる

## 根拠
- Wikipedia "Swimlane"（担当と責任の区別が目的。起源と Rummler & Brache）: https://en.wikipedia.org/wiki/Swimlane
- Camunda "BPMN reference"（Pool / Lane の意味。Lane が表すものは自由）: https://camunda.com/bpmn/reference/
- cathrynlavery/diagram-design（MIT）: https://github.com/cathrynlavery/diagram-design
- Mermaid の図種一覧（Swimlanes は Beta）: https://mermaid.js.org/intro/syntax-reference.html
