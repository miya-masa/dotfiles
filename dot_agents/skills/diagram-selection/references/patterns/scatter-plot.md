# scatter-plot

## Suitable For
- 経営・業務報告: 営業の訪問件数と受注件数、広告費と新規獲得数など、測った 2 つの量の関係と外れ値を見せる
- 企画・提案・意思決定: 規模と費用、機能数と開発期間など、2 つの量の釣り合いから外れる案を見せる
- ソフトウェア・システム設計: 入力サイズと処理時間、同時接続数とメモリ使用量の関係と、外れた点を見せる

## Unsuitable For
- 片方の軸が時間 → `line-trend`
- 軸が測った値でなく相対評価（高・中・低） → `two-by-two`
- 点が 8 個未満で、個々の値を読ませたい → 表
- 影響 × 起こりやすさの等級でリスクを置く → `risk-matrix`
- 相関から因果を主張する → 図にしない（因果は別の根拠を文章で添える）

## Input Requirements
- 点（担当者・店舗・モジュールなどの 1 件）ごとに、測った 2 つの量
- 両軸が量的で、単位と定義が分かる。点の数は目安として 10 以上
- 外れ値や群を強調する時は、その点が何かを示す名前または群の定義

## Selection Criteria
- 論点が「2 つの量が比例・反比例するか、外れた点があるか、群に分かれるか」
- 両軸が測った量（相対評価の位置でない）

## Alternatives
- 紛らわしい組: selection-guide の「散布図 / 2 軸マトリクス / リスクマトリクス」
- 組の外: `line-trend` — 横軸が時間などの連続した順序で、傾向を線で読ませる時

## Examples

### 経営・業務報告: 営業担当の訪問件数と受注件数の関係を見せる
- 元の情報: 営業担当 17 人の月間の訪問件数（20〜70 件）と受注件数（3〜15 件）。16 人は訪問が多いほど受注が増え、1 人（担当 M）だけ訪問 22 件で受注 13 件
- 主張（見出し）: 訪問が多いほど受注は増えるが、訪問が少なくても受注の多い担当が 1 人いる

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 営業担当 17 人の月間の訪問件数と受注件数: (担当, 訪問, 受注)
reps = [("A", 20, 3), ("B", 25, 4), ("C", 28, 5), ("D", 32, 5), ("E", 35, 7), ("F", 38, 6),
        ("G", 40, 8), ("H", 44, 9), ("I", 48, 9), ("J", 50, 11), ("K", 53, 10), ("L", 57, 12),
        ("N", 60, 13), ("O", 63, 12), ("P", 66, 14), ("Q", 70, 15), ("M", 22, 13)]
focus = "M"

fig, ax = plt.subplots(figsize=(8, 4.4))
for name, x, y in reps:
    hot = name == focus
    ax.scatter(x, y, s=70 if hot else 45, color="#c0392b" if hot else "#808080", zorder=3)
x, y = [r[1] for r in reps if r[0] == focus][0], [r[2] for r in reps if r[0] == focus][0]
ax.annotate(f"担当 {focus}: 訪問 {x} 件で受注 {y} 件", xy=(x, y), xytext=(x + 6, y + 1.6),
            fontsize=11, color="#c0392b", arrowprops=dict(arrowstyle="->", color="#c0392b"))
ax.set_xlim(0, 80)
ax.set_ylim(0, 18)
ax.set_xlabel("月間の訪問件数（件）")
ax.set_ylabel("月間の受注件数（件、多いほど良い）")
ax.set_title("訪問が多いほど受注は増えるが、訪問が少なくても受注の多い担当が 1 人いる",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("scatter-plot-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
fig 散布（sebas の問いのみ） → matplotlib（点の数が多い時は透明度を付ける）。Mermaid の `xychart-beta` は棒と折れ線だけで、散布図は描けない

## Common Mistakes
- 相関を因果として見出しに書く。見出しは「関係がある」までにし、因果は根拠を別に添える
- 点が少ない（10 未満）のに傾向線を引く。傾向線は点が十分あり、読み手に見せたい時だけ、定義（直線の当てはめ）を書く
- 軸を途中から始めて、関係の強さを大きく見せる。0 から始められない時は軸が途中から始まることを書く
- 全部の点に色・形を付ける。外れ値や群など、主張に関わる点だけ色を付け、ほかは灰色にする
- 軸ラベルに単位と、良し悪しの向きが無い。「（件、多いほど良い）」のように書く
- 点が重なって数が読めない。透明度を付けるか、点を小さくする。名前を付けるのは主張の点だけにする

## 根拠
- Data Visualisation Catalogue（散布図。相関は因果ではない）: https://datavizcatalogue.com/methods/scatterplot.html
- Few "Selecting the Right Graph"（correlation は点で表す）: https://www.perceptualedge.com/articles/ie/the_right_graph.pdf
- FT Visual Vocabulary（散布図と因果の注意）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
- Data to Viz（バブルは面積で符号化）: https://www.data-to-viz.com/caveats.html
- Mermaid xychart（棒と折れ線のみ）: https://mermaid.js.org/syntax/xyChart.html
