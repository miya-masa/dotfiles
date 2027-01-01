# mind-map

## Suitable For
- 企画・提案・意思決定: 検討の初期に、主題から思いつく事柄（案・論点・経路）を書き出して広がりを確かめる
- 調査・議論のメモを、後で構造化する前の共有用に出す

## Unsuitable For
- 報告書・設計書の完成図（構造の情報量が少なく、枝どうしの関係も書けない）: 分類なら `tree-diagram`、分解なら `issue-tree`
- 枝どうしのつながりや、つながりの意味（動詞）を読ませる: `concept-map`
- 結論を伝える節（洗い出しの量では主張にならない）: `key-points` か文章

## Input Requirements
- 中心の主題が 1 つ（問いの形にすると枝の意味が揃う）
- 第 1 階層の枝が 3〜6 本、各枝の下が 1〜2 階層で、全体 12 要素まで
- 欠けたら描かない: 主題が書けない時は、先に論点を文章で整える

## Selection Criteria
- 発散の途中で、分類や順序がまだ決まっていない
- 読み手に「どんな選択肢があるか」の広がりを見せるのが目的で、結論は別の節に置く

## Alternatives
- 紛らわしい組: selection-guide の「ツリー図 / マインドマップ / イシューツリー / コンセプトマップ」
- 組の外: `key-points` — 洗い出した結果から結論と根拠を示す時

## Examples

### 企画・提案・意思決定: 新サービスの初期の顧客をどこで探すか、経路の洗い出し
- 元の情報: 検討会のメモ。経路の案は「既存顧客（契約更新の面談、解約した顧客への再提案）」「紹介（パートナー企業、取引先の担当者）」「イベント（業界展示会、自社セミナー）」「オンライン（検索広告、比較サイトへの掲載）」
- 主張（見出し）: 初期の顧客の探し方は、既存顧客・紹介・イベント・オンラインの 4 経路に分けて洗い出した（検討メモ。決定は別の節）

```mermaid
%%{init: {'theme':'base','themeVariables':{'primaryColor':'#dfe3e8','primaryTextColor':'#222','cScale0':'#e5e7eb','cScale1':'#e5e7eb','cScale2':'#e5e7eb','cScale3':'#e5e7eb','cScale4':'#e5e7eb','cScale5':'#e5e7eb','cScaleLabel0':'#222','cScaleLabel1':'#222','cScaleLabel2':'#222','cScaleLabel3':'#222','cScaleLabel4':'#222','cScaleLabel5':'#222'}}}%%
mindmap
  root((新サービスの<br/>初期の顧客を<br/>どこで探すか))
    既存顧客
      契約更新の面談
      解約した顧客への再提案
    紹介
      パートナー企業
      取引先の担当者
    イベント
      業界展示会
      自社セミナー
    オンライン
      検索広告
      比較サイトへの掲載
```

## Rendering
fig 木（sebas の問いのみ） → mmd mindmap（experimental の図種。既定の枝の色は意味を持たないので、サンプルの init 行で灰色にそろえる）

## Common Mistakes
- 洗い出しの途中のメモを、そのまま報告書・設計書の図にする。完成図にするなら `tree-diagram` か `issue-tree` に組み直す
- 枝の名前を単語だけにして、枝どうしの関係を暗に読ませる。関係を言うなら `concept-map`
- 元の情報に無い枝を、広がりを見せるために足す
- 枝の既定の色に意味があるかのように本文で触れる（既定の色は枝の区別のためだけ）
- 第 1 階層が 7 本以上になる。似た枝をまとめて 6 本以内にする

## 根拠
- Mind map（単一の中心から放射し、リンクに名前を付けない）: https://en.wikipedia.org/wiki/Mind_map
- Concept map（マインドマップとの違い）: https://en.wikipedia.org/wiki/Concept_map
- Mermaid mindmap（experimental の記載）: https://mermaid.js.org/syntax/mindmap.html
