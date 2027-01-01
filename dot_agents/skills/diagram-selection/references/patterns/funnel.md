# funnel

## Suitable For
- 経営・業務報告: 問い合わせ・商談・採用選考で、段階ごとに件数が減る様子と、どの段階で多く減るかを見せる
- 企画・提案・意思決定: 登録・購入などの導線の改善で、手を入れる段階を決める根拠を見せる
- ソフトウェア・システム設計: ユーザーの操作の導線（開始 → 入力 → 確認 → 完了）の離脱を見せる

## Unsuitable For
- 段階が前の段階に含まれない・単調に減らない（順序だけの工程） → `process-steps`
- 項目どうしの量の大小を見せる → `bar-comparison`
- 始点から終点への増減の内訳 → `waterfall`
- 段階が 2 つだけ → 文章（「訪問 12,000 件のうち登録 2,400 件（20%）」）

## Input Requirements
- 段階 3〜6 個（順序が決まっていて、前の段階に含まれる）
- 段階ごとの件数（単調に減る。増える段階があれば、段階の定義が違うので図にしない）
- 集計の期間と、各段階の数え方（人数か件数か）が同じ

## Selection Criteria
- 論点が「どの段階で多く減るか」で、各段階の件数と前の段階に対する残る割合を見せたい
- 段階が線形に並ぶ（途中から入る経路や戻る経路が主でない）

## Alternatives
- 紛らわしい組: なし（selection-guide に該当する組が無い）
- 組の外: `bar-comparison` — 段階の順序や減り方でなく、件数の大小を比べる時
- 組の外: `process-steps` — 件数でなく手順の段階を見せる時

## Examples

### 経営・業務報告: 利用登録から有料契約までの離脱を見せる
- 元の情報: 2025 年 9 月のサイト訪問 12,000 件、登録開始 3,600、登録完了 2,400、初回利用 1,560、有料契約 780
- 主張（見出し）: 訪問者の 7 割は、登録を始める前に離脱している

```python
# 日本語フォントの設定は省略（selection-guide 3 節）
import matplotlib.pyplot as plt

# 利用登録から有料契約までの件数（2025 年 9 月）
stages = [("サイト訪問", 12000), ("登録を開始", 3600), ("登録を完了", 2400),
          ("初回利用", 1560), ("有料契約", 780)]

top = stages[0][1]
fig, ax = plt.subplots(figsize=(8, 4))
for i, (name, v) in enumerate(stages):
    hot = i == 1  # 離脱が最も大きい段階だけ色を付ける
    ax.barh(i, v, left=(top - v) / 2, height=0.7, color="#c0392b" if hot else "#b8b8b8")
    ax.text(top * 1.04, i, f"{v:,} 件", va="center", fontsize=11)
    if i > 0:
        rate = v / stages[i - 1][1]
        ax.text(top * 1.28, i, f"前の段階の {rate:.0%} が到達", va="center", fontsize=11,
                color="#c0392b" if hot else "#555555", fontweight="bold" if hot else "normal")
ax.set_yticks(range(len(stages)))
ax.set_yticklabels([n for n, _ in stages], fontsize=12)
ax.invert_yaxis()
ax.set_xlim(0, top * 1.62)
ax.xaxis.set_visible(False)
for s in ("top", "right", "bottom", "left"):
    ax.spines[s].set_visible(False)
ax.tick_params(left=False)
ax.set_title("訪問者の 7 割は、登録を始める前に離脱している",
             loc="left", fontsize=14, fontweight="bold")
fig.savefig("funnel-1.png", dpi=200, bbox_inches="tight")
```

## Rendering
matplotlib（中央揃えの横棒に件数と前の段階に対する割合を並べる）（元データが無い時は図にせず、元の情報の数字を表か文章に書く）

## Common Mistakes
- 段階の件数だけで割合を書かず、どこで減ったかを読み手の暗算にする。前の段階に対する割合を併記する
- 全段階を同じ強さで見せる。最も多く減る段階だけ色を付ける
- 漏斗らしい形を優先して、段の幅を件数に比例させない。幅は件数に比例させ、件数の数字も書く
- 件数が増える段階を含めて描く。定義の違う集計を混ぜているので、段階の定義を見直す
- 「減った件数」と「残る割合」を混同する。見出しの主張が前者か後者かを決め、その数字を図に出す
- 直線の導線として描いて、途中から入る・戻る経路を無視する。経路が多いなら `flowchart` や表で補う

## 根拠
- Wikipedia（コンバージョンファネル。直線モデルへの批判と離脱率の記述、二次情報）: https://en.wikipedia.org/wiki/Conversion_funnel
- Few "Communicating Numbers"（棒は長さの比較に向く）: https://www.perceptualedge.com/articles/Whitepapers/Communicating_Numbers.pdf
