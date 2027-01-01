# 外部 I/F の具体例の書き方

API・DDL・設定ファイル・CLI を新設・変更・削除する時の、合意の問いと merge の問い・レビュー依頼に付ける具体例の書き方。どれに当たるかは `~/.claude/rules/pstack.md` の「外部 I/F の判断点」で決める。Claude と Codex の両方がこの文書を正本にする。

## 規則

- 変わるものごとに、変更前と変更後の具体例を付ける。値は実在しそうな具体値にし、`...` で省かない。長くなる時は別ファイルに書いて渡す。
- API: 変わるパスごとに、正常系と主なエラー（400 / 404 / 409 など）を下の「API の雛形」の形で書く。body の形は JSON の実例に加えて、repo の型定義（構造体・TypeScript の type・OpenAPI の schema）の変更前と変更後を並べてよい。型定義だけで済ませず、実例も 1 つは付ける。
- DDL: 変わるテーブルごとに、変更後のテーブル構造（列・型・NULL 可否・既定値・制約・index）と、変更前との差（`ALTER TABLE` 等）を下の「DDL の雛形」の形で書く。
- 設定ファイル: 増える・減る・変わるキーを、実物の抜粋で変更前と変更後（または diff）として書き、既定値を添える。
- CLI: 変わるコマンド・flag ごとに、実行例と出力の変更前と変更後を並べる。
- 外に見える識別子（API のフィールド・パス、DDL のテーブル・列、設定キー、環境変数）は、対象 repo の OpenAPI の schema・DB のテーブル・列・ドメインの型に出てくる語で作り、出所の `file:line` を添える。既存の語で表せない時は「新しい語」と明示し、既存の語での代案を並べる。

## API の雛形

変わるパスとケース（正常系・主なエラー）ごとに次の形で書く。見出しのパスは `{id}` の形のまま、code block の中は実値で書く。

- リクエストとレスポンスは別の code block にする。1 つの code block に 1 つのメッセージ。
- JSON は 1 行に詰めない。2 スペースのインデントで 1 キー 1 行に整形する（`jq .` の出力と同じ形）。空の `{}` `[]` だけはそのまま書いてよい。
- body の無いリクエスト・レスポンスは code block の中に `（body なし）` と書く。

````markdown
#### POST /v1/notifications/{id}/resend — 正常系

リクエスト:

```http
POST /v1/notifications/5f0a8a4e-6c2b-4d8e-9b1a-3c7d2e4f6a80/resend?dry_run=false
Content-Type: application/json

{
  "channel": "email",
  "reason": "bounced"
}
```

レスポンス:

```http
202 Accepted
Content-Type: application/json

{
  "id": "5f0a8a4e-6c2b-4d8e-9b1a-3c7d2e4f6a80",
  "status": "queued",
  "resend_count": 1,
  "error_message": null,
  "updated_at": "2026-10-30T00:00:00Z"
}
```

#### POST /v1/notifications/{id}/resend — 再送上限に達した

レスポンス:

```http
409 Conflict
Content-Type: application/json

{
  "code": "resend_limit_exceeded",
  "message": "resend limit (3) exceeded"
}
```
````

## DDL の雛形

変わるテーブルごとに、変更後の構造と変更前との差を別の code block で書く。

````markdown
#### notifications — 変更後

```sql
CREATE TABLE notifications (
  id            uuid        PRIMARY KEY,
  status        text        NOT NULL DEFAULT 'queued' CHECK (status IN ('queued', 'sent', 'failed')),
  resend_count  integer     NOT NULL DEFAULT 0,
  updated_at    timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX notifications_status_idx ON notifications (status);
```

#### notifications — 変更前との差

```sql
ALTER TABLE notifications ADD COLUMN resend_count integer NOT NULL DEFAULT 0;
```
````

