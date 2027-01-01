# uncertainty-range

## Suitable For
- 企画・提案・意思決定: 工数・費用・期間の見積もりが未確定の時に、項目ごとの下限・見込み・上限と、幅の理由を見せる
- 経営・業務報告: 売上・需要の予測が幅を持つことを、見込みだけの 1 点で言い切らずに見せる
- ソフトウェア・システム設計: 開発・移行・性能の見積もりで、リスクの大きい項目（上限が大きい項目）を先に示す

## Unsuitable For
- 値が確定している → `bar-comparison`
- 実測した個々の値のばらつきを見せる → `box-plot`（見積もりの幅でなく、測った分布）
- 日程の期間・重なりを見せる → `gantt`
- 下限・上限の根拠が無い（幅を勘で書くだけ） → 図にせず、見積もりの前提を文章で書く

## Input Requirements
- 項目ごとに、下限・見込み・上限の 3 値（同じ単位）
- 幅の根拠（なぜ下限と上限が離れているか）を項目ごとに 1 行。無い項目は幅の理由が不明と書く
- 下限・上限が何を意味するか（目安として、ほぼ確実に収まる範囲か、最良・最悪の場合か）

## Selection Criteria
- 論点が「見込みはいくつで、どの項目の不確実性が大きいか」
- 読み手の判断（予算の確保、契約の条件、前提の確認）が幅に依存する

## Alternatives
- 紛らわしい組: なし（selection-guide に該当する組が無い）
- 組の外: `bar-comparison` — 値が確定していて、幅が論点でない時
- 組の外: `risk-matrix` — 数値の幅でなく、リスクの重さを等級で見せる時

## Examples

### 企画・提案・意思決定: 開発案件の工数見積もりの幅を見せる
- 元の情報: 5 項目の工数（人日、下限 / 見込み / 上限）。要件定義 8/10/15、基盤設計 12/15/25、開発 40/55/90、結合テスト 15/20/40、移行 10/20/50。見込みの合計は 120 人日。幅の理由は項目ごとに 1 行
- 主張（見出し）: 見込みは合計 120 人日。移行は上限が見込みの 2.5 倍（50 人日）まで膨らむ

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 工数の見積もり（人日）: (項目, 下限, 見込み, 上限, 幅の根拠)
items = [("要件定義", 8, 10, 15, "要件は合意済み"),
         ("基盤設計", 12, 15, 25, "クラウドの構成が未決"),
         ("開発", 40, 55, 90, "画面数が 30〜60 で未確定"),
         ("結合テスト", 15, 20, 40, "外部システムの試験環境が未手配"),
         ("移行", 10, 20, 50, "移行元データの状態が未調査")]
wide = max(items, key=lambda r: r[3] / r[2])[0]  # 見込みに対する上限の比が最大の項目だけ強調する
total = sum(r[2] for r in items)

fig, ax = plt.subplots(figsize=(9, 3.8))
for i, (name, lo, mid, hi, why) in enumerate(items):
    hot = name == wide
    color = "#c0392b" if hot else "#808080"
    ax.plot([lo, hi], [i, i], color=color, linewidth=6, alpha=0.35, solid_capstyle="butt")
    ax.plot(mid, i, "o", color=color, markersize=9)
    ax.text(lo - 1.5, i, f"{lo}", ha="right", va="center", fontsize=10)
    ax.text(hi + 1.5, i, f"{hi}", ha="left", va="center", fontsize=10)
    ax.text(mid, i - 0.2, f"{mid}", ha="center", va="bottom", fontsize=11, color=color)
    ax.text(103, i, why, va="center", fontsize=10, color=color)  # 幅の根拠
ax.set_yticks(range(len(items)))
ax.set_yticklabels([r[0] for r in items], fontsize=12)
ax.invert_yaxis()
ax.set_xlim(0, 100)
ax.set_ylim(len(items) - 0.4, -0.7)
ax.set_xlabel("工数（人日、丸が見込み、帯が下限〜上限）")
ax.set_title(f"見込みは合計 {total} 人日。移行は上限が見込みの 2.5 倍（50 人日）まで膨らむ",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("uncertainty-range-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（下限〜上限を帯、見込みを丸で描き、幅の根拠を右に書く）。Mermaid には対応する図種が無い

## Common Mistakes
- 見込みの 1 点だけを描き、幅を落とす。幅が無いなら、この図にしない
- 幅に根拠を付けず、読み手が数字の意味を判断できない。項目ごとに幅の理由を 1 行書く
- 項目の上限を足して「合計の上限」と書く。全項目が同時に上振れすることは少ないので、足した値を合計の幅として出さない（出すなら「全項目が上限だった場合」と明記する）
- 下限・上限の意味（最良・最悪か、ほぼ確実に収まる範囲か）を書かない
- 全項目を同じ色で並べ、どの幅が判断に効くか分からない。主張に関わる項目だけ色を付ける
- 幅の大きさを絶対値だけで比べる。見込みに対する割合（上限 ÷ 見込み）も見る

## 根拠
- FT Visual Vocabulary（図種を伝えたい関係から選ぶ考え方）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
