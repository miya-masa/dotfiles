# two-by-two

## Suitable For
- 提案書で、施策の候補を「効果 × 工数」の 2 軸で 4 区分に置き、どこから手を付けるかを決める
- 設計レビューで、改善項目を「影響 × 修正コスト」で整理し、返済の順を決める
- 軸が測った値でなく、相対の評価（高い・低い）で足りる時

## Unsuitable For
- 両軸とも測った量で、点の位置の正確さや相関を見せたい（`scatter-plot`）
- 影響と起こりやすさの等級でリスクの重さを決める（`risk-matrix`）
- 項目が 3 つ以下、または 13 個以上（文章か表。13 個以上は絞るか分ける）
- 座標の数値で順位を付ける（点の位置は精密でない。順位が要るなら表）

## Input Requirements
- 2 軸の名前（1 語ずつ）と、各軸の高い・低いの意味
- 項目 3〜12 個。各項目の 2 軸での相対評価の根拠（誰が、何に基づいて付けたか）
- 4 象限それぞれの意味（「最初にやる」「計画して進める」など）。欠けたら描かず、欠けている軸の定義や評価の根拠を本文に書く

## Selection Criteria
- 主張が「この象限の項目から着手する」のように、位置で行動が決まる
- 軸が連続量でなく、読み手が高低で納得できる

## Alternatives
- 紛らわしい組: selection-guide の「散布図 / 2 軸マトリクス / リスクマトリクス」
- 組の外: `comparison-table` — 項目ごとの評価の理由を読ませたい時

## Examples

### 企画・提案・意思決定: 自動化の候補から着手する 3 件を選ぶ
- 元の情報: 候補 7 件。効果（月あたりの削減時間）と工数（見積もり）を、担当チームが 5 段階で相対評価した。効果が大きく工数が小さいのは、請求書の自動送付・問い合わせ分類の自動化・月次レポートの自動作成
- 主張（見出し）: 効果が大きく工数の小さい 3 件から着手する

```mermaid
%%{init: {"quadrantChart": {"pointTextPadding": 14, "pointLabelFontSize": 14}, "themeVariables": {"quadrant1Fill": "#ffffff", "quadrant2Fill": "#ffffff", "quadrant3Fill": "#ffffff", "quadrant4Fill": "#ffffff", "quadrant1TextFill": "#555555", "quadrant2TextFill": "#555555", "quadrant3TextFill": "#555555", "quadrant4TextFill": "#555555", "quadrantPointFill": "#888888", "quadrantPointTextFill": "#333333"}}}%%
quadrantChart
    title 効果が大きく工数の小さい 3 件から着手する
    x-axis "工数 小" --> "工数 大"
    y-axis "効果 小" --> "効果 大"
    quadrant-1 "計画して進める"
    quadrant-2 "最初にやる"
    quadrant-3 "後回し"
    quadrant-4 "見直す"
    "請求書の自動送付": [0.2, 0.85] radius: 10, color: #d9480f
    "問い合わせ分類の自動化": [0.3, 0.75] radius: 10, color: #d9480f
    "月次レポートの自動作成": [0.15, 0.65] radius: 10, color: #d9480f
    "ダッシュボード刷新": [0.7, 0.8]
    "社内ポータル統合": [0.85, 0.45]
    "ログイン画面の改装": [0.2, 0.25]
    "旧データの移行": [0.75, 0.2]
```

### ソフトウェア・システム設計: 技術的負債の返済の順
- 元の情報: 負債 6 件。障害への影響と修正コストを開発チームが相対評価した。影響が大きく直しやすいのは、再接続の無制限リトライと設定ファイルの二重管理
- 主張（見出し）: 影響が大きく直しやすい 2 件から返済する

```mermaid
%%{init: {"quadrantChart": {"pointTextPadding": 14, "pointLabelFontSize": 14}, "themeVariables": {"quadrant1Fill": "#ffffff", "quadrant2Fill": "#ffffff", "quadrant3Fill": "#ffffff", "quadrant4Fill": "#ffffff", "quadrant1TextFill": "#555555", "quadrant2TextFill": "#555555", "quadrant3TextFill": "#555555", "quadrant4TextFill": "#555555", "quadrantPointFill": "#888888", "quadrantPointTextFill": "#333333"}}}%%
quadrantChart
    title 影響が大きく直しやすい 2 件から返済する
    x-axis "修正コスト 小" --> "修正コスト 大"
    y-axis "影響 小" --> "影響 大"
    quadrant-1 "計画して進める"
    quadrant-2 "最初にやる"
    quadrant-3 "後回し"
    quadrant-4 "見直す"
    "再接続の無制限リトライ": [0.2, 0.85] radius: 10, color: #d9480f
    "設定ファイルの二重管理": [0.3, 0.7] radius: 10, color: #d9480f
    "認証モジュールの分離": [0.8, 0.8]
    "テストの不安定さ": [0.55, 0.6]
    "古いログ形式": [0.25, 0.2]
    "ビルド手順の手作業": [0.6, 0.3]
```

## Rendering
fig 2 軸（sebas の問いのみ） → Mermaid `quadrantChart` → drawio（点の位置とラベルの重なりを直したい時、軸名を矢印の先に置きたい時）

## Common Mistakes
- 4 象限を色で塗り分ける。位置と名前で足りる。色を付けるのは「最初にやる」の項目だけにする（Mermaid は象限の塗りを白にし、点の色で示す）
- 軸の名前を中央や軸の線の上に置く。軸の名前は矢印の先（両端）に 1 語ずつ置く（「効果」「工数」）
- 項目を象限の境界の線上に置く（どの象限か曖昧になる）。評価が中間なら、根拠を見直してどちらかに寄せる
- 軸が連続量でない項目を無理に置く、象限に収まらない項目を増やす。項目は 12 個まで
- 座標の数値を精密な値として扱う（「0.73 だから 2 位」）。位置は相対の評価で、順位が要るなら表にする
- 軸の評価の根拠を書かない。誰が何に基づいて高低を付けたかを本文に 1 行書く

## 根拠
- cathrynlavery/diagram-design（MIT）: https://github.com/cathrynlavery/diagram-design
- Mermaid quadrantChart: https://mermaid.js.org/syntax/quadrantChart.html
- Microsoft SmartArt の選び方（マトリクスは 2 次元の分類）: https://support.microsoft.com/en-us/office/choose-a-smartart-graphic-e9a7a134-f8a5-4251-aba2-93f96b88644d
- Eisenhower 法（重要度と緊急度の 4 区分。Time management）: https://en.wikipedia.org/wiki/Time_management
