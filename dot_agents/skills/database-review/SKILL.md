---
name: database-review
description: "PostgreSQL の SQL・migration・スキーマを書く時と、DB の性能を調べる時に読む観点集（RLS・索引・ホットパスのクエリ・手元での EXPLAIN）。reviewer agent は読まない。"
---

# Database Review（PostgreSQL）

一般知識では出てこない、性能に直結する非自明な癖のみを扱う。

## 診断コマンド

```bash
psql $DATABASE_URL
psql -c "SELECT query, mean_exec_time, calls FROM pg_stat_statements ORDER BY mean_exec_time DESC LIMIT 10;"
psql -c "SELECT relname, pg_size_pretty(pg_total_relation_size(relid)) FROM pg_stat_user_tables ORDER BY pg_total_relation_size(relid) DESC;"
psql -c "SELECT indexrelname, idx_scan, idx_tup_read FROM pg_stat_user_indexes ORDER BY idx_scan DESC;"
```

## 非自明な癖

- **RLS ポリシーは行ごとに関数を呼ばない** — `current_setting('app.tenant_id')` 等は `(SELECT current_setting('app.tenant_id'))` で包み、行ごとの再評価を避ける
- **RLS の分離テストは RLS が効くロールで実行する** — superuser、`BYPASSRLS` ロール、`FORCE ROW LEVEL SECURITY` の無いテーブルの所有者は RLS を素通りし、テナント分離テストが常に通る
- **複合インデックスの列順** — 等価条件の列を先、範囲条件の列を後に置く
- **`SKIP LOCKED`** — キュー/ワーカーパターンでスループットが 10倍になる
- **部分インデックス** — ソフトデリートには `WHERE deleted_at IS NULL`
- **カバリングインデックス** — `INCLUDE (col)` でテーブルルックアップを避ける
- **外部キー列にはインデックスを張る** — PostgreSQL は参照側の列に自動で張らず、親の DELETE / UPDATE と JOIN が全件走査になる

## ホットパス・定期実行のクエリ

定期実行（ticker・cron・ポーリング）・リクエストごと・ループ内で走るクエリは、正しさとは別に必ず見る。

- **量 × 頻度を見積もる** — 1 回に読む行数 × 実行間隔 × レプリカ数 × テナント数を、README・定数・migration から数字で書く。共有 DB で頻度 × 量がデータ量に比例して増えるものは `可用性・容量`（Important）
- **`ORDER BY ... LIMIT` の列に索引があるか** — 索引の無い列で並べると、LIMIT が小さくても条件に合う全行を読んで並べ替える。`WHERE` の列も同じ。migration の `CREATE INDEX` と突き合わせる
- **処理済みの行を毎回読み飛ばさない** — 「未処理を先頭から探す」・`NOT EXISTS` で処理済みを除く・`OFFSET` は、進むほど重くなる。主キー（索引あり）の keyset で前回の続きから読めば、DDL なしで直せることが多い
- **N+1 と件数比例の外部呼び出し** — ループ内の 1 件ずつの SELECT・API 呼び出しは、`= ANY($1)` やまとめて送る API にする
- **手元で実行計画を取る** — stg を待たずに、数分で取れる:
  ```bash
  docker run -d --rm --name pg-explain -e POSTGRES_PASSWORD=x -p 55432:5432 postgres:17-alpine
  psql postgres://postgres:x@localhost:55432/postgres -f migrations/0001_xxx.up.sql   # migration を順に当てる
  psql postgres://postgres:x@localhost:55432/postgres -c "INSERT INTO <表> SELECT ... FROM generate_series(1, 1000000)"  # 本番の規模に寄せた合成データ
  psql postgres://postgres:x@localhost:55432/postgres -c "ANALYZE; EXPLAIN (ANALYZE, BUFFERS) <対象のクエリ>"
  ```
  `Seq Scan` と `Sort`（特に `external merge`）が、件数とともに伸びないかを見る。修正の前後で同じデータに当てて比べる
