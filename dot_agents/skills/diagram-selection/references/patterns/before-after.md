# before-after

## Suitable For
- 経営・業務報告: 業務の流れ・承認の段階・体制が、変更前後でどう変わるかを見せる
- ソフトウェア・システム設計: 構成・呼び出しの流れ・画面が、変更前後でどう変わるかを、論点ごとに見せる
- 企画・提案・意思決定: 現行と新方式を、行を論点にして対比し、各行の結論を示す

## Unsuitable For
- 設定・仕様・数値の項目ごとの前後（値が変わる）: `diff-table`
- 変更後だけの構成: `architecture-overview` か `sequence-diagram`
- 変更が効く範囲: `impact-map`
- 複数の案どうしの比較（前後ではない）: `comparison-table`

## Input Requirements
- 同じ粒度の前と後の構造（段階・要素・流れ）。粒度が違うと対比できない
- 変わる箇所と、変わらない箇所
- 各論点について、変わることで何が良くなる（または悪くなる）かの結論 1 行
- 欠けたら描かない: 後の構造が決まっていない時は、前の構造と課題だけを本文に書く

## Selection Criteria
- 論点が「何が変わるか」で、構造・流れ・画面の差が読み手の判断に要る
- 変わらない箇所と変わる箇所を、同じ位置・同じ形で見比べられる

## Alternatives
- 紛らわしい組: selection-guide の「Before / After 図 / 差分比較表」
- 組の外: `architecture-overview` — 変更後の構成だけを説明する時

## Examples

### 経営・業務報告: 経費の承認の変更
- 元の情報: 現行は 申請 → 上長承認 → 経理確認 → 部長承認 の 4 段階で、平均 5 営業日。変更後は 申請 → 上長承認 → 自動チェック（上限額・領収書の有無）の 3 段階で、平均 2 営業日。経理確認と部長承認が自動チェックに置き換わる
- 主張（見出し）: 経費の承認は 4 段階から 3 段階になり、経理と部長の確認が自動チェックに置き換わる

```mermaid
---
title: 経費の承認は 4 段階から 3 段階になり、経理と部長の確認が自動チェックに置き換わる
---
flowchart TB
    subgraph B ["現行（平均 5 営業日）"]
        direction LR
        B1["申請"] --> B2["上長承認"] --> B3["経理確認"] --> B4["部長承認"]
    end
    subgraph A ["変更後（平均 2 営業日）"]
        direction LR
        A1["申請"] --> A2["上長承認"] --> A3["自動チェック<br/>（上限額・領収書の有無）"]
    end
    B ~~~ A
    style B fill:#fff,stroke:#bdbdbd
    style A fill:#fff,stroke:#bdbdbd
    classDef plain fill:#f2f2f2,stroke:#9e9e9e,color:#333
    classDef gone fill:#ffe0b2,stroke:#e65100,color:#333,stroke-width:2px
    classDef new fill:#c8e6c9,stroke:#2e7d32,color:#333,stroke-width:2px
    class B1,B2,A1,A2 plain
    class B3,B4 gone
    class A3 new
```

### ソフトウェア・システム設計: メール送信をキュー経由にする変更
- 元の情報: 現行は API が送信サービスを直接呼び、失敗はその場でエラーを返す。変更後は API がキューに入れて返し、ワーカーが 3 回まで再試行する。メールのテンプレートと宛先の決め方は変わらない
- 主張（見出し）: メール送信をキュー経由にすると、画面の応答は送信の完了を待たなくなり、送信の失敗は再試行される

