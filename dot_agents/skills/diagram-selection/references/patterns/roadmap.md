# roadmap

## Suitable For
- 経営・業務報告や提案書で、今後の狙い（テーマ）を四半期や半期の粒度で並べ、いまの位置を示す
- 日付を約束にしたくない計画を、「いま / 次 / その先」の 3 つの地平で見せる
- 設計書で、基盤の移行や機能追加の段階をテーマ単位で示す

## Unsuitable For
- 作業ごとの期限・期間・依存・重なりを管理する（`gantt`）
- 過去の出来事の順序と間隔（`timeline`）
- 時期を問わず、いまどの段階かだけを示す（`process-steps`）
- テーマが 3 つ以下で時期の区別が要らない（文章か箇条書き）

## Input Requirements
- テーマ（目的・狙い）3〜10 個と、各テーマの粗い時期（四半期・半期、または いま / 次 / その先）
- いまの位置（どのテーマが進行中か）
- 時期が約束か見込みかの区別。欠けたら描かず、欠けているテーマや時期を本文に書く

## Selection Criteria
- 主張が「何の順で、何を狙うか」と「いまどこか」で、作業の粒度でなく目的の粒度
- 時期は粗く、日付で約束しない

## Alternatives
- 紛らわしい組: selection-guide の「ロードマップ / ガントチャート / タイムライン / 段階の列」

## Examples

### 企画・提案・意思決定: 年間の計画を四半期で見せる
- 元の情報: 2026 年の計画。Q1 は認証基盤の移行（完了）、Q2 は受注データ基盤の移行と旧基盤の停止（いま）、Q3 は顧客向けレポート、Q4 は複数拠点の統合。移行は上期、新機能は下期
- 主張（見出し）: 上期は移行、下期は新機能。いまは移行の 2 段目

```mermaid
%%{init: {"themeVariables": {"cScale0": "#dee2e6", "cScale1": "#d9480f", "cScale2": "#dee2e6", "cScale3": "#dee2e6", "cScaleLabel0": "#333333", "cScaleLabel1": "#ffffff", "cScaleLabel2": "#333333", "cScaleLabel3": "#333333"}}}%%
timeline
    title 上期は移行、下期は新機能。いまは移行の 2 段目
    2026 Q1 : 認証基盤の移行 (完了)
    2026 Q2 : 受注データ基盤の移行 (いま) : 旧基盤の停止
    2026 Q3 : 顧客向けレポート
    2026 Q4 : 複数拠点の統合
```

### ソフトウェア・システム設計: 日付を約束せず 3 つの地平で見せる
- 元の情報: いまは受注データ基盤の移行。次の四半期は旧基盤の停止と運用の自動化。顧客向けレポートと複数拠点の統合は、時期が決まっていない
- 主張（見出し）: いまは移行に集中し、新機能は移行が終わってから時期を決める

```mermaid
flowchart LR
    subgraph NOW["いま (今四半期)"]
        direction TB
        N1["受注データ基盤の移行"]
    end
    subgraph NEXT["次 (来四半期)"]
        direction TB
        X1["旧基盤の停止"]
        X2["運用の自動化"]
    end
    subgraph LATER["その先 (日付は未定)"]
        direction TB
        L1["顧客向けレポート"]
        L2["複数拠点の統合"]
    end
    NOW ~~~ NEXT ~~~ LATER
    classDef now fill:#d9480f,color:#ffffff,stroke:#d9480f
    classDef other fill:#f1f3f5,color:#333333,stroke:#868e96
    class N1 now
    class X1,X2,L1,L2 other
    style NOW fill:#ffffff,stroke:#adb5bd
    style NEXT fill:#ffffff,stroke:#adb5bd
    style LATER fill:#ffffff,stroke:#adb5bd
```

## Rendering
fig ロードマップ（sebas の問いのみ） → drawio（テーマを列と行に置く。文書サービスや資料に載せる時） → Mermaid `timeline`（四半期ごとの列）か `flowchart` の subgraph（いま / 次 / その先）

## Common Mistakes
- テーマでなく作業を並べ、ガントになる。1 項目は「何を狙うか」の粒度にし、作業の依存や日数は書かない
- 時期の約束でない項目に日付を書く。見込みの時期は四半期や「その先」で書き、約束かどうかを注記する
- いまの位置を示さない。いまのテーマ 1 つ（または 1 つの時期）だけに色を付ける
- 全テーマを時期に並べ、項目が 10 個を超える。重要なテーマだけにして、残りは表か別の図にする
- 元の情報に無いテーマや時期を足して、四半期の穴を埋める。空いた時期は空けておく
- Mermaid の `timeline` で、時期の幅が違う（月と年が混ざる）項目を同じ列幅に並べる。粒度をそろえる

## 根拠
- Aha! ロードマップとガントの違い（ベンダー記事）: https://www.aha.io/blog/product-roadmaps-vs-gantt-charts
- ProdPad Now / Next / Later（ベンダー記事）: https://www.prodpad.com/blog/invented-now-next-later-roadmap/
- Mermaid の図種と構文（timeline）: https://mermaid.js.org/intro/syntax-reference.html
