# stacked-bar

## Suitable For
- 経営・業務報告: 売上・コストが何で構成されるかを 1 本の帯で見せる、または四半期ごとの構成の変化を見せる
- 企画・提案・意思決定: 費用や工数の内訳のうち、どの区分が大きいかを見せる
- ソフトウェア・システム設計: リクエストやエラーの種類別の割合、期間ごとの構成の変化を見せる

## Unsuitable For
- 内訳の項目どうしを正確に比べる → `bar-comparison`（降順の棒）
- 始点から増減を経て終点になる経緯 → `waterfall`
- 区分が 7 以上、または各区分の時間変化を個別に読ませる → `line-trend`（区分ごとの線）か表
- 円グラフ・ドーナツで代える。角度は読みにくいので、割合は 1 本の帯にする

## Input Requirements
- 区分 2〜6 個。区分は互いに重ならず、足すと意味のある合計になる
- 区分ごとの値（割合にする時は、合計が 100% になること）
- 複数の本にする時は、全部の本で同じ区分・同じ並び・同じ単位

## Selection Criteria
- 論点が「全体の何割か」（1 本）、または「構成が時間でどう変わったか」（複数本）
- 合計も同時に見せる意味がある（合計が無意味なら棒にする）

## Alternatives
- 紛らわしい組: selection-guide の「棒グラフ / 積み上げ帯 / ウォーターフォール」
- 組の外: `line-trend` — 区分が少なく、区分ごとの値の変化を読ませたい時（積み上げは最下段以外の基線が揃わない）

## Examples

### 経営・業務報告: 運用コストの内訳を 1 本の帯で見せる
- 元の情報: 年間の運用コスト 100 百万円の内訳。人件費 62、クラウド費用 21、ライセンス 11、その他 6
- 主張（見出し）: 運用コストの 6 割は人件費で、クラウド費用は 2 割

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 年間運用コスト 1 本の内訳（百万円）。合計 = 全体
parts = [("人件費", 62), ("クラウド費用", 21), ("ライセンス", 11), ("その他", 6)]
total = sum(v for _, v in parts)
colors = ["#c0392b", "#a8a8a8", "#c4c4c4", "#dcdcdc"]  # 主張に関わる区分だけ色を付ける

fig, ax = plt.subplots(figsize=(8, 1.9))
left = 0
for (name, v), c in zip(parts, colors):
    ax.barh(0, v, left=left, color=c, edgecolor="white", height=0.5)
    label = f"{name}\n{v / total:.0%}"
    if v / total >= 0.15:  # 幅が足りない区分は、帯の外（上下）にラベルを出す
        ax.text(left + v / 2, 0, label, ha="center", va="center", fontsize=11,
                color="white" if c == "#c0392b" else "#222222")
    else:
        up = name == "ライセンス"
        ax.text(left + v / 2 if up else total, 0.3 if up else -0.3, label.replace("\n", " "),
                ha="center" if up else "right", va="bottom" if up else "top", fontsize=11, color="#222222")
    left += v
ax.set_xlim(0, total)
ax.set_ylim(-0.8, 0.6)
ax.axis("off")
ax.set_title("運用コストの 6 割は人件費で、クラウド費用は 2 割", loc="left",
             fontsize=14, fontweight="bold")
ax.text(0, -0.75, f"年間運用コストの内訳（合計 {total} 百万円 = 100%）", fontsize=10, color="#555555")
fig.savefig("stacked-bar-1.png", dpi=200, bbox_inches="tight")
```

### 経営・業務報告: 売上の構成が四半期でどう変わったかを見せる
- 元の情報: 4 四半期の売上（百万円）をサブスクリプション・保守・スポットに分けた値。サブスクリプションが 120 から 190、保守はほぼ横ばい、スポットは 60 から 45
- 主張（見出し）: 売上の伸びは、サブスクリプションの増加が支えている

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

quarters = ["第 1 四半期", "第 2 四半期", "第 3 四半期", "第 4 四半期"]
# 売上（百万円）。基線がそろう最下段に、伝えたい区分（サブスクリプション）を置く
series = [("サブスクリプション", [120, 140, 165, 190], "#c0392b"),
          ("保守", [80, 80, 82, 80], "#a8a8a8"),
          ("スポット", [60, 55, 50, 45], "#d4d4d4")]

fig, ax = plt.subplots(figsize=(8, 4.2))
bottom = [0] * len(quarters)
for name, vals, color in series:
    ax.bar(quarters, vals, bottom=bottom, color=color, edgecolor="white", width=0.55, label=name)
    for i, v in enumerate(vals):
        ax.text(i, bottom[i] + v / 2, str(v), ha="center", va="center", fontsize=11,
                color="white" if color == "#c0392b" else "#222222")
    bottom = [b + v for b, v in zip(bottom, vals)]
for i, t in enumerate(bottom):
    ax.text(i, t + 6, f"計 {t}", ha="center", fontsize=11, fontweight="bold")  # 合計
ax.legend(loc="upper left", frameon=False, ncol=3, bbox_to_anchor=(0, 1.0))
ax.set_ylim(0, 380)
ax.set_ylabel("売上（百万円、多いほど良い）")
ax.set_title("売上の伸びは、サブスクリプションの増加が支えている",
             loc="left", fontsize=14, fontweight="bold", pad=12)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("stacked-bar-2.png", dpi=200, bbox_inches="tight")
```

## Rendering
fig 内訳（sebas の問いのみ） → matplotlib（1 本は横の帯、複数本は縦の積み上げ）（元データが無い時は図にせず、元の情報の数字を表か文章に書く）

## Common Mistakes
- 円グラフ・ドーナツにする。割合は 1 本の帯にし、区分は大きい順に左から並べる
- 区分が 7 以上で、色と凡例の往復が必要になる。小さい区分は「その他」にまとめる
- 伝えたい区分が最下段でなく、積み上げの途中にある。基線が揃うのは最下段だけなので、伝えたい区分を最下段に置く
- 全区分を別の色にする。主張に関わる区分だけ色を付け、ほかは灰色の濃淡にする
- 凡例を図の外に置く、または狭い区分のラベルを帯に詰めて重ねる。ラベルは区分に直接書き、狭い区分は帯の外に出す
- 構成比（100%）の図で、合計の大きさを見せず、割合だけで規模を誤解させる。合計も併記する

## 根拠
- Few "Communicating Numbers"（part-to-whole の基本は棒、全体も見せる時だけ積み上げ）: https://www.perceptualedge.com/articles/Whitepapers/Communicating_Numbers.pdf
- Data Visualisation Catalogue（積み上げ棒）: https://datavizcatalogue.com/methods/stacked_bar_graph.html
- Data to Viz（積み上げは個別の値を読むのに向かない）: https://www.data-to-viz.com/caveat/stacking.html
- Data to Viz（円グラフの注意と棒による代替）: https://www.data-to-viz.com/caveat/pie.html
- Abela Chart Chooser（構成の時間変化）: https://jsoma.github.io/data-studio-2024/assets/chart-chooser-2020.pdf