```xml
<mxfile><diagram name="p"><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="n1" value="メール送信をキュー経由にすると、画面の応答は送信の完了を待たなくなり、送信の失敗は再試行される" style="text;html=1;whiteSpace=wrap;fontSize=13;fontSize=16;fontStyle=1;align=left;" vertex="1" parent="1"><mxGeometry x="30" y="10" width="860" height="30" as="geometry"/></mxCell>
<mxCell id="n2" value="現行" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="150" y="55" width="250" height="24" as="geometry"/></mxCell>
<mxCell id="n3" value="変更後" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="420" y="55" width="250" height="24" as="geometry"/></mxCell>
<mxCell id="n4" value="この行の結論" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="690" y="55" width="250" height="24" as="geometry"/></mxCell>
<mxCell id="n5" value="呼び出し" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="30" y="102" width="110" height="44" as="geometry"/></mxCell>
<mxCell id="n6" value="API が送信サービスを直接呼ぶ" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=2;rounded=1;" vertex="1" parent="1"><mxGeometry x="150" y="90" width="250" height="60" as="geometry"/></mxCell>
<mxCell id="n7" value="API はキューに入れて返す" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#C8E6C9;strokeColor=#2E7D32;strokeWidth=2;rounded=1;" vertex="1" parent="1"><mxGeometry x="420" y="90" width="250" height="60" as="geometry"/></mxCell>
<mxCell id="n8" value="画面の応答が送信を待たない" style="text;html=1;whiteSpace=wrap;fontSize=13;fontColor=#2E7D32;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="690" y="100" width="230" height="44" as="geometry"/></mxCell>
<mxCell id="n9" value="失敗時" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="30" y="182" width="110" height="44" as="geometry"/></mxCell>
<mxCell id="n10" value="その場でエラーを返す" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=2;rounded=1;" vertex="1" parent="1"><mxGeometry x="150" y="170" width="250" height="60" as="geometry"/></mxCell>
<mxCell id="n11" value="ワーカーが 3 回まで再試行する" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#C8E6C9;strokeColor=#2E7D32;strokeWidth=2;rounded=1;" vertex="1" parent="1"><mxGeometry x="420" y="170" width="250" height="60" as="geometry"/></mxCell>
<mxCell id="n12" value="一時的な失敗が利用者に見えない" style="text;html=1;whiteSpace=wrap;fontSize=13;fontColor=#2E7D32;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="690" y="180" width="230" height="44" as="geometry"/></mxCell>
<mxCell id="n13" value="メール内容" style="text;html=1;whiteSpace=wrap;fontSize=13;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="30" y="262" width="110" height="44" as="geometry"/></mxCell>
<mxCell id="n14" value="テンプレートと宛先は API が決める" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="150" y="250" width="250" height="60" as="geometry"/></mxCell>
<mxCell id="n15" value="テンプレートと宛先は API が決める" style="whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;rounded=1;" vertex="1" parent="1"><mxGeometry x="420" y="250" width="250" height="60" as="geometry"/></mxCell>
<mxCell id="n16" value="変わらない" style="text;html=1;whiteSpace=wrap;fontSize=13;fontColor=#616161;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="690" y="260" width="230" height="44" as="geometry"/></mxCell>
</root></mxGraphModel></diagram></mxfile>
```

## Rendering
fig 流れ（sebas の問いのみ） → drawio（行を論点、列を現行と変更後にし、右端の列に各行の結論を置く） → mmd flowchart ×2（現行と変更後を `subgraph` で縦に並べ、変わる箇所だけ色を変える）

## Common Mistakes
- 処理の流れを左右に並べるだけにする。差が伝わらないので、「何が変わるか」を行（論点）に立ててから描く
- 行を論点、列を案にする向きを守らず、案を行にする（比較表と同じ向きにする）
- 左右で位置や形を変える。同じ位置・同じ形を使い、違う箇所だけ色を変える（差分以外を揃えないと違いが見つからない）
- 各行の結論を書かない。各行の末尾にその行の結論を 1 行置き、課題は赤、効果は緑で書く
- 変わらない行を省く。変わらない行は灰色のまま 1 行残して、「ここは変わらない」を見せる
- 構造の差ではなく値の差（設定値・件数）を図に詰める。値は `diff-table` に分ける

## 根拠
- Roam の SQVID（Delta と Status Quo の軸）: https://dmccreary.github.io/infographics/chapters/04-visual-problem-solving-frameworks
- Analysis Function, Data visualisation: charts（正確な値は表）: https://analysisfunction.civilservice.gov.uk/policy-store/data-visualisation-charts
