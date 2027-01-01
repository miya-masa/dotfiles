# diverging-bar

## Suitable For
- 経営・業務報告: 部門・商品ごとの売上や費用が、予算・目標・前年からどれだけ上下したかを見せる
- 企画・提案・意思決定: 案ごとの見込みが基準案（現行）からどれだけ良く・悪くなるかを見せる
- ソフトウェア・システム設計: 指標ごとの測定値が目標値（SLO など）を上回るか下回るかを見せる

## Unsuitable For
- 基準が無く、実績そのものの大小を見せる → `bar-comparison`
- 差を要因に分解し、始点から終点までの経緯を見せる → `waterfall`
- 時間の経過に伴う差の変化を見せる → `line-trend`（差を 1 本の線にする）
- 差の正確な値を引かせる → 表（実績・基準・差の 3 列）

## Input Requirements
- 項目ごとの実績と基準値（差だけでなく、何を基準にしたかの定義）
- 差の向きの意味（プラスが良いのか悪いのか）。費用のように大きいほど悪い指標は、向きを明示する
- 全項目が同じ単位（金額なら百万円、割合ならポイント）

## Selection Criteria
- 読み手の問いが「基準に対してどこが外れているか」で、実績の絶対値は主役でない
- 基準値が項目ごとに違い、実績の棒を並べても上下が読み取れない

## Alternatives
- 紛らわしい組: なし（selection-guide に該当する組が無い）
- 組の外: `bar-comparison` — 基準が無い・実績の大小が主役の時
- 組の外: `waterfall` — 差の内訳（要因ごとの増減）を見せたい時

## Examples

### 経営・業務報告: 部門別の売上の予算差を見せる
- 元の情報: 2025 年 7〜9 月の 6 部門の売上実績と予算（百万円）。東日本 520/500、西日本 380/450、中部 300/290、海外 210/240、オンライン 260/220、法人 410/400
- 主張（見出し）: 西日本の売上が予算を 70 百万円下回り、最大の下振れになった

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 部門別の 7〜9 月の売上（百万円）: (部門, 実績, 予算)
rows = [("東日本", 520, 500), ("西日本", 380, 450), ("中部", 300, 290),
        ("海外", 210, 240), ("オンライン", 260, 220), ("法人", 410, 400)]
diff = sorted(((n, a - b) for n, a, b in rows), key=lambda r: r[1])  # 下振れが下に来る

fig, ax = plt.subplots(figsize=(8, 3.8))
names = [d[0] for d in diff]
vals = [d[1] for d in diff]
# 強調するのは最大の下振れだけ。ほかの下振れ・上振れは灰色の濃淡で分ける
colors = ["#c0392b" if v == min(vals) else ("#8c8c8c" if v < 0 else "#d0d0d0") for v in vals]
ax.barh(names, vals, color=colors, height=0.65)
for y, v in enumerate(vals):
    ax.text(v + (3 if v >= 0 else -3), y, f"{v:+d}".replace("-", "−"), va="center",
            ha="left" if v >= 0 else "right", fontsize=11)
ax.axvline(0, color="black", linewidth=1)  # 基準線（予算）
ax.set_ylim(-0.6, len(names) + 0.1)
ax.text(1.5, len(names) - 0.45, "← 予算", ha="left", va="bottom", fontsize=10)
ax.set_xlim(-95, 70)
ax.set_title("西日本の売上が予算を 70 百万円下回り、最大の下振れになった",
             loc="left", fontsize=14, fontweight="bold", pad=12)
ax.set_xlabel("予算との差（百万円。右が予算超過、左が予算未達）")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("diverging-bar-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（0 を通る基準線を引き、差の降順または昇順に並べる）。Mermaid の `xychart-beta` は棒が基準線の上下に分かれず、差を色分けできないので使わない

## Common Mistakes
- 実績の値のまま棒にして、基準との差を読み手の暗算にする。差（実績 − 基準）を計算して描く
- 基準線（0）を引かず、「予算」などの基準が何かを書かない。線の脇に基準の名前を置く
- 軸ラベルに向きが無い。「右が予算超過、左が予算未達」のように、どちらが良いかではなく何の差かを書く
- 上振れを緑、下振れを赤にして全部の棒に色を付ける。強調は主張に関わる棒だけにする（赤緑は色覚で区別しにくい）
- 費用の差を売上と同じ向きで描き、上振れが良いのか悪いのか読み違えさせる。指標ごとに向きを明記する
- 基準が項目ごとに違うのに、差の絶対値だけを比べて規模の違いを無視する。必要なら差の割合（%）を併記する

## 根拠
- Few "Selecting the Right Graph"（Deviation は基準からの差の関係）: https://www.perceptualedge.com/articles/ie/the_right_graph.pdf
- FT Visual Vocabulary（Deviation の分類）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
- Data to Viz（棒は 0 始まり）: https://www.data-to-viz.com/caveat/cut_y_axis.html
