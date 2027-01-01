# box-plot

## Suitable For
- 経営・業務報告: 拠点・チーム・商品ごとの対応時間や金額の、中央値・ばらつき・外れ値を並べて見せる
- 企画・提案・意思決定: 案ごと（プラン別・施策別）の効果のばらつきを見せ、平均だけで選ばないようにする
- ソフトウェア・システム設計: 環境・バージョン別の応答時間やビルド時間の分布の違いを見せる

## Unsuitable For
- 群が 1 つだけ → `histogram`
- 群が 9 以上 → 群を絞るか、小さな図に分ける
- 群ごとの個数が 5 未満 → 点をそのまま並べる、または表
- 平均や合計の大小を見せる → `bar-comparison`
- 読み手が箱ひげ図を読み慣れていない → 中央値と範囲を言葉で添える、または点を並べる

## Input Requirements
- 群 2〜8 個。各群の個々の値（1 件 1 値。群ごとに数件以上、目安は 10 件以上）
- 全群で同じ単位・同じ定義の値
- 箱・ひげ・外れ値の定義（四分位範囲、ひげの長さの決め方）を読み手に言えること

## Selection Criteria
- 論点が「群ごとの中央値・ばらつき・外れ値の違い」
- 平均の差だけでは伝わらない（ばらつきや遅い裾が論点）

## Alternatives
- 紛らわしい組: なし（selection-guide に該当する組が無い）
- 組の外: `histogram` — 群が 1 つで、分布の形（山の数・裾）を見せる時
- 組の外: `scatter-plot` — 群でなく、2 つの量の関係を見せる時

## Examples

### 経営・業務報告: 拠点別の問い合わせ初回応答時間を比べる
- 元の情報: 4 拠点（東京・大阪・福岡・札幌）の問い合わせ各 15 件の初回応答時間（時間）。中央値は東京 4.2、大阪 4.4、福岡 4.8、札幌 6.3
- 主張（見出し）: 福岡は中央値が東京・大阪と近いが、遅い案件のばらつきが大きい

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt
import statistics as st

# 拠点別の問い合わせ初回応答時間（時間）。1 件 1 値
data = {
    "東京": [3.1, 3.4, 3.6, 3.8, 3.9, 4.0, 4.1, 4.2, 4.3, 4.4, 4.5, 4.7, 4.9, 5.1, 5.4],
    "大阪": [3.3, 3.6, 3.8, 4.0, 4.1, 4.2, 4.3, 4.4, 4.5, 4.6, 4.8, 5.0, 5.2, 5.5, 5.9],
    "福岡": [1.5, 2.2, 2.8, 3.2, 3.6, 4.0, 4.3, 4.8, 5.5, 6.3, 7.4, 8.8, 10.5, 13.5, 22.0],
    "札幌": [4.6, 5.0, 5.3, 5.6, 5.8, 6.0, 6.1, 6.3, 6.5, 6.7, 6.9, 7.2, 7.5, 7.9, 8.4],
}
names = list(data)
for n in names:
    print(n, "中央値", st.median(data[n]))

fig, ax = plt.subplots(figsize=(8, 4.4))
bp = ax.boxplot([data[n] for n in names], tick_labels=names, widths=0.5,
                showfliers=False, patch_artist=True,
                medianprops=dict(color="black", linewidth=2),
                whiskerprops=dict(color="#707070"), capprops=dict(color="#707070"))
for patch, n in zip(bp["boxes"], names):
    patch.set_facecolor("#e8b4ad" if n == "福岡" else "#e2e2e2")  # 伝えたい群だけ色を付ける
    patch.set_edgecolor("#707070")
for i, n in enumerate(names, start=1):  # 外れ値を隠さないよう、個々の値も重ねる
    xs = [i + ((k * 7) % 5 - 2) * 0.05 for k in range(len(data[n]))]
    ax.scatter(xs, data[n], s=14, color="#c0392b" if n == "福岡" else "#707070", zorder=3)
ax.annotate("22 時間かかった案件が 1 件", xy=(3.04, 22.0), xytext=(3.4, 19),
            fontsize=11, color="#c0392b", arrowprops=dict(arrowstyle="->", color="#c0392b"))
ax.set_ylim(0, 24)
ax.set_ylabel("初回応答までの時間（時間、短いほど良い）")
ax.set_title("福岡は中央値が東京・大阪と近いが、遅い案件のばらつきが大きい",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("box-plot-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（`boxplot` に個々の点を重ねる。点を重ねるので `showfliers=False`）。Mermaid には対応する図種が無い

## Common Mistakes
- 箱ひげ図に個々の点を重ねず、件数の少なさや偏りを隠す。群の件数が少ないなら点を必ず重ねる
- ひげと外れ値の定義を書かず、読み手が「最大・最小」と思い込む。定義を凡例か注記に書く
- 群が多すぎて、どの箱が主張か分からない。伝えたい群だけ色を付け、ほかは灰色にする
- 平均の線と中央値の線を混同する。何を線にしたかを書く
- 群の並びが入力順で、比較しにくい。中央値の順か、意味のある順に並べる
- 軸ラベルに単位と良し悪しの向きが無い。「（時間、短いほど良い）」のように書く

## 根拠
- Few "Selecting the Right Graph"（frequency distribution の関係）: https://www.perceptualedge.com/articles/ie/the_right_graph.pdf
- FT Visual Vocabulary（Distribution の分類）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
- Vega-Lite（箱ひげを複合マークとして持つ）: https://vega.github.io/vega-lite/docs/mark.html
