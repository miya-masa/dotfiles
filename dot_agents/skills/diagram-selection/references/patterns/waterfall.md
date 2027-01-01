# waterfall

## Suitable For
- 経営・業務報告: 営業利益の予算から実績への増減を、要因（数量・単価・原価・人件費・為替）ごとに見せる
- 企画・提案・意思決定: 現状のコストから提案後のコストまでを、施策ごとの効果で見せる
- ソフトウェア・システム設計: ビルド時間・応答時間・メモリ量が、施策ごとにどれだけ増減して目標値になるかを見せる

## Unsuitable For
- 項目別の予実差を並べるだけで、積み上げて終点にならない → `diverging-bar`
- 全体の割合を見せる → `stacked-bar`
- 増減の要因が 10 を超える → 大きい要因だけを残して「その他」にまとめる
- 要因の数値が元の情報に無い（足して合う数値が出せない） → 図にしない

## Input Requirements
- 始点の値、符号付きの各増減、終点の値（始点 + 増減の合計 = 終点）
- 増減は要因 3〜8 個。要因は互いに重ならず、読み手の言葉で名前が付いている
- 単位が同じ（金額・時間・件数のどれか 1 つ）

## Selection Criteria
- 論点が「始点から終点まで何がどれだけ効いたか」
- 増減の合計が終点と一致している（一致しないなら「その他・端数」の棒を足すか、図にしない）

## Alternatives
- 紛らわしい組: selection-guide の「棒グラフ / 積み上げ帯 / ウォーターフォール」
- 組の外: `diverging-bar` — 項目ごとの差を並べるだけで、始点から終点へつながらない時

## Examples

### 経営・業務報告: 営業利益の予算差を要因別に見せる
- 元の情報: 営業利益の予算 120 百万円、実績 113 百万円。要因は販売数量 +18、単価 −25、原価 +8、人件費 −14、為替 +6
- 主張（見出し）: 営業利益は予算を 7 百万円下回り、単価の下落（−25）が最大の要因

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 営業利益: 予算 → 要因ごとの増減 → 実績（百万円）
start = ("予算", 120)
steps = [("販売数量", +18), ("単価", -25), ("原価", +8), ("人件費", -14), ("為替", +6)]
end_label = "実績"

labels = [start[0]] + [n for n, _ in steps] + [end_label]
fig, ax = plt.subplots(figsize=(8, 4.2))
level = start[1]
ax.bar(0, level, color="#6b6b6b", width=0.6)
ax.text(0, level + 3, f"{level}", ha="center", fontsize=11)
biggest = max(steps, key=lambda s: abs(s[1]))[0]
for i, (name, d) in enumerate(steps, start=1):
    bottom = level if d >= 0 else level + d
    color = "#c0392b" if name == biggest else "#c4c4c4"  # 最大の要因だけ色を付ける
    ax.bar(i, abs(d), bottom=bottom, color=color, width=0.6)
    ax.text(i, bottom + abs(d) + 3, f"{d:+d}".replace("-", "−"), ha="center", fontsize=11)
    ax.plot([i - 1 + 0.3, i - 0.3], [level, level], color="#888888", linewidth=0.8)  # 連結線
    level += d
n = len(steps) + 1
ax.plot([n - 1 + 0.3, n - 0.3], [level, level], color="#888888", linewidth=0.8)
ax.bar(n, level, color="#6b6b6b", width=0.6)
ax.text(n, level + 3, f"{level}", ha="center", fontsize=11)
ax.set_xticks(range(len(labels)))
ax.set_xticklabels(labels)
ax.set_ylim(0, 160)
ax.set_ylabel("営業利益（百万円）")
ax.set_title("営業利益は予算を 7 百万円下回り、単価の下落（−25）が最大の要因",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("waterfall-1.png", dpi=200, bbox_inches="tight")
```

### ソフトウェア・システム設計: ビルド時間の短縮策を効果別に見せる
- 元の情報: CI のビルド時間は現状 14.0 分。キャッシュ導入 −3.5、並列化 −2.8、テストの選別 −1.2、依存の追加 +0.5 で、提案後は 7.0 分
- 主張（見出し）: ビルド時間は 14 分から 7 分に半減する。増えるのは依存の追加の 0.5 分だけ

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# CI のビルド時間: 現状 → 施策ごとの増減 → 提案後（分）
start = ("現状", 14.0)
steps = [("キャッシュ導入", -3.5), ("並列化", -2.8), ("テストの選別", -1.2), ("依存の追加", +0.5)]

labels = [start[0]] + [n for n, _ in steps] + ["提案後"]
fig, ax = plt.subplots(figsize=(8, 4.2))
level = start[1]
ax.bar(0, level, color="#6b6b6b", width=0.6)
ax.text(0, level + 0.3, f"{level:.1f}", ha="center", fontsize=11)
for i, (name, d) in enumerate(steps, start=1):
    bottom = level if d >= 0 else level + d
    # 短縮は灰色、悪化する項目（依存の追加）だけに色を付ける
    ax.bar(i, abs(d), bottom=bottom, color="#c0392b" if d > 0 else "#c4c4c4", width=0.6)
    ax.text(i, bottom + abs(d) + 0.3, f"{d:+.1f}".replace("-", "−"), ha="center", fontsize=11)
    ax.plot([i - 1 + 0.3, i - 0.3], [level, level], color="#888888", linewidth=0.8)
    level += d
n = len(steps) + 1
ax.plot([n - 1 + 0.3, n - 0.3], [level, level], color="#888888", linewidth=0.8)
ax.bar(n, level, color="#6b6b6b", width=0.6)
ax.text(n, level + 0.3, f"{level:.1f}", ha="center", fontsize=11)
ax.set_xticks(range(len(labels)))
ax.set_xticklabels(labels)
ax.set_ylim(0, 16.5)
ax.set_ylabel("ビルド時間（分、短いほど良い）")
ax.set_title("ビルド時間は 14 分から 7 分に半減する。増えるのは依存の追加の 0.5 分だけ",
             loc="left", fontsize=14, fontweight="bold")
for s in ("top", "right"):
    ax.spines[s].set_visible(False)
fig.savefig("waterfall-2.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（`bar` の `bottom` で自作する。専用の関数は無い。始点・終点は濃い灰色、増減は薄い灰色、強調する 1 点だけ色を付け、棒の間に連結線を引く）。Mermaid には対応する図種が無い

## Common Mistakes
- 増減の合計と終点が合わないまま描く。始点に増減を足し、終点と一致することを確かめてから描く
- 増減を足す順序を決めずに並べる。大きい順、因果の順など、読み手が追える順にする
- 増減の棒を全部赤と緑にして、強調が 1 か所でなくなる。始点・終点は濃い灰色、増減は薄い灰色、主張に関わる 1 本だけ色を付ける
- 値を棒の脇に書かず、符号も省く。「+18」「−25」のように符号つきで書く
- 始点・終点の棒を途中から始めて、棒の長さで増減が誤解される。始点・終点は 0 から描く
- 要因を 10 以上並べて、1 つずつ読めなくなる。小さい要因は「その他」にまとめる

## 根拠
- Abela Chart Chooser（増減の累積はウォーターフォール）: https://jsoma.github.io/data-studio-2024/assets/chart-chooser-2020.pdf
- Data Viz Project（ウォーターフォールの入力と注意）: https://datavizproject.com/data-type/waterfall-chart/
- Vega-Lite のウォーターフォールの例（始点・増減・終点の構成）: https://vega.github.io/vega-lite/examples/waterfall_chart.html
- FT Visual Vocabulary（part-to-whole で成分に負値がある時）: https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary
