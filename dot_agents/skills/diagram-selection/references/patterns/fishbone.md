# fishbone

## Suitable For
- ソフトウェア・システム設計: 障害の原因分析で、調べた範囲（設定・コード・インフラ・運用など）と、確定した原因を見せる
- 経営・業務報告: 品質・遅延・クレームの原因を、分類ごとの調査結果として見せる
- 結論だけでなく、「何を調べて何を除いたか」を読み手に渡したい時

## Unsuitable For
- 調べた範囲を見せる必要が無い（原因の 1 行と根拠で足りる）: 文章か `causal-chain`
- 原因が一本道: `causal-chain`
- 原因が循環する: `causal-loop`
- これから調べる問いの分解: `issue-tree`

## Input Requirements
- 結果（観測された症状）が 1 つ。右端に置く 1 文
- 原因の分類 4〜6 個（設定・コード・インフラ・運用、または 5M など）
- 分類ごとに調べた原因の候補を 1〜3 個、短く。調べて除いたものと、確定したものを区別できる
- 確定した原因とその根拠。確定が無い時は図にせず、調査中と書く

## Selection Criteria
- 論点が「どの分類まで調べ、どれが原因だったか」
- 候補は複数の分類にまたがり、一直線には書けない

## Alternatives
- 紛らわしい組: selection-guide の「因果の連鎖 / 特性要因図 / イシューツリー / 因果ループ図」
- 組の外: `problem-solution` — 原因が確定し、打ち手と効果を示す時

## Examples

### ソフトウェア・システム設計: 配信停止の原因分析
- 元の情報: 動画配信が 40 分止まった。設定（タイムアウト値は仕様どおり、配信先 URL は正しい）、コード（直近のリリースの影響なし、リトライ処理に変更なし）、インフラ（ロードバランサは正常、サーバーの CPU は平常）は異常なし。運用で、証明書の更新担当が未定で、期限の通知が届かず失効していた
- 主張（見出し）: 配信停止の原因は証明書の失効で、設定・コード・インフラは調べて異常が無かった

```xml
<mxfile><diagram name="p"><mxGraphModel><root>
<mxCell id="0"/><mxCell id="1" parent="0"/>
<mxCell id="t" value="配信停止の原因は証明書の失効で、設定・コード・インフラは調べて異常が無かった" style="text;html=1;fontSize=16;fontStyle=1;align=left" vertex="1" parent="1"><mxGeometry x="30" y="10" width="800" height="30" as="geometry"/></mxCell>
<mxCell id="sp" style="endArrow=block;endFill=1;strokeColor=#9E9E9E;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="40" y="260" as="sourcePoint"/><mxPoint x="810" y="260" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="head" value="配信が 40 分&lt;br&gt;止まった" style="rounded=1;whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;strokeWidth=2;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="810" y="220" width="130" height="80" as="geometry"/></mxCell>
<mxCell id="b1" style="endArrow=block;endFill=1;strokeColor=#9E9E9E;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="190" y="90" as="sourcePoint"/><mxPoint x="300" y="260" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="c1" value="設定" style="rounded=1;whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;" vertex="1" parent="1"><mxGeometry x="140" y="55" width="100" height="32" as="geometry"/></mxCell>
<mxCell id="x10" value="タイムアウト値は仕様どおり" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="-9" y="138" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="x11" value="配信先の URL は正しい" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="26" y="193" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="b2" style="endArrow=block;endFill=1;strokeColor=#9E9E9E;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="490" y="90" as="sourcePoint"/><mxPoint x="600" y="260" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="c2" value="コード" style="rounded=1;whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;" vertex="1" parent="1"><mxGeometry x="440" y="55" width="100" height="32" as="geometry"/></mxCell>
<mxCell id="x20" value="直近のリリースの影響なし" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="290" y="138" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="x21" value="リトライ処理に変更なし" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="326" y="193" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="b3" style="endArrow=block;endFill=1;strokeColor=#9E9E9E;strokeWidth=2;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="190" y="430" as="sourcePoint"/><mxPoint x="300" y="260" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="c3" value="インフラ" style="rounded=1;whiteSpace=wrap;html=1;fontSize=13;fillColor=#F2F2F2;strokeColor=#9E9E9E;" vertex="1" parent="1"><mxGeometry x="140" y="432" width="100" height="32" as="geometry"/></mxCell>
<mxCell id="x30" value="ロードバランサは正常" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="26" y="303" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="x31" value="サーバーの CPU は平常" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#616161;" vertex="1" parent="1"><mxGeometry x="-9" y="358" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="b4" style="endArrow=block;endFill=1;strokeColor=#E65100;strokeWidth=3;" edge="1" parent="1"><mxGeometry relative="1" as="geometry"><mxPoint x="490" y="430" as="sourcePoint"/><mxPoint x="600" y="260" as="targetPoint"/></mxGeometry></mxCell>
<mxCell id="c4" value="運用" style="rounded=1;whiteSpace=wrap;html=1;fontSize=13;fillColor=#FFE0B2;strokeColor=#E65100;" vertex="1" parent="1"><mxGeometry x="440" y="432" width="100" height="32" as="geometry"/></mxCell>
<mxCell id="x40" value="証明書の更新担当が未定だった" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#E65100;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="326" y="303" width="230" height="24" as="geometry"/></mxCell>
<mxCell id="x41" value="期限の通知が届かず失効した" style="text;html=1;fontSize=12;align=right;verticalAlign=middle;fontColor=#E65100;fontStyle=1;" vertex="1" parent="1"><mxGeometry x="290" y="358" width="230" height="24" as="geometry"/></mxCell>
</root></mxGraphModel></diagram></mxfile>
```

## Rendering
drawio（背骨は右向きの矢印、分類の骨は上下に交互に付ける。確定した骨 1 本の線・文字と結果の箱だけ橙、ほかは灰色） → mmd ishikawa-beta（mmdc 11.12.0 で描けた。ただし骨ごとの色分けができず、beta で GitHub で描けない場合がある。確定した原因は文字の頭に「確定:」と付ける）

## Common Mistakes
- 右端に結果ではなく原因や対策を置く。右端は観測された結果（症状）1 つ
- 分類の骨を片側（上だけ）に並べる。背骨の上下に交互に付ける
- 調べた原因を長い文にする。分類の下に短く並べる（1 行で収まる語句）
- 色を全部の骨に付ける。確定した原因の骨 1 本と結果の箱にだけ色を付け、ほかは灰色にする
- 調べていない分類を、見栄えのために埋める。調べた範囲だけを載せる
- 「除いた」ことの根拠が無い。「異常なし」と書く候補には確認した事実（ログ・設定値）が本文にある

## 根拠
- cathrynlavery/diagram-design（MIT）: https://github.com/cathrynlavery/diagram-design
- Ishikawa diagram（分類枠と原因の整理）: https://en.wikipedia.org/wiki/Ishikawa_diagram
- Five whys（各原因を掘る時の組み合わせと限界）: https://en.wikipedia.org/wiki/Five_whys
