# bar-comparison

## Suitable For
- 経営・業務報告: 問い合わせ分類・部門・商品など、項目どうしの件数や金額の大小と順位を見せる
- 企画・提案・意思決定: 構成案ごとの性能など、1 つの指標で案を並べて比べる
- ソフトウェア・システム設計: 負荷試験の構成別スループット、ジョブ別のビルド時間のように、同じ単位の値を項目で並べる
- 期間が 5〜7 以下で、個々の期間の値を見せたい時の縦棒（横軸を期間にする）

## Unsuitable For
- 読み手が正確な値を引く、または項目 × 複数の属性の一覧 → 表（`comparison-table`）
- 連続した期間が多く、傾向・頭打ち・交差を見せる → `line-trend`
- 基準（目標・予算）からの上振れ・下振れ → `diverging-bar`
- 1 つの全体の割合を見せる（円グラフにしない） → `stacked-bar`

## Input Requirements
- 項目 2〜15 個（16 以上なら上位を残して「その他」にまとめるか、表にする）
- 全項目が同じ単位の値 1 系列（単位が混ざるなら指標ごとに分ける）
- 値の定義（何の件数・金額か、期間、集計対象）が分かること

## Selection Criteria
- 問いが「どれが多いか・どの順か」で、値が 1 系列にそろっている
- 項目名が長くても読ませたい（横棒なら項目名を左に置ける）

## Alternatives
- 紛らわしい組: selection-guide の「比較表 / 棒グラフ / レーダーチャート」「棒グラフ / 積み上げ帯 / ウォーターフォール」「折れ線 / 期間ごとの棒 / 2 時点比較」
- 組の外: `diverging-bar` — 比べる相手が項目どうしでなく、基準値の時

## Examples

### 経営・業務報告: 問い合わせの分類別件数を見せる
- 元の情報: 2025 年 7〜9 月の問い合わせ 1,480 件を 8 分類に分けた件数（ログイン 412、請求 358、設定変更 190、機能の使い方 164、解約 121、障害 98、契約更新 77、その他 60）
- 主張（見出し）: 問い合わせの半数はログインと請求の 2 分類が占める

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

labels = ["ログイン", "請求", "設定変更", "機能の使い方", "解約", "障害", "契約更新", "その他"]
counts = [412, 358, 190, 164, 121, 98, 77, 60]  # 2025 年 7〜9 月の件数

order = sorted(range(len(counts)), key=lambda i: counts[i])  # 横棒は下から描くので昇順
names = [labels[i] for i in order]
vals = [counts[i] for i in order]
accent, gray = "#c0392b", "#b8b8b8"
colors = [accent if n in ("ログイン", "請求") else gray for n in names]

fig, ax = plt.subplots(figsize=(8, 4.2))
ax.barh(names, vals, color=colors, height=0.65)
for y, v in enumerate(vals):
    ax.text(v + 6, y, f"{v}", va="center", fontsize=11)  # 値を棒の脇に書く
ax.set_title("問い合わせの半数はログインと請求の 2 分類が占める",
             loc="left", fontsize=14, fontweight="bold")
ax.set_xlabel("問い合わせ件数（2025 年 7〜9 月、件。少ないほど対応の負荷が小さい）")
ax.set_xlim(0, max(vals) * 1.12)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("bar-comparison-1.png", dpi=200, bbox_inches="tight")
```

### ソフトウェア・システム設計: 構成別の負荷試験の結果を見せる
- 元の情報: 1・2・4 台 × CPU 4・8 個の 6 構成で測った 1 秒あたりの処理件数（1,250 から 4,600）
- 主張（見出し）: 処理件数は台数で伸びるが、CPU 数を増やしても伸びない

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 負荷試験の結果（1 秒あたりの処理件数）
rows = [("1 台（CPU 4 個）", 1250), ("1 台（CPU 8 個）", 1290),
        ("2 台（CPU 4 個ずつ）", 2380), ("2 台（CPU 8 個ずつ）", 2410),
        ("4 台（CPU 4 個ずつ）", 4550), ("4 台（CPU 8 個ずつ）", 4600)]
rows.sort(key=lambda r: r[1])  # 横棒は下から描くので昇順に並べる

fig, ax = plt.subplots(figsize=(8, 3.8))
ax.barh([r[0] for r in rows], [r[1] for r in rows], color="#b8b8b8", height=0.65)
for y, (name, v) in enumerate(rows):
    ax.text(v + 50, y, f"{v:,}", va="center", fontsize=11)
# 伝えたい箇所だけに色と注記を付ける
ax.text(2410 + 500, 3, "CPU 4 個 → 8 個でも +1%", va="center", fontsize=11, color="#c0392b")
ax.set_title("処理件数は台数で伸びるが、CPU 数を増やしても伸びない",
             loc="left", fontsize=14, fontweight="bold")
ax.set_xlabel("1 秒あたりの処理件数（件、多いほど良い）")
ax.set_xlim(0, 5200)
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("bar-comparison-2.png", dpi=200, bbox_inches="tight")
```

## Rendering
fig 量（sebas の問いのみ） → matplotlib（横棒、降順、値を棒の脇に書く） → Mermaid `xychart-beta`（縦棒のみ。日本語のラベルは `"` で囲む。値ラベルは付かないので、値を引かせる図には使わない）

## Common Mistakes
- 並べ替えずに入力順や五十音順のまま描く。順位を見せる図は降順（横棒は上から大きい順）にする
- 棒の軸を 0 から始めず、差を大きく見せる。棒の長さが値なので、0 から始める
- 値を棒の脇に書かず、読み手に目盛りを追わせる。数字を直接書いて目盛りを減らす
- 全部の棒に色を付ける・項目ごとに色を変える。伝えたい棒だけ色を付け、ほかは灰色にする
- 軸ラベルが単位だけで、良し悪しの向きが無い。「（件、多いほど良い）」のように向きを書く
- 円グラフで代える。角度の差は読みにくいので、割合も棒か 1 本の帯にする

## 根拠
- Few "Communicating Numbers"（項目の比較・順位は棒）: https://www.perceptualedge.com/articles/Whitepapers/Communicating_Numbers.pdf
- Data to Viz（棒は 0 始まり）: https://www.data-to-viz.com/caveat/cut_y_axis.html
- Data to Viz（並べ替えのない棒）: https://www.data-to-viz.com/caveats.html
- Data Visualisation Catalogue（棒グラフ）: https://datavizcatalogue.com/methods/bar_chart.html
- Mermaid xychart（棒と折れ線のみ、ラベルの制約）: https://mermaid.js.org/syntax/xyChart.html
