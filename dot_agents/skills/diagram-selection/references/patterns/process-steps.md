# process-steps

## Suitable For
- 導入・移行・審査などが分岐なしの 3〜7 段で進み、いまどの段かを見せたい（企画・提案、経営・業務報告）
- 進捗報告で「完了した段」「いまの段」「これからの段」を一目で分けたい
- 技術設計書の移行手順の全体像（細部は番号付きの手順に任せる）

## Unsuitable For
- 分岐・やり直しが主（`flowchart`）
- 段ごとの担当が論点（`swimlane`）
- 段に期間・日付・重なりがあり、期限が論点（`gantt`）
- 要素が 3 つ以下の一直線（文章で足りる。SKILL.md の「図にしない条件」）

## Input Requirements
- 分岐のない段が 3〜7 個と、その順序
- 現在地（どの段か。進捗報告の場合）。現在地が論点でなければ省いてよい
- 各段の名前（動詞または名詞 1 語句）。段ごとに補足がある場合は期日・状態を 1 行まで

## Selection Criteria
- 順序が一本で、読み手が知りたいのは「全体で何段あり、いまどこか」
- 分岐や並行が 1 つでも出たら選ばない

## Alternatives
- 紛らわしい組: selection-guide の「段階の列 / フローチャート / シーケンス図 / スイムレーン図」、「ロードマップ / ガントチャート / タイムライン / 段階の列」
- 組の外: `key-points` — 段ではなく結論と根拠を並べたい時

## Examples

### 企画・提案: 勤怠システムの導入が 5 段階で進み、いまは試験運用の段階
- 元の情報: 新しい勤怠システムの導入は、要件整理（完了）、製品選定（完了）、試験運用（2 部署、10 月末まで、実施中）、全社展開（11 月）、旧システム停止（12 月）の順に進める。
- 主張（見出し）: 勤怠システムの導入は 5 段階のうち第 3 段階の試験運用中で、全社展開は 11 月に始める。

```mermaid
---
title: 勤怠システムの導入は第 3 段階の試験運用中で、全社展開は 11 月に始める
---
flowchart LR
  S1["1 要件整理<br/>完了"] --> S2["2 製品選定<br/>完了"] --> S3["3 試験運用<br/>2 部署・10 月末まで"] --> S4["4 全社展開<br/>11 月"] --> S5["5 旧システム停止<br/>12 月"]
  classDef done fill:#e5e7eb,stroke:#9ca3af,color:#374151
  classDef now fill:#fde68a,stroke:#b45309,stroke-width:3px,color:#111827
  classDef next fill:#ffffff,stroke:#9ca3af,color:#374151
  class S1,S2 done
  class S3 now
  class S4,S5 next
```

## Rendering
fig 段取り（sebas の問いのみ） → Mermaid flowchart（`LR` の一本線、現在地だけ `classDef` で色を付ける） → drawio

## Common Mistakes
- 元の情報に無い段を足して数合わせをする（定番の手順に引かれる）。段は元の情報の順序どおりに書く
- 分岐・やり直しがあるのに一本線に直す。分岐が出たら `flowchart` にする
- 現在地を示さない、または複数の段を強調する。色は現在地の 1 段だけにし、完了は灰色、これからは白抜きにする
- 段が 8 以上になる。まとめられる段を束ねるか、局面ごとに図を分ける
- 段の説明を長く書いて箱が膨らむ。箱には名前と状態・期日の 1 行だけ置き、説明は本文に書く

## 根拠
- Duarte（Slide:ology の図の原型の解説。順序は Flow、1 文で説明し返せない図は失敗）: https://thinkinsights.net/insights/use-diagrams-tell-stories
- Analysis Function（メッセージを数文で書けないなら単純化する）: https://analysisfunction.civilservice.gov.uk/policy-store/data-visualisation-charts
