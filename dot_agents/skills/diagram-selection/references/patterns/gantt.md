# gantt

## Suitable For
- 計画書・提案書で、固定の期限に向けた作業の期間・重なり・順序を示す
- 設計・移行の計画で、どの作業が長く、どれが遅れると期限に響くかを示す
- 作業 5〜15 個の、1 つのプロジェクトのスケジュール

## Unsuitable For
- 目的・テーマと粗い時期だけを示す（`roadmap`）
- 過去の出来事の順序（`timeline`）
- 作業どうしの依存の複雑なつながりを読ませる（`dependency-graph`。ガントの依存線は混雑する）
- 日付が未確定で、期間の見込みも無い（文章で、確定している点だけを書く）

## Input Requirements
- 作業 4〜15 個。各作業の開始（日付か、先行作業の後）と期間
- 固定の期限（マイルストーン）。先行作業の依存。欠けたら描かず、欠けている作業や期間を本文に書く
- 強調する作業 1〜2 個（遅れると期限に響く作業）

## Selection Criteria
- 主張が「どの作業がいつからいつまでか」「どれが期限を左右するか」で、読み手が作業の重なりと余裕を見る
- 期限が固定で、作業の日付に根拠がある

## Alternatives
- 紛らわしい組: selection-guide の「ロードマップ / ガントチャート / タイムライン / 段階の列」

## Examples

### 企画・提案・意思決定: 12 月 1 日の切り替えに向けた作業
- 元の情報: 切り替えは 12 月 1 日で固定。10 月 5 日に移行対象の洗い出し（10 日）。その後に切り替え手順の作成（10 日）とデータ移行の検証（35 日）。顧客への事前案内は手順の作成後に 15 日。リハーサル（7 日）は検証の後
- 主張（見出し）: データ移行の検証が 12 月 1 日の切り替えを左右する

```mermaid
%%{init: {"themeVariables": {"taskBkgColor": "#ced4da", "taskBorderColor": "#868e96", "taskTextColor": "#212529", "taskTextOutsideColor": "#212529", "taskTextDarkColor": "#212529", "critBkgColor": "#ff9f6b", "critBorderColor": "#d9480f", "sectionBkgColor": "#f8f9fa", "altSectionBkgColor": "#ffffff", "sectionBkgColor2": "#f8f9fa", "gridColor": "#dee2e6"}}}%%
gantt
    title データ移行の検証が 12 月 1 日の切り替えを左右する
    dateFormat YYYY-MM-DD
    axisFormat %m/%d
    todayMarker off
    section 準備
    移行対象の洗い出し      :a1, 2026-10-05, 10d
    切り替え手順の作成      :a2, after a1, 10d
    section 移行
    データ移行の検証        :crit, b1, after a1, 35d
    顧客への事前案内        :b2, after a2, 15d
    section 切り替え
    リハーサル              :c1, after b1, 7d
    本番の切り替え          :milestone, crit, m1, 2026-12-01, 0d
```

## Rendering
fig ロードマップ（sebas の問いのみ） → Mermaid `gantt`

## Common Mistakes
- 期間に根拠の無い日数を置く。見積もりの出所を本文に書き、未確定なら幅（最短〜最長）を文章で添える
- 全作業を `crit` や赤で強調する。遅れると期限に響く作業 1〜2 個に絞る（`crit` を付けた作業を本文でも名指しする）
- 依存を矢印で描けると思う。Mermaid の `after` は開始位置を決めるだけで、依存の線は描かれない。依存が主張なら本文に書く
- 作業が 15 個を超える。段階ごとの図に分けるか、大きな作業の単位にまとめる
- 平日・休日の扱いを決めず日数を並べる。休日を除く時は `excludes` を指定するか、日数が暦日であると書く
- 日付が未確定の作業の位置を、確定したものと同じ見た目で置く。未確定は本文に書き、図から外す

## 根拠
- Gantt chart（目的と批判。想定を平坦化する、依存線が混雑する）: https://en.wikipedia.org/wiki/Gantt_chart
- Aha! ロードマップとガントの違い（ベンダー記事）: https://www.aha.io/blog/product-roadmaps-vs-gantt-charts
- Mermaid の図種と構文（gantt）: https://mermaid.js.org/intro/syntax-reference.html
