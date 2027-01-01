# c4-context

## Suitable For
- 対象システムが誰に使われ、どの外部システムとつながるかを最初に示す（ソフトウェア・システム設計の設計書の冒頭、企画・提案のシステム概要）
- 新システムの影響範囲を、利用者と連携先の一覧として確認したい（要件整理、連携先との合意）
- 技術の細部に入る前に、開発者でない読み手（業務担当、管理職）へ全体像を示す

## Unsuitable For
- システムの内部（アプリ・DB など実行単位）の責務と通信（`c4-container`）
- 自社 / 顧客 / 外部といった境界と、流れるものを専門でない読み手へ（`architecture-overview`）
- 環境・台数・ネットワークの置き場所（`deployment-diagram`）
- 対象システムが決まっていない、複数システムの関係だけを見せる（システムランドスケープ。本ライブラリでは `architecture-overview` で足りる）

## Input Requirements
- 対象システム 1 つ
- 利用者（人・役割）と外部システム。それぞれの名前と 1 行の説明
- 対象システムと各相手の関係（方向と、何をするかの具体的な動詞句）
- 技術・プロトコルは要らない（書くとコンテナ図の抽象度に混ざる）
- 相手や関係が元の情報に無いものは描かず、決まっていない所を本文に書く

## Selection Criteria
- 主張が「このシステムは誰と・何とつながるか」にある
- 読み手がシステムの内部構造を知らなくてよい

## Alternatives
- 紛らわしい組: selection-guide の「構成図 / システムコンテキスト図 / コンテナ図 / 配置図」
- 組の外: `scope-diagram` — 何が対象で何が対象外かの基準を見せたい時

## Examples

### ソフトウェア・システム設計: 注文管理システムが直接やりとりする相手を示す
- 元の情報: 注文管理システムは、顧客が商品を注文し状況を確認する。店舗スタッフが在庫を更新し出荷を指示する。システムは決済サービスにカード決済を依頼し、配送会社の出荷システムに集荷を依頼し、メール配信サービスに注文確認の送信を依頼する。直接やりとりする相手はこの 5 つだけである。
- 主張（見出し）: 注文管理システムは、2 種類の利用者と 3 つの外部サービスだけとやりとりする。

```plantuml
@startuml
!include <C4/C4_Context>
title システムコンテキスト図: 注文管理システムは 2 種類の利用者と 3 つの外部サービスだけとやりとりする
LAYOUT_LEFT_RIGHT()
Person(customer, "顧客", "商品を注文する")
Person(staff, "店舗スタッフ", "在庫と出荷を管理する")
System(oms, "注文管理システム", "注文の受付から出荷指示までを扱う")
System_Ext(pay, "決済サービス", "カード決済を処理する")
System_Ext(ship, "配送会社の出荷システム", "集荷と配送状況を扱う")
System_Ext(mail, "メール配信サービス", "通知メールを送る")
Rel(customer, oms, "商品を注文し、状況を確認する")
Rel(staff, oms, "在庫を更新し、出荷を指示する")
Rel(oms, pay, "カード決済を依頼する")
Rel(oms, ship, "集荷を依頼する")
Rel(oms, mail, "注文確認の送信を依頼する")
SHOW_LEGEND()
@enduml
```

## Rendering
fig 構成（sebas の問いのみ） → PlantUML（C4-PlantUML。`!include <C4/C4_Context>` は標準ライブラリでネットワーク不要。`SHOW_LEGEND()` で凡例が付く） → Mermaid C4Context（配置が記述順で決まり、凡例が付かず、矢印のラベルが重なることがある。描いた画像で確かめる） → Mermaid flowchart（箱の種類を色で分け、凡例を 1 行書く）

## Common Mistakes
- 1 図に 1 つの抽象度だけを描く、の違反。Context 図に DB・アプリ・API などコンテナの要素や、技術名・プロトコルを混ぜる。内部の実行単位は `c4-container` に分ける
- 元の情報に無い利用者・外部システム・関係を足す（監視、ログ基盤、認証基盤など定番に引かれる）。入力に無い要素の追加は AI の図生成で測られている失敗（R2ABench）。相手と矢印を 1 つずつ元の情報と突き合わせる
- 矢印のラベルが「使う」「Uses」だけ。「カード決済を依頼する」のように、何のための関係かを具体的に書く
- 矢印の向きとラベルの向きが食い違う（ラベルは依頼する側から読む）。全ての矢印にラベルを付け、向きを 1 本ずつ確かめる
- タイトルと凡例が無い。タイトルは図の種類と対象範囲、凡例は形・色の意味を書く（PlantUML は `SHOW_LEGEND()`）
- 対象システムを 2 つ以上描く、または孤立した箱が残る。対象システムは 1 つにし、全ての相手を対象システムにつなぐ

## 根拠
- C4 Model「System Context diagram」（人と外部システムに焦点、技術は重視しない。CC BY 4.0）: https://c4model.com/diagrams/system-context
- C4 Model「Diagram review checklist」（タイトル・凡例・全矢印にラベル・矢印とラベルの向きの一致）: https://c4model.com/diagrams/checklist
- R2ABench（入力に無い要素の追加、辺の抽出の弱さ）: https://arxiv.org/html/2604.06683v1
- C4-PlantUML（MIT）: https://raw.githubusercontent.com/plantuml-stdlib/C4-PlantUML/master/README.md
