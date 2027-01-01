---
name: ci-monitor
description: "GitLab MR・GitHub PR の CI 状態を確認する。監視や完了待ちの依頼、または認可済みの MR・PR 作成後に使う。"
---

# ci-monitor

依頼が一度の確認か完了待ちかを判断する。対象の repo・MR/PR・最新コミットを特定する。MR/PR が指定されていない場合は現在のブランチの最新 CI を対象とする。

- GitLab は MR の現在の `head_pipeline` と SHA を確認する。監視では `glab ci status --wait --compact --branch <branch>` が対象のパイプラインを指すことを確認して実行する。MR 専用パイプラインや対象が動く場合は、特定した pipeline ID の状態を `glab api` で間隔をあけて照会する。
- GitHub の PR は `gh pr view <pr> --json state,url,headRefOid,statusCheckRollup` で状態と SHA を確認し、完了待ちには `gh pr checks <pr> --watch --interval 15` を使う。ブランチの CI は `gh run list --branch <branch> --json databaseId,headSha,status,conclusion,url` で確認し、完了待ちには条件に合う workflow run の `gh run watch <id> --exit-status` を使う。チェックがまだ登録されていない場合は間隔をあけて取得し直す。
- 継続監視のコマンドは短い `yield_time_ms` で起動し、`write_stdin` で最終結果まで回収する。認証失敗、取得失敗、中止、タイムアウトと CI の失敗を区別する。対象の SHA や pipeline が変わった場合は古い結果で合格を出さない。
- 一時失敗は原因を確認して再取得する。修正や再実行は元の依頼で認可された操作だけを行う。終了状態、対象と URL、失敗したチェック、次の判断が必要な点を報告する。
