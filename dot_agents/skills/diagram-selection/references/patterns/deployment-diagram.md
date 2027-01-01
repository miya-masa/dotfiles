# deployment-diagram

## Suitable For
- 特定の環境（本番、ステージング）で、どの実行単位をどのノード（リージョン、ゾーン、サーバー、クラスタ）に置くかを示す（ソフトウェア・システム設計の設計書、運用設計）
- 冗長化・障害時の影響を、置き場所（ゾーン、台数）から議論する
- ネットワーク境界（公開 / 非公開）と、その中の配置物を示す

## Unsuitable For
- 実行単位の責務・技術・通信が論点で、置き場所は論点でない（`c4-container`）
- 開発者でない読み手へ、境界と流れるものを見せる（`architecture-overview`）
- 対象システムと外部の関係（`c4-context`）
- 呼び出しの順序（`sequence-diagram`）、データの項目と関係（`er-diagram`）

## Input Requirements
- 対象の環境 1 つ（本番など。環境が違うなら図を分ける）
- ノードの入れ子（リージョン、ゾーン、サーバー・クラスタ）と、各ノードの技術
- 各ノードに置く実行単位（配置物）と、その台数・インスタンス数
- ノード間の通信（向き、目的、プロトコル）、ネットワーク境界
- 台数・置き場所が元の情報に無い所は描かず、欠けている所を本文に書く

## Selection Criteria
- 主張が「どこに何を、何台置くか」「どの障害でどこまで止まるか」にある
- 環境が 1 つに決まっている

## Alternatives
- 紛らわしい組: selection-guide の「構成図 / システムコンテキスト図 / コンテナ図 / 配置図」
- 組の外: `c4-container` — 置き場所を問わず、実行単位の関係だけを示す時

## Examples

### ソフトウェア・システム設計: 本番は 2 つのゾーンに分けて置き、DB の主とレプリカを別ゾーンにする
- 元の情報: 本番環境は東京リージョンにある。ロードバランサーが、ゾーン A とゾーン B の API アプリにリクエストを振り分ける。API アプリは各ゾーンに 1 台ずつ置く。データベース（PostgreSQL）の主をゾーン A に、レプリカをゾーン B に置き、主から非同期で複製する。API アプリはゾーン A の主に書き込む。
- 主張（見出し）: 本番は API アプリを 2 つのゾーンに 1 台ずつ置き、データベースの主とレプリカを別ゾーンに置く。

```plantuml
@startuml
!include <C4/C4_Deployment>
title 配置図（本番環境）: API アプリは 2 つのゾーンに 1 台ずつ、DB の主とレプリカは別ゾーン
LAYOUT_LEFT_RIGHT()
Deployment_Node(lb, "ロードバランサー", "クラウドのマネージド LB")
Deployment_Node(region, "東京リージョン", "クラウド") {
  Deployment_Node(za, "ゾーン A", "可用性ゾーン") {
    Deployment_Node(vma, "API サーバー", "仮想マシン 1 台") {
      Container(apia, "API アプリ", "Go", "注文を受け付ける")
    }
    Deployment_Node(dba, "DB サーバー（主）", "仮想マシン 1 台") {
      ContainerDb(primary, "データベース（主）", "PostgreSQL", "読み書きを受ける")
    }
  }
  Deployment_Node(zb, "ゾーン B", "可用性ゾーン") {
    Deployment_Node(vmb, "API サーバー", "仮想マシン 1 台") {
      Container(apib, "API アプリ", "Go", "注文を受け付ける")
    }
    Deployment_Node(dbb, "DB サーバー（レプリカ）", "仮想マシン 1 台") {
      ContainerDb(replica, "データベース（レプリカ）", "PostgreSQL", "複製を持つ")
    }
  }
}
Rel(lb, apia, "リクエストを振り分ける", "HTTPS")
Rel(lb, apib, "リクエストを振り分ける", "HTTPS")
Rel(apia, primary, "注文を書き込む", "SQL")
Rel(apib, primary, "注文を書き込む", "SQL")
Rel(primary, replica, "非同期に複製する", "PostgreSQL の複製")
SHOW_LEGEND()
@enduml
```

## Rendering
fig 構成（sebas の問いのみ） → PlantUML（C4-PlantUML の `!include <C4/C4_Deployment>`。標準ライブラリでネットワーク不要。ノードの入れ子を `Deployment_Node` の `{}` で書き、凡例は `SHOW_LEGEND()`。`LAYOUT_LEFT_RIGHT()` にするとゾーンが横に並び、矢印の交差が減る） → drawio（ノードを入れ子の枠で描ける。座標を自分で決めるので画像で崩れを確かめる。文書サービスに載せる時はこちら） → Mermaid C4Deployment（配置が記述順で決まり、凡例が付かない）

## Common Mistakes
- 1 図に 1 つの抽象度だけを描く、の違反。実行単位の責務と通信が主の図に配置（ゾーン・台数）を詰める、または配置図にコンポーネントの内部を詰める。置き場所が主なら本図、責務が主なら `c4-container`
- 環境を混ぜる（本番とステージングを 1 図に描く）。環境ごとに図を分け、タイトルに環境名を書く
- 元の情報に無いノード・冗長化・台数を足す（バックアップ、監視、複数リージョンなど定番に引かれる）。AI の図生成で、定番の構成に引かれた要素の追加が測られている（R2ABench）。台数も元の情報の数だけ描く
- ノードの入れ子を取り違える（ゾーンの中にリージョンを置く、実行単位をノードの外に置く）。層や境界の誤配置は AI がしやすい。外側から順に、元の情報と突き合わせる
- 通信の矢印にラベルが無い、向きとラベルが一致しない。何をするか（「リクエストを振り分ける」）とプロトコルを書く
- タイトル（図の種類と環境）と凡例が無い。ノードの種類（リージョン・仮想マシン）の見分けを凡例か技術名の欄で示す

## 根拠
- C4 Model「Deployment diagram」（特定の環境のインフラ上のインスタンス配置。ノードは入れ子可）: https://c4model.com/diagrams/deployment
- C4 Model「Container diagram」（配置の情報はコンテナ図に詰めず、配置図で示す）: https://c4model.com/diagrams/container
- arc42 Deployment View（環境ごとに文書化する、ソフトウェア成果物とインフラの対応）: https://docs.arc42.org/section-7/
- R2ABench（要素の幻覚、境界の誤配置）: https://arxiv.org/html/2604.06683v1
