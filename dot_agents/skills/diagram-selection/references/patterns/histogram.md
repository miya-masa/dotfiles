# histogram

## Suitable For
- 経営・業務報告: 受注額・対応時間・年齢などの 1 つの量が、どの範囲に集中し、どこに裾があるかを見せる
- 企画・提案・意思決定: 利用者の使用量の分布から、料金区分やしきい値を決める根拠を見せる
- ソフトウェア・システム設計: 応答時間・ファイルサイズ・キューの待ち時間の分布と、遅い裾を見せる

## Unsuitable For
- 離散カテゴリごとの値を比べる → `bar-comparison`
- 複数の群の分布を比べる → `box-plot`（群が 2〜8）
- 2 つの量の関係を見せる → `scatter-plot`
- 値が 20 個未満で、個々の値が重要 → 表か、点を並べた図

## Input Requirements
- 個々の値（1 件 1 値）か、区間ごとの件数
- 値が連続量で、区間の幅と範囲が決められること（範囲外の値の扱いを書く）
- 件数が十分あること（目安として数十件以上。少ないと形が区間の幅で変わる）

## Selection Criteria
- 論点が「値の集中する範囲・ばらつき・裾の長さ」
- 1 つの量の分布で、群の比較が主でない

## Alternatives
- 紛らわしい組: なし（selection-guide に該当する組が無い）
- 組の外: `box-plot` — 群ごとの分布の違い（中央値・ばらつき・外れ値）を比べる時
- 組の外: `bar-comparison` — 横軸が連続量でなくカテゴリの時

## Examples

### ソフトウェア・システム設計: API の応答時間の分布を見せる
- 元の情報: ある API の応答時間を 100 ms 刻みで数えた件数（0〜2000 ms、約 2,600 件）。1 秒以上は 104 件
- 主張（見出し）: リクエストの 8 割は 600 ms 未満だが、1 秒以上かかる遅いリクエストが約 4% ある

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# API の応答時間を 100 ms 刻みで数えた件数（0〜2000 ms、約 2,600 件）
counts = [150, 520, 610, 430, 280, 190, 130, 90, 60, 45,
          30, 22, 15, 12, 8, 6, 4, 3, 2, 2]
width = 100
edges = [i * width for i in range(len(counts))]
total = sum(counts)
slow = sum(c for e, c in zip(edges, counts) if e >= 1000)  # 1 秒以上
print(f"全 {total} 件、1 秒以上 {slow} 件 = {slow / total:.1%}")

fig, ax = plt.subplots(figsize=(8, 4))
colors = ["#c0392b" if e >= 1000 else "#b8b8b8" for e in edges]  # 遅い裾だけに色を付ける
ax.bar(edges, counts, width=width, align="edge", color=colors, edgecolor="white")
ax.axvline(1000, color="#555555", linestyle="--", linewidth=1)
ax.text(1040, max(counts) * 0.55, f"1 秒以上\n{slow} 件（{slow / total:.0%}）",
        fontsize=11, color="#c0392b", va="center")
ax.set_xlim(0, 2000)
ax.set_xlabel("応答時間（ms、短いほど良い）。100 ms ごとの区間")
ax.set_ylabel("リクエスト件数（件）")
ax.set_title("リクエストの 8 割は 600 ms 未満だが、1 秒以上かかる遅いリクエストが約 4% ある",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("histogram-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
fig 分布（sebas の問いのみ） → matplotlib（棒を隙間なく並べ、区間の幅をそろえる） → Mermaid `xychart-beta` の `bar`（区間ごとの件数が既にある時。区間は文字のラベルになり、棒に値は付かない。日本語のラベルは `"` で囲む）

## Common Mistakes
- 区間の幅をそろえず件数をそのまま棒にする。幅をそろえるか密度で描き、幅を 1 通りしか試さずに形を断定しない
- 棒を離してカテゴリの棒グラフに見せる。連続量なので棒は隙間なく並べる
- 縦軸を 0 から始めない、または平均値だけで分布の裾を隠す。平均・中央値を書くなら裾も見せる
- 外れ値のために横軸の範囲を広げすぎ、本体が潰れる。範囲を切るなら、切った値の件数を注記する
- 少ない件数（数十件未満）でヒストグラムを描き、偶然の山を傾向として語る。点を並べるか表にする

## 根拠
- Few "Selecting the Right Graph"（frequency distribution の関係）: https://www.perceptualedge.com/articles/ie/the_right_graph.pdf
- Data Visualisation Catalogue（棒は離散カテゴリ、連続区間の頻度は histogram）: https://datavizcatalogue.com/methods/bar_chart.html
- FT Visual Vocabulary（Distribution の分類）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
- Mermaid xychart: https://mermaid.js.org/syntax/xyChart.html
