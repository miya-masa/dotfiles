---
name: writing-shell-script
description: bash のスクリプトファイル（.sh）を新しく書く・書き直す時に使う。「スクリプトにして」「bash で書いて」「手順をスクリプト化して」など。手順を上から流すだけの短い形にし、色付き出力・ログ関数・引数パーサ・retry を足さない。単発のコマンド、既存スクリプトの小さな修正、sh・zsh・Python には使わない。
---

# シェルスクリプトを書く

エージェントが書く bash は盛られやすい。このスクリプトは、作った人がいなくなっても人が読んで直せることを優先する。短く平たく、手順を上から順に流すだけにする。

## 枠組み: 手順が正、スクリプトは順に流すだけ

- 手順書（README・runbook・docs）がある作業では、手順書が正。スクリプトはその手順を上から順に実行するだけの任意の道具で、手順書の代わりにしない。
- 手順書が無い時は、スクリプトの手順コメントが手順を兼ねる。コメントだけを読めば、同じことを手で実行できるように書く。
- 途中で失敗したら止まる。止まった所からは、人が手順を見て手で続ける。スクリプトに復旧の処理を持たせない。

## 書く前に

1. スクリプトが要るか確かめる。既存のコマンド 1 行や、Makefile などの既存の入口で済むなら、それを示して終える。
2. repo に同じ種類のスクリプトがあれば読み、置き場所・命名・shebang・全体の構成を合わせる。ただし、下の「書かないもの」と「人が読める書き方」は、既存のスクリプトより優先する。
3. 100 行（コメント・空行を含む総行数）を超えそうな時や、分岐・ループが入れ子になりそうな時は、書き始めない。分割か別の言語（Python 等）を推奨付きで提案し、返事を待つ。

## 形

```bash
#!/usr/bin/env bash
# PostgreSQL 16 のデータを 17 へ移す。手順書 docs/migrate-postgres-16-to-17.md の 3 節を順に流す。
# 使い方: scripts/migrate-postgres-16-to-17.sh [rollback <バックアップのファイル>]
set -euo pipefail

namespace=myapp
backup_file="/tmp/pg16-$(date +%Y%m%d%H%M).sql"

if [ "${1:-}" = rollback ]; then
  # 5 節 1. 16 の chart に戻し、バックアップを流し込む
  helm upgrade postgresql bitnami/postgresql -n "$namespace" -f values-pg16.yaml
  kubectl -n "$namespace" exec -i postgresql-0 -- psql -U postgres < "$2"
  exit 0
fi

# 3 節 1. 16 の全 DB をダンプする
kubectl -n "$namespace" exec postgresql-0 -- pg_dumpall -U postgres > "$backup_file"

# 3 節 2. 17 の chart に切り替える
helm upgrade postgresql bitnami/postgresql -n "$namespace" -f values-pg17.yaml

# 3 節 3. ダンプを 17 へ流し込む
kubectl -n "$namespace" exec -i postgresql-0 -- psql -U postgres < "$backup_file"

echo "done. backup: $backup_file"
```

- 先頭のコメントは 3 行まで: 何をするか / 正の手順書の場所（無ければ省く）/ 使い方。
- `set -euo pipefail` を 1 行置き、失敗したらその場で止める。
- 上から下へ平たく書く。各手順の前に、手順書の番号と手順名を 1 行のコメントで書く。
- 関数は、同じ処理を 2 回以上使う時だけ作る。
- 引数は位置引数で受ける。切り替えは 1〜2 個まで（例: 引数なしで実行、`rollback` で戻す）。

## 書かないもの

頼まれない限り、次のものは足さない。

- 色付きの出力、`log` / `msg` / `die` / `info` のような出力用の関数
- `getopts` などの引数パーサ、長い usage（使い方は先頭コメントの 1 行で足りる）
- retry、timeout の待ち合わせ、`--dry-run`、確認プロンプト
- 設定ファイルの読み込み、環境変数で上書きできる既定値
- 起こらない場面のエラー処理、`trap` による後片付け（一時ファイルを作った時の削除だけは可）
- ロック、多重起動の防止、ログファイルへの出力

## 人が読める書き方

- 変数名は意味の分かる名前にする（`f` `tmp` `x` ではなく `backup_file` `namespace`）。
- 凝ったワンライナー、入れ子の変数展開（`${1:-${X:-${Y/-,/ }}}` のような形）、長いパイプの連結を使わない。分かりやすさのためなら行が増えてよい。
- コメントは手順の番号・手順名と、コードから読めない理由だけ。コードをそのまま言い換えたコメントは書かない。

## 書いた後

- `shellcheck <file>` を通す。警告は直すか、直さない理由を `# shellcheck disable=SCxxxx` の行の横に書く。
- 100 行を超えていないか、「書かないもの」が入っていないかを見直す。
