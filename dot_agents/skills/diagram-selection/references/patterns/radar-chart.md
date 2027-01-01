# radar-chart

## Suitable For
- 提案書・設計レビューで、2 案の評価を「形」として見せる（A は導入と運用が楽、B は拡張しやすい）
- 同じ 5 段階評価の指標 5〜8 個で、案ごとの得手不得手の偏りを 1 枚で示したい時
- 個々の値は本文か表にあり、図は形の違いだけを担う時

## Unsuitable For
- 個々の値を引かせる、正確な数字が要る（`comparison-table`）
- 1 つの指標の大小・順位（`bar-comparison`）
- 指標の単位や尺度が混ざる、案が 4 つ以上（表か、指標ごとの小さな棒の並び）
- 指標が 4 個以下（表か文章で足りる）

## Input Requirements
- 案 1〜3 つ、指標 5〜8 個。すべての指標が同じ尺度（同じ単位・同じ向きの 5 段階など）
- 全指標で「大きいほど良い」か「大きいほど悪い」のどちらかにそろえる（向きが混ざったら反転して名前に書く）
- 各値の出所（評価会議の合意値・測定値）。欠けたら描かず、欠けている指標を本文に書く

## Selection Criteria
- 主張が個々の値でなく、案ごとの形の違いである
- 指標の並びに意味があり、並べ替えても主張が変わらない

## Alternatives
- 紛らわしい組: selection-guide の「比較表 / 棒グラフ / レーダーチャート」
- 組の外: `comparison-table` — 読み手が値を引く、または案が 4 つ以上の時

## Examples

### 企画・提案・意思決定: 2 案の評価を形で比べる
- 元の情報: 6 指標を 5 段階（5 が良い）で評価した。A 案（マネージドサービス）は導入 5・運用 5・拡張 2・コスト 3・可用性 4・セキュリティ 4。B 案（自前の構築）は導入 2・運用 2・拡張 5・コスト 4・可用性 3・セキュリティ 4
- 主張（見出し）: A 案は導入と運用が楽で、B 案は拡張しやすい

```python
# 日本語フォントの設定（selection-guide 3 節）は省略
import numpy as np

# 6 指標とも同じ尺度（5 段階評価。5 が良い）
metrics = ["導入の手軽さ", "運用の軽さ", "拡張のしやすさ", "コストの低さ", "可用性", "セキュリティ"]
scores = {
    "A 案（マネージドサービス）": [5, 5, 2, 3, 4, 4],
    "B 案（自前の構築）": [2, 2, 5, 4, 3, 4],
}
colors = {"A 案（マネージドサービス）": "#d9480f", "B 案（自前の構築）": "#868e96"}

angles = np.linspace(0, 2 * np.pi, len(metrics), endpoint=False).tolist()
angles += angles[:1]
fig, ax = plt.subplots(figsize=(6, 6), subplot_kw={"polar": True})
ax.set_theta_offset(np.pi / 2)
ax.set_theta_direction(-1)
for name, vals in scores.items():
    v = vals + vals[:1]
    ax.plot(angles, v, color=colors[name], lw=2.5, label=name)
    ax.fill(angles, v, color=colors[name], alpha=0.12)
ax.set_xticks(angles[:-1])
ax.set_xticklabels(metrics, fontsize=12)
ax.tick_params(axis="x", pad=22)  # 指標名が外周に重ならないように
ax.set_ylim(0, 5)
ax.set_yticks([1, 2, 3, 4, 5])
ax.set_yticklabels(["1", "2", "3", "4", "5"], fontsize=9, color="#868e96")
ax.set_rlabel_position(180 / len(metrics))
ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.16), frameon=False, fontsize=11)
ax.set_title("A 案は導入と運用が楽で、B 案は拡張しやすい（5 が良い）", fontsize=13, pad=40)
fig.savefig("radar-chart-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（極座標。元データから生成） → Mermaid `radar-beta`（beta。GitHub などで描けない場合があるので、出力先が描けると分かっている時だけ）

## Common Mistakes
- 尺度の違う指標（件数・金額・評価点）を 1 枚に重ねる。尺度が混ざるなら表にする
- 3 案を超えて重ねる。多角形が重なって読めない
- 軸の向きが混ざる（「コスト」は小さいほど良いのに外側へ伸ばす）。向きをそろえて、指標名を「コストの低さ」のように書く
- 面積で優劣を言う。面積は軸の並び順で変わるので、主張は「どの指標が張り出しているか」で書く
- 値の目盛りと凡例を省く。目盛り（1〜5）と「5 が良い」を図に書く
- 系列をすべて色分けする。強調する案だけ色を付け、ほかは灰色にする

## 根拠
- Data Visualisation Catalogue（レーダー）: https://datavizcatalogue.com/methods/radar_chart.html
- From Data to Viz（spider の注意）: https://www.data-to-viz.com/caveat/spider.html
- Stephen Few "Communicating Numbers"（レーダーより表が明確という例）: https://www.perceptualedge.com/articles/Whitepapers/Communicating_Numbers.pdf
- Mermaid radar: https://mermaid.js.org/syntax/radar.html
