---
name: ci-monitor
description: CI・パイプライン・MR/PR の状態を確かめる、完了まで待つ時に使う。「CI 見て」「CI 通るまで見て」「MR どうなった」「パイプライン監視」と、MR/PR を作った直後（glab mr create / gh pr create）。待ちは `mcp__ci-watch__watch` に登録して行う。MR を出す作業は pstack の Opening a PR。
---

# CI Monitor

CI/MR/PR のステータスを確認・監視する。GitLab（glab）と GitHub（gh）の両方に対応。

## モード判定

| ユーザーの意図 | モード | 動作 |
|---|---|---|
| 「CIの状態確認して」「MRどうなった」 | **ワンショット** | 1回チェックして結果を報告 |
| 「CI監視して」「CI通るまで見て」「MR監視」 | **継続監視** | 見張りを立てて、完了まで監視 |
| MR/PR 作成直後 | **継続監視** | 自動で継続監視を開始 |

## ワンショットチェック

### Step 1: 対象の特定

ユーザーが対象を指定しない場合、カレントブランチの最新パイプラインを確認する。

### Step 2: ステータス取得

**各 MR/PR を個別の Bash tool call で並列実行する。** ループやBash配列は使わない。

GitLab:
```bash
# MR のステータス
glab api "projects/<encoded_project>/merge_requests/<mr_iid>" | jq '{state, title, web_url}'

# MR のパイプライン
glab api "projects/<encoded_project>/merge_requests/<mr_iid>/pipelines" | jq '.[0] | {status, web_url}'
```

GitHub:
```bash
# PR のステータス
gh pr view <pr_number> --json state,title,url,statusCheckRollup

# ブランチの CI
gh run list --branch <branch> --limit 3 --json status,conclusion,name,url
```

カレントブランチの場合:
```bash
# GitLab
glab ci status

# GitHub
gh run list --limit 3
```

### Step 3: 結果報告

テーブル形式で報告する:

```
| MR/PR | サービス | ブランチ | MR状態 | CI状態 |
|-------|---------|---------|--------|--------|
| !12   | service-a | main | open | success |
| !13   | service-a | release-branch | merged | - |
| #34   | service-b | main | open | running |
```

## 継続監視

### Step 0: 経路判定

ツール `mcp__ci-watch__watch` があれば **ci-watch 経路**（下記）を使う。無いか登録を断られたら、裏の Bash 経路（Step 1 以降）を使う。

#### ci-watch 経路

対象ごとに `mcp__ci-watch__watch` を 1 回呼ぶ（`{cwd: リポジトリの絶対パス, kind: "gitlab-mr" | "github-pr", number: MR の iid / PR 番号}`）。登録できたらポーリングも裏の Bash もせずにターンを終える。mod が 60 秒ごとに見張り、終わると次のプロンプトが届く:

| 届くプロンプト | アクション |
|---|---|
| `CI が終わりました: <MR> success <URL>` | Step 4（完了報告） |
| `CI が終わりました: <MR> failed <URL>` | Step 3（失敗分析） |
| `CI が終わりました: <MR> canceled / skipped <URL>` | ユーザーに報告、指示を仰ぐ |
| `CI が手動実行待ちになったので見張りを止めました` | ユーザーに報告、指示を仰ぐ |
| `60 分を超えたので見張りを止めました` | ワンショットで状態を確かめて報告し、続けるか指示を仰ぐ |

報告の前に、厳格ルールどおりパイプライン API で全ジョブの完了を確かめる。リトライ後に待つ時は同じ対象を登録し直す。

### Step 1: 裏の Bash で待つ（ci-watch が無い時）

対象ごとに、Bash の `run_in_background` で次のループを 1 本回してターンを終える。180 秒ごとにパイプライン全体の状態（最後の `Pipeline state:` 行。ジョブ行の `(success)` では判定しない）を見て、実行中でなくなると出力して終わり、終わると起こされる。出力に `Pipeline state:` が無ければ取得の失敗（認証・対象違い）なので、ユーザーに報告する。

```bash
while :; do s=$(glab ci status -R <group/project> --branch <branch> </dev/null 2>&1); case "$s" in *"Pipeline state: running"*|*"Pipeline state: pending"*|*"Pipeline state: created"*|*"Pipeline state: preparing"*|*"Pipeline state: waiting_for_resource"*) sleep 180;; *) echo "$s"; exit 0;; esac; done
```

GitHub は次のループにする。出力の `completed success` は `success`、`completed failure` は `failed`、`completed cancelled` は `canceled` として Step 2 で読み、`completed` で始まらない出力（取得の失敗・run が無い時の `null null`）はユーザーに報告する。

```bash
while :; do s=$(gh run list -R <owner/repo> --branch <branch> --limit 1 --json status,conclusion --jq '.[0] | "\(.status) \(.conclusion)"' 2>&1); case "$s" in in_progress*|queued*|requested*|waiting*|pending*) sleep 180;; *) echo "$s"; exit 0;; esac; done
```

### Step 2: 終わった時に確認

1. 全対象の CI ステータスを**並列個別呼び出し**で取得
2. 状態に応じて判定:

| CI 状態 | アクション |
|---------|-----------|
| `success` | 完了。全対象が success なら監視終了 |
| `running` / `pending` | 継続監視（Step 1 をもう一度） |
| `failed` | 失敗分析へ（後述） |
| `canceled` | ユーザーに報告、指示を仰ぐ |
| `manual` / `skipped` | ユーザーに報告、指示を仰ぐ |

### Step 3: 失敗分析

CI が failed の場合:

```bash
# GitLab: 失敗ジョブの特定
glab api "projects/<encoded_project>/pipelines/<pipeline_id>/jobs" | jq '[.[] | select(.status=="failed") | {name, stage, web_url}]'

# GitHub: 失敗ジョブの特定
gh run view <run_id> --json jobs | jq '[.jobs[] | select(.conclusion=="failure") | {name, conclusion}]'
```

判定基準:
- 変更ファイルに関連するジョブが失敗 → **修正が必要**（ユーザーに報告）
- lint / build 失敗 → **修正が必要**
- 同じ SHA で直前の実行が success → **フレーキー**（リトライ実行）

フレーキー判定時のリトライ:
```bash
# GitLab
glab ci retry <job_id>

# GitHub
gh run rerun <run_id> --failed
```

### Step 4: 完了報告

全 CI が通ったらユーザーに報告する。

## 厳格ルール

- パイプラインが running / pending の間は「CI が通った」と報告しない
- CI ステータスを報告する前に、パイプライン API で**全ジョブの完了**を確認する
- リリースタグは CI が全て green になるまで絶対に作成しない（CI完了前のタグ作成はロールバック工数大）

## プロジェクト識別子のエンコーディング

GitLab API のプロジェクトパスは `/` を `%2F` にエンコードする:

```
group/project           → group%2Fproject
group.sub/project       → group.sub%2Fproject
```
