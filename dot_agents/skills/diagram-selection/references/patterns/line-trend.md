# line-trend

## Suitable For
- 経営・業務報告: 月次の新規契約数・売上・解約率の増減と、前年との交差を見せる
- 企画・提案・意思決定: 施策の前後で指標がどう動いたか、目標に届く時期を見せる
- ソフトウェア・システム設計: 並列度やデータ量を増やした時の処理性能の頭打ち、時間に沿った遅延・使用率の推移を見せる

## Unsuitable For
- 期間が 5〜7 以下で個々の期間の値を読ませる → `bar-comparison`（横軸を期間にした縦棒）
- 2 時点だけの比較 → `slope-chart`
- 構成比の時間変化 → `stacked-bar`
- 系列が 5 本以上 → 小さな図に分ける（1 枚に 3〜4 本まで）か、表にする

## Input Requirements
- 連続した期間（時間・並列度・データ量など、順序のある軸）が 6 以上
- 系列 1〜4 本。全系列が同じ単位で、同じ期間の値がそろっている
- 欠測がある期間は、欠測であることが分かること（0 として線をつなげない）

## Selection Criteria
- 論点が傾向・頭打ち・変曲点・系列の交差
- 軸の並びが時間などの連続した順序で、点と点の間をつなげて読ませてよい

## Alternatives
- 紛らわしい組: selection-guide の「折れ線 / 期間ごとの棒 / 2 時点比較」
- 組の外: `stacked-bar` — 全体の構成が時間で変わる様子を見せる時

## Examples

### 経営・業務報告: 月次の新規契約数を前年度と比べる
- 元の情報: 4 月〜 3 月の今年度と前年度の新規契約数（件／月）。今年度 49〜88、前年度 48〜70
- 主張（見出し）: 7 月以降、新規契約数は前年度を上回り続けている

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

months = ["4月", "5月", "6月", "7月", "8月", "9月", "10月", "11月", "12月", "1月", "2月", "3月"]
this_year = [49, 52, 51, 56, 58, 63, 68, 72, 75, 79, 83, 88]  # 今年度の新規契約数（件／月）
last_year = [48, 50, 52, 55, 53, 57, 60, 58, 62, 64, 66, 70]  # 前年度

fig, ax = plt.subplots(figsize=(8, 3.8))
x = range(len(months))
ax.plot(x, last_year, color="#a0a0a0", linewidth=2)
ax.plot(x, this_year, color="#c0392b", linewidth=2.5)
# 凡例を使わず、線の右端に系列名と終点の値を直接書く
ax.text(11.2, this_year[-1], f"今年度 {this_year[-1]}", color="#c0392b", va="center", fontsize=11)
ax.text(11.2, last_year[-1], f"前年度 {last_year[-1]}", color="#707070", va="center", fontsize=11)
ax.annotate("7 月に前年度を上回り、\n以後その差が広がる", xy=(3, 56), xytext=(0.2, 78),
            fontsize=11, arrowprops=dict(arrowstyle="->", color="#555555"))
ax.set_xticks(list(x))
ax.set_xticklabels(months)
ax.set_xlim(-0.3, 12.5)
ax.set_ylim(40, 95)
ax.set_ylabel("新規契約数（件／月、多いほど良い）")
ax.set_title("7 月以降、新規契約数は前年度を上回り続けている",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("line-trend-1.png", dpi=200, bbox_inches="tight")
```

### ソフトウェア・システム設計: 並列度とスループットの関係を見せる
- 元の情報: 並列ワーカー数 1・2・4・8・16・32 での 1 秒あたりの処理件数（850 から 5,350）
- 主張（見出し）: 並列度 8 を超えると、スループットはほぼ伸びない

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

workers = [1, 2, 4, 8, 16, 32]                  # 並列ワーカー数
throughput = [850, 1650, 3100, 5200, 5400, 5350]  # 1 秒あたりの処理件数

fig, ax = plt.subplots(figsize=(8, 3.8))
ax.plot(workers, throughput, color="#555555", linewidth=2.5, marker="o")
for w, t in zip(workers, throughput):
    ax.text(w, t + 330, f"{t:,}", ha="center", fontsize=11)
ax.axvspan(8, 32, color="#c0392b", alpha=0.08)  # 頭打ちの範囲だけに色を付ける
ax.text(16, 1500, "ワーカーを 4 倍にしても\n+3% しか増えない", ha="center",
        fontsize=11, color="#c0392b")
ax.set_xscale("log", base=2)
ax.set_xticks(workers)
ax.set_xticklabels([str(w) for w in workers])
ax.set_ylim(0, 6600)
ax.set_xlabel("並列ワーカー数（個）")
ax.set_ylabel("1 秒あたりの処理件数（件、多いほど良い）")
ax.set_title("並列度 8 を超えると、スループットはほぼ伸びない",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("line-trend-2.png", dpi=200, bbox_inches="tight")
```

## Rendering
fig 推移（sebas の問いのみ） → matplotlib（凡例でなく線の端に系列名を書く） → Mermaid `xychart-beta` の `line`（系列が少なく、直接ラベルが要らない時。日本語のラベルは `"` で囲む）

## Common Mistakes
- 期間が少ないのに折れ線にして、傾向があるように見せる。期間が 5〜7 以下なら棒にする
- 系列を 5 本以上重ねて、どの線か分からなくする。伝えたい系列だけ色を付け、ほかは灰色にする
- 凡例を図の外に置いて目で往復させる。線の端に系列名と終点の値を直接書く
- 軸ラベルに向きが無い。「（件／月、多いほど良い）」のように書く
- 2 つの単位を二重軸で重ね、範囲の取り方で交差を作る。単位が違う指標は図を分ける
- 欠測を 0 として線を落とす。欠測の区間は線を切るか、注記する

## 根拠
- Few "Communicating Numbers"（時系列は傾向を見せるなら線、個々の値なら棒）: https://www.perceptualedge.com/articles/Whitepapers/Communicating_Numbers.pdf
- Data Visualisation Catalogue（折れ線グラフ、3〜4 本まで）: https://datavizcatalogue.com/methods/line_graph.html
- Data to Viz（折れ線の軸と二重軸）: https://www.data-to-viz.com/graph/line.html
- Zelazny（期間が 5〜7 以内なら棒、二次情報）: https://www.sellingpower.com/2010/01/13/1932/a-primer-on-charts
- Mermaid xychart: https://mermaid.js.org/syntax/xyChart.html
