# slope-chart

## Suitable For
- 経営・業務報告: 2 つの時点（前年と今年、施策の前と後）で、項目ごとの値と順位がどう変わったかを見せる
- 企画・提案・意思決定: 顧客調査の 2 回分の結果など、項目ごとの上がった・下がった・入れ替わったを見せる
- ソフトウェア・システム設計: リリース前後の指標を機能・サービスごとに見せる（項目が 6〜10 程度）

## Unsuitable For
- 3 時点以上 → `line-trend`
- 項目が 15 を超える、または各項目の値の大小だけ見せる → `bar-comparison`
- 基準値に対する差を見せる → `diverging-bar`
- 全体の構成が変わる様子 → `stacked-bar`

## Input Requirements
- 項目ごとに 2 時点の値（同じ定義・同じ単位。2 時点で定義が違う値は比べない）
- 項目 3〜10 個。項目の値が近いと左右のラベルが重なるので、重なる場合は項目を絞る
- 2 時点の意味（いつといつか、何の前後か）

## Selection Criteria
- 論点が「2 時点の間での変化の向きと大きさ、順位の入れ替わり」
- 項目ごとの変化の差を一覧で見比べさせたい

## Alternatives
- 紛らわしい組: selection-guide の「折れ線 / 期間ごとの棒 / 2 時点比較」
- 組の外: `diverging-bar` — 比べる相手が時点でなく、目標などの基準値の時

## Examples

### 企画・提案・意思決定: 顧客満足度調査の 2 回分を比べる
- 元の情報: 6 項目の満足度（5 点満点）の 2024 年と 2025 年の値。サポート対応 3.6 から 4.5、価格 3.9 から 3.3、ほか 4 項目は 0 から 0.2 の変化
- 主張（見出し）: サポート対応の満足度が 6 位から 1 位に上がった

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 顧客満足度（5 点満点）: 項目 -> (2024 年, 2025 年)
scores = {"信頼性": (4.4, 4.4), "使いやすさ": (4.1, 4.3), "機能の充実": (4.0, 4.1),
          "価格": (3.9, 3.3), "導入のしやすさ": (3.8, 3.9), "サポート対応": (3.6, 4.5)}
focus = "サポート対応"

fig, ax = plt.subplots(figsize=(7, 4.6))
for name, (a, b) in scores.items():
    hot = name == focus
    color = "#c0392b" if hot else "#a0a0a0"
    ax.plot([0, 1], [a, b], color=color, linewidth=3 if hot else 1.6, marker="o")
    weight = "bold" if hot else "normal"
    ax.text(-0.04, a, f"{name}  {a:.1f}", ha="right", va="center", color=color,
            fontsize=11, fontweight=weight)
    ax.text(1.04, b, f"{b:.1f}  {name}", ha="left", va="center", color=color,
            fontsize=11, fontweight=weight)
ax.set_xlim(-0.6, 1.6)
ax.set_xticks([0, 1])
ax.set_xticklabels(["2024 年", "2025 年"], fontsize=12)
ax.xaxis.tick_top()
ax.set_yticks([])
for s in ("top", "right", "left", "bottom"):
    ax.spines[s].set_visible(False)
ax.tick_params(length=0)
ax.set_title("サポート対応の満足度が 6 位から 1 位に上がった",
             loc="left", fontsize=14, fontweight="bold", pad=28)
ax.text(-0.6, 3.15, "満足度（5 点満点、高いほど良い）", fontsize=10, color="#555555")
fig.savefig("slope-chart-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（左右の端に項目名と値を直接書く）。Mermaid には対応する図種が無い

## Common Mistakes
- 左右の端に項目名と値を書かず、凡例を別に置く。線の両端に直接書く
- 全部の線に色を付け、どれが主張か分からなくする。主張に関わる線だけ色を付け、太くする
- 時点が 3 つ以上あるのに、中間を省いて 2 時点の線にする。途中で動いたなら `line-trend` にする
- 2 時点で定義や母数が違う値を並べる。定義が違うなら注記するか、比べない
- 値の近い項目のラベルを重ねたまま出す。ラベルの間隔を調整するか、項目を絞る
- 縦軸を省いて、線の傾きだけで変化の大きさを語る。傾きは軸の範囲で変わるので、値を両端に書いて変化量を読ませる

## 根拠
- FT Visual Vocabulary（Change over Time の分類）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
