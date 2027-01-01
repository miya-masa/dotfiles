# c4-container

## Suitable For
- システムを構成する実行単位（Web アプリ、API、バッチ、データベース）の責務・使用技術・通信を開発者へ示す（ソフトウェア・システム設計の設計書、設計レビュー）
- 新機能や移行で、どの実行単位が変わり、どの通信が増えるかを説明する
- 新しく参加する開発者への全体像の説明

## Unsuitable For
- 対象システムと利用者・外部システムの関係だけ（`c4-context`）
- 開発者でない読み手へ、境界と流れるものを見せる（`architecture-overview`）
- クラスタ・ロードバランサー・台数・リージョンなど置き場所（`deployment-diagram`）
- 実行単位の内部（クラス・モジュール）。コードで読む方が正確で、C4 の公式もコンポーネント図を常用しない
- 呼び出しの順序（`sequence-diagram`）、データの項目と関係（`er-diagram`）

## Input Requirements
- 対象システム 1 つの内側にある実行単位（アプリケーションかデータストア）の一覧
- 各実行単位の責務（1 行）と使用技術
- 実行単位どうし、および利用者・外部システムとの通信（向き、目的、プロトコル）
- 技術・通信が元の情報に無い実行単位は描かず、欠けている所を本文に書く

## Selection Criteria
- 読み手が開発者で、主張が「どの実行単位が何を担い、どうつながるか」にある
- 実行単位が 12 個以下に収まる。超えるなら業務領域や機能で図を分ける（各図は同じ抽象度）

## Alternatives
- 紛らわしい組: selection-guide の「構成図 / システムコンテキスト図 / コンテナ図 / 配置図」
- 組の外: `er-diagram` — データベースの中身（テーブルと関係）を見せる時

## Examples

### ソフトウェア・システム設計: 外部サービスを呼ぶのは API とワーカーだけにする
- 元の情報: 注文管理システムは 4 つの実行単位でできている。Web アプリ（React）は顧客のブラウザで動き、API に注文を送る。API アプリ（Go）は注文を受け付けてデータベース（PostgreSQL）に保存し、決済サービスにカード決済を依頼する。出荷ワーカー（Go）はデータベースから出荷待ちの注文を読み、配送会社の出荷システムに集荷を依頼する。顧客は Web アプリを使う。
- 主張（見出し）: 外部サービスを呼ぶのは API アプリと出荷ワーカーだけで、Web アプリは API にしかつながらない。

```plantuml
@startuml
!include <C4/C4_Container>
title コンテナ図: 外部サービスを呼ぶのは API アプリと出荷ワーカーだけで、Web アプリは API にしかつながらない
LAYOUT_TOP_DOWN()
Person(customer, "顧客", "商品を注文する")
System_Boundary(oms, "注文管理システム") {
  Container(web, "Web アプリ", "React", "注文画面を表示する")
  Container(worker, "出荷ワーカー", "Go", "出荷待ちの注文を集荷依頼に渡す")
  Container(api, "API アプリ", "Go", "注文を受け付け、決済を依頼する")
  ContainerDb(db, "データベース", "PostgreSQL", "注文を保存する")
}
System_Ext(ship, "配送会社の出荷システム", "集荷を扱う")
System_Ext(pay, "決済サービス", "カード決済を処理する")
Rel_D(customer, web, "注文する", "HTTPS")
Rel_D(web, api, "注文を送る", "JSON / HTTPS")
Rel_D(api, db, "注文を保存する", "SQL")
Rel_R(api, pay, "カード決済を依頼する", "HTTPS")
Rel_D(worker, db, "出荷待ちの注文を読む", "SQL")
Rel_L(worker, ship, "集荷を依頼する", "HTTPS")
SHOW_LEGEND()
@enduml
```

## Rendering
fig 構成（sebas の問いのみ） → PlantUML（C4-PlantUML。`!include <C4/C4_Container>` は標準ライブラリでネットワーク不要。`SHOW_LEGEND()` で凡例が付く。矢印の交差は `Rel_D` / `Rel_R` / `Rel_L` で向きを指定して避ける） → Mermaid C4Container（配置が記述順で決まり、凡例が付かない。描いた画像で崩れを確かめる） → drawio

## Common Mistakes
- 1 図に 1 つの抽象度だけを描く、の違反。Container 図に、クラス・メソッド（コンポーネント以下）や、クラスタ・ロードバランサー・レプリカ（配置の情報）を混ぜる。配置は `deployment-diagram` に分ける
- Container を Docker のコンテナや JAR・DLL・モジュールの意味で描く。Container は実行時に動くアプリケーションかデータストアで、Docker のことではない。SPA はブラウザ側とサーバー側を別の実行単位に分ける
- 元の情報に無い実行単位・通信を足す（キャッシュ、メッセージキュー、API ゲートウェイなど定番に引かれる）。通信の矢印を 1 本ずつ元の情報と突き合わせる。矢印の向きの逆転や関係の欠落は AI の図生成で測られている失敗（R2ABench）
- 矢印のラベルが「使う」「Uses」だけ。目的を具体的に書き、通信の技術・プロトコル（SQL、HTTPS）も付ける。全ての矢印にラベルがあり、向きがラベルと一致する
- 各実行単位に責務と使用技術を書かない。名前だけの箱では、読み手が何をするかを判断できない
- タイトル（図の種類と対象範囲）と凡例が無い。システムの境界は枠で示し、孤立した箱が残っていないか確かめる

## 根拠
- C4 Model「Container diagram」（実行単位の責務・技術・通信。配置の情報は含めない。CC BY 4.0）: https://c4model.com/diagrams/container
- C4 Model「Container」（アプリケーションかデータストア。Not Docker）: https://c4model.com/abstractions/container
- C4 Model「Diagram review checklist」: https://c4model.com/diagrams/checklist
- R2ABench（要素の幻覚、矢印の向きの逆転）: https://arxiv.org/html/2604.06683v1
