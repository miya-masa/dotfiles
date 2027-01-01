# timeline

## Suitable For
- 障害報告・経緯の報告で、出来事を時刻や日付の順に並べ、間隔（気づくまでの時間）を見せる
- 経営・業務報告で、売上の変化や施策の経過を時期の順に示す
- 過去の出来事の順序と間隔が主張の中心で、数値の推移は主役でない場面

## Unsuitable For
- 作業の期間・重なり・期限（`gantt`）
- これから先の狙いと時期（`roadmap`）
- 数値の推移（`line-trend`。出来事は注記にする）
- 出来事が 3 つ以下（文章 1 段落）

## Input Requirements
- 出来事 4〜12 個と、それぞれの日時（時刻か日付。粒度をそろえる）
- 強調する区間か出来事 1 つ（読み手に見てほしい間隔）
- 日時が曖昧な出来事は、曖昧であることを注記する。欠けたら描かず、欠けている日時を本文に書く

## Selection Criteria
- 主張が「何がいつ起き、どれだけ間が空いたか」で、順序と間隔が読み取れれば足りる
- 出来事が互いに原因・結果と言い切れなくても、時間の順で並べられる

## Alternatives
- 紛らわしい組: selection-guide の「ロードマップ / ガントチャート / タイムライン / 段階の列」

## Examples

### ソフトウェア・システム設計: 証明書の期限切れによる障害の経過
- 元の情報: 2026 年 10 月 14 日。02:00 証明書の期限が切れる、02:05 再接続の失敗が始まる、05:10 アラートで気づく、05:40 原因を特定、06:15 証明書を更新、06:20 復旧を確認
- 主張（見出し）: 失敗が始まってから気づくまでに約 3 時間かかった

```python
# 日本語フォントの設定（selection-guide 3 節）は省略
from datetime import datetime
import matplotlib.dates as mdates

events = [  # (日時, 出来事)
    ("2026-10-14 02:00", "証明書の期限が切れる"),
    ("2026-10-14 02:05", "再接続の失敗が始まる"),
    ("2026-10-14 05:10", "アラートで気づく"),
    ("2026-10-14 05:40", "原因を特定"),
    ("2026-10-14 06:15", "証明書を更新"),
    ("2026-10-14 06:20", "復旧を確認"),
]
levels = [1.0, -1.0, 1.0, -1.0, 1.0, -1.7]  # 近い出来事は高さを変えて重ねない
times = [datetime.strptime(t, "%Y-%m-%d %H:%M") for t, _ in events]

fig, ax = plt.subplots(figsize=(10, 3.6))
ax.axhline(0, color="#495057", lw=2, zorder=1)
# 強調は 1 か所: 気づくまでの 3 時間
ax.plot([times[1], times[2]], [0, 0], color="#d9480f", lw=8, solid_capstyle="butt", zorder=2)
ax.annotate("気づくまでに約 3 時間", xy=(times[1] + (times[2] - times[1]) / 2, 0.0),
            xytext=(0, 14), textcoords="offset points", ha="center", color="#d9480f", fontsize=11)
for (t, label), x, y in zip(events, times, levels):
    ax.vlines(x, 0, y * 0.7, color="#868e96", lw=1, zorder=1)
    ax.plot(x, 0, "o", color="#212529", ms=7, zorder=3)
    ax.text(x, y * 0.75, f"{x:%H:%M}\n{label}", ha="center", va="bottom" if y > 0 else "top", fontsize=11)
ax.set_ylim(-2.4, 2.0)
ax.set_xlim(times[0] - (times[-1] - times[0]) * 0.08, times[-1] + (times[-1] - times[0]) * 0.08)
ax.xaxis.set_major_locator(mdates.HourLocator(interval=1))
ax.xaxis.set_major_formatter(mdates.DateFormatter("%H:%M"))
ax.yaxis.set_visible(False)
for s in ("left", "right", "top"):
    ax.spines[s].set_visible(False)
ax.spines["bottom"].set_position(("data", -2.3))
ax.set_xlabel("2026 年 10 月 14 日（時刻。間隔は実際の時間に比例）", fontsize=10)
fig.savefig("timeline-1.png", dpi=200, bbox_inches="tight")
```

### 経営・業務報告: 解約が増え始めた時期を四半期で見る
- 元の情報: 2025 年 Q1 に新プランを発売、Q2 に大口顧客が増える、Q3 に料金を改定し解約が増え始める、Q4 に割引の施策を開始。出来事は四半期ごとに 1 つずつで、間隔は等しい
- 主張（見出し）: 解約の増加は 2025 年 Q3 の料金改定から始まった

```mermaid
%%{init: {"themeVariables": {"cScale0": "#dee2e6", "cScale1": "#dee2e6", "cScale2": "#d9480f", "cScale3": "#dee2e6", "cScaleLabel0": "#333333", "cScaleLabel1": "#333333", "cScaleLabel2": "#ffffff", "cScaleLabel3": "#333333"}}}%%
timeline
    title 解約の増加は 2025 年 Q3 の料金改定から始まった
    2025 Q1 : 新プランを発売
    2025 Q2 : 大口顧客が増える
    2025 Q3 : 料金を改定 : 解約が増え始める
    2025 Q4 : 割引の施策を開始
```

## Rendering
matplotlib（間隔が不均等な時。軸を実際の時間に比例させる） → Mermaid `timeline`（出来事の間隔が等しい時だけ。Mermaid は時間に比例した配置にならない）

## Common Mistakes
- 間隔が不均等な出来事を Mermaid の `timeline` で等間隔に並べ、空いた時間を隠す。間隔が論点なら matplotlib で軸を実時間に合わせる。詰めるなら軸を切った印を描く
- 時間軸を引かずにラベルだけを並べる、日付を目盛りの下に書かない。横に時間軸を 1 本引き、出来事を軸上の点にして、ラベルを上下交互に置く
- 近い時刻の出来事のラベルが重なる。高さをずらすか、数を減らす（出来事は 12 個まで）
- 出来事の間に因果を書き足す（「A のせいで B」）。順序と間隔だけを示し、原因は別の図（`causal-chain`）か文章で書く
- 作業の期間と重なりが論点なのに、点で並べる。期間が論点なら `gantt` にする
- 全出来事を強調する。見せたい区間か出来事 1 つだけに色を付ける

## 根拠
- cathrynlavery/diagram-design（MIT）: https://github.com/cathrynlavery/diagram-design
- Timeline（出来事を時系列に並べる。依存や所要の管理には向かない）: https://en.wikipedia.org/wiki/Timeline
- Mermaid の図種と構文（timeline）: https://mermaid.js.org/intro/syntax-reference.html
