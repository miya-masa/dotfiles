# issue-tree

## Suitable For
- 経営・業務報告: 「利益が下がった理由は」のような問いを、これから調べる要素に重複なく分けて、調べる順を決める
- ソフトウェア・システム設計: 性能・障害の問いを、調べる箇所に分解して仮説の優先順位を付ける
- 企画・提案・意思決定: 「出すべきか」の問いを、判断に要る論点に分ける

## Unsuitable For
- 調べ終わって原因が確定した（調べた範囲と確定した原因を見せる）: `fishbone`
- 親が 1 つの組織・機能の分類（問いではない）: `tree-diagram`
- 発想の洗い出し: `mind-map`
- 一本道の原因: `causal-chain`

## Input Requirements
- 根の問い 1 つ（「〜はなぜか」「〜すべきか」の形）
- 分解の軸を 1 階層ごとに 1 つ（売上 = 顧客数 × 単価、処理の段階など）
- 各階層で兄弟が重複せず、合わせて親を漏れなく覆う（MECE）。深さは 2〜3 階層
- 全体で 12 要素まで。欠けたら描かない: 軸が決まらない時は、先に軸を本文で述べる

## Selection Criteria
- 論点が「何をどの順に調べるか」で、結論はまだ出ていない
- 各枝が「はい / いいえ」で確かめられる問いにできる

## Alternatives
- 紛らわしい組: selection-guide の「ツリー図 / マインドマップ / イシューツリー / コンセプトマップ」と「因果の連鎖 / 特性要因図 / イシューツリー / 因果ループ図」
- 組の外: `decision-tree` — 調べる問いではなく、条件を順に問うと結論が決まる時

## Examples

### 経営・業務報告: 営業利益が下がった理由の分解
- 元の情報: 営業利益が前年より下がった。分解の軸は、利益 = 売上 − 費用。売上は顧客数 × 顧客あたりの単価、費用は売上原価と販管費。顧客数は前年並みなので、単価から調べる
- 主張（見出し）: 営業利益の減少は、売上の減少と費用の増加に分けて、まず売上側の単価から調べる

```mermaid
---
title: 営業利益の減少は、売上の減少と費用の増加に分けて、まず売上側の単価から調べる
---
flowchart LR
    R["営業利益が前年より<br/>下がった理由は何か"] --> A["売上が減ったか"]
    R --> B["費用が増えたか"]
    A --> A1["顧客数が減ったか"]
    A --> A2["顧客あたりの単価が<br/>下がったか"]
    B --> B1["売上原価が増えたか"]
    B --> B2["販管費が増えたか"]
    classDef plain fill:#f2f2f2,stroke:#9e9e9e,color:#333
    classDef focus fill:#ffe0b2,stroke:#e65100,color:#333,stroke-width:2px
    class R,A,B,A1,B1,B2 plain
    class A2 focus
```

### ソフトウェア・システム設計: 画面が遅い原因の分解
- 元の情報: 管理画面の初期表示が遅い。表示の遅さはサーバー側の処理・通信・ブラウザ側の描画のどれかに分けられる。サーバー側では、スロークエリログに DB の検索が遅い記録が増えているので、DB の検索を先に調べる（仮説）
- 主張（見出し）: 画面が遅い原因は 3 つに分けられ、先に調べるのは、仮説が最も強いサーバー側の処理である

```mermaid
---
title: 画面が遅い原因は 3 つに分けられ、先に調べるのは、仮説が最も強いサーバー側の処理である
---
flowchart LR
    R["管理画面の初期表示が<br/>遅いのはどこか"] --> A["サーバー側の処理"]
    R --> B["通信"]
    R --> C["ブラウザ側の描画"]
    A --> A1["DB の検索が遅い<br/>（仮説）"]
    A --> A2["外部 API の待ちが長い"]
    B --> B1["転送量が大きい"]
    C --> C1["初期のスクリプトが多い"]
    classDef plain fill:#f2f2f2,stroke:#9e9e9e,color:#333
    classDef focus fill:#ffe0b2,stroke:#e65100,color:#333,stroke-width:2px
    class R,A,B,C,A2,B1,C1 plain
    class A1 focus
```

## Rendering
fig 木（sebas の問いのみ） → mmd flowchart（`LR`。先に調べる枝 1 つだけ強調する） → dot（`rankdir=LR`）

## Common Mistakes
- 兄弟が重複する、または漏れる（MECE でない）のに整った見た目で出す。各階層で「合わせて親になるか」を確かめる
- 枝を「はい / いいえ」で確かめられない名詞のまま置く。枝は「〜が減ったか」のような問いか仮説にする
- 3 階層を超えて分解を続ける。1 人が 1 週間で調べられる粒度で止める
- 仮説に根拠が無いのに「仮説が強い」と書く。根拠（ログ・数値）を元の情報から引く
- 分解の軸を階層の途中で変える。階層ごとに軸を 1 つに揃える
- 原因が確定した後も、この図を結論として出す。確定したら `fishbone` か `causal-chain` に組み直す

## 根拠
- Issue trees, hypothesis trees and MECE（実務の注意と深さの目安）: https://thinkinsights.net/playbooks/problem-structuring-hypothesis-driven-consulting-playbook-issue-trees-mece
- MECE principle（定義と限界）: https://en.wikipedia.org/wiki/MECE_principle
- Problem tree analysis（問題ツリーとの違い）: https://sswm.info/planning-and-programming/decision-making/situation-and-problem-analysis/problem-tree-analysis
