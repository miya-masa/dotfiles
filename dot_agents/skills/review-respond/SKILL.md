---
name: review-respond
description: Git worktree の .review/review_comments.yaml にある must / imo / q のレビュー指摘に対応する。「レビュー対応して」「review comments に対応して」などで起動。既定は YAML の中で閉じ、MR に出済みの thread だけ reply・resolve する。MR への同期は依頼文で求められた時だけ行う。
---

# Review Respond

レビュー対象worktreeの`.review/review_comments.yaml`を絶対パスで特定し、ローカル対応を行う。GitLab MR上の証跡は、次の「MR同期の既定」に当たるentryだけ同じworkflowで処理する。

## MR同期の既定

- 既定はlocal-only。`gitlab.discussion_id`が無いentryは、MRがあってもGitLab preflight・元commentの投稿・reply・resolveを行わず、`gitlab.mode: skipped`を記録し、報告に理由（既定local-only）を書く。
- 依頼文がMRへの同期を求めたreview runだけ、`gitlab.discussion_id`が無いentry（前回`skipped`になったentryを含む）へGitLab preflightと投稿を行う。指示はそのrun限りで、次のrunは既定に戻る。同期する時は最初のwrite前に同期先projectとMRをユーザーへ通知する。
- 既にMRへ出た（`gitlab.discussion_id`がある）entryは、既定でもpin済みのMRへreplyし、完了threadをresolveして閉じる（「GitLab同期（thread往復）」節）。
- commit、push、MR作成は同期の有無に関係なく、exact diffとdestinationを示して都度明示確認する。

## Helper

GitLab API、position計算、冪等性、YAMLのatomic updateには次を使う。

```text
~/.agents/skills/review-respond/scripts/gitlab_review_sync.py
```

直接`glab mr note create`を使わない。GitLab 15.8ではfile-level commentが使えないため、inline不可時はMR全体へのoverview discussionへ自動fallbackする。

## 投稿フォーマット

helperが本文を組み立てる。装飾・HTML・非表示markerを足さない。

| 種別 | 本文 |
|---|---|
| 元comment | `[MUST] `/`[IMO] `/`[Q] ` + comment本文 |
| AI回答・resolution | `[AIによる回答]` + 空行 + 本文 |

本文はMarkdownとしてそのまま渡す（code fence・inline codeは維持される）。helperが無力化するのは行頭のquick actionと`@`mentionだけで、直後にzero-width spaceを挿入する。HTML entityは使わない（GitLabは描画後のtext nodeからmentionを拾うため`&#64;`は描画時に`@`へ戻り、code span内ではentityが見えてしまう）。credentialと絶対pathは投稿せずerrorにする。

## YAML の特定

1. ユーザーがYAMLのパスを明示した場合は、その絶対パスを使う。
2. 明示がない場合は、現在のGitリポジトリで`git worktree list --porcelain`を実行する。
3. 各`worktree`行の絶対パスに`.review/review_comments.yaml`を連結し、存在する候補を列挙する。
   - 1件: その絶対パスを使う。
   - 0件: 探索した絶対パスを報告して停止する。
   - 複数件: 候補の絶対パスを提示して対象を確認する。文脈から有力な候補を推定できる場合は、推定理由とともに「このYAMLですか？」と確認する。確認前に処理しない。
4. 選択したYAMLは`yq`でparseする。更新とarchiveはhelperの`yaml-patch`と`archive`だけを使い、直接置換や無lockの`yq -i`を行わない。AIの返答は必ずhelperの`append-message`で`thread`へ足し、`yaml-patch`では`thread`・`answer`・`resolution`・`validation`のいずれかのキーを含むpatchを渡さない（値に関係なくhelperが拒否する）。

対象ファイルの`file`が絶対パスならそのまま使う。旧形式の相対パスは、選択したYAMLのworktree root（`.review`の親）を基準に絶対パス化する。

## YAML フォーマット

新規entryはcaptureしたコード版を識別するmetadataを持つ。

```yaml
reviews:
  - id: "stable-entry-id"
    file: "/abs/worktree/path/to/file.go"
    relative_file: "path/to/file.go"
    category: must
    status: pending
    capture_head_sha: "..."
    capture_file_blob: "..."
    reviewed_text: "..."
    context_before: []
    context_after: []
    start_line: 54
    end_line: 61
    start_col: 1
    end_col: 12
    timestamp: "2026-04-16T..."
    comment: |
      指摘内容
    thread:
      - author: human
        at: "2026-04-17T..."
        body: "..."
      - author: ai
        at: "2026-04-17T..."
        kind: answer
        body: "..."
```

`thread`はhuman/AIの往復を追加順に持つ配列で、旧`answer`/`resolution`/`validation`と併存する。要素は`author`（`human`または`ai`）、`at`（ISO8601文字列）、`body`（空でない文字列）、`kind`（`author: ai`のときだけ必須、`answer`または`resolution`）。AIの返答をこの配列へ書くのはhelperの`append-message`だけであり、直接`yaml-patch`で書かない。

```text
append-message --yaml <path> --entry-id <id> --kind {answer,resolution} --body-file <path> --expect-thread-len <N> [--status {awaiting_decision,awaiting_publish,resolved}]
```

- `--expect-thread-len`は、この返答を書く前にAIが読んだ時点の`thread`の件数を渡す必須引数。`.review/.lock`取得後に読み直した実際の件数と一致しないと、非0で終了しYAMLを変えない（人間の返信を追い越さないため）。不一致になったら、YAMLを読み直してから改めて対応する。
- `--status`を渡すと同じlock内で`status`も同時に変わる。省略時は`status`を変えない。
- 失敗は`error: ...`をstderrに出し終了コード2。

最初のMR選択時に各entryへ同期先を固定する。

```yaml
    gitlab:
      host: "git.example.com"
      source_project_id: 10
      target_project_id: 20
      source_branch: "feature"
      mr_iid: 123
      expected_head_sha: "..."
      mode: inline
      discussion_id: "..."
      original_note_id: 456
      replies:
        answer: 457
      resolved: false
```

`host`から`expected_head_sha`までは最初のMR選択時に固定する。`mode`・`discussion_id`・`original_note_id`・`replies`はhelperが投稿と同じlock内で書くので、手で`yaml-patch`しない。例外として、local-onlyの`gitlab.mode: skipped`は`discussion_id`が無いentryにだけ`yaml-patch`で書き、理由は対応結果の報告のGitLab欄に書く。

再実行時は保存済みの`host + target_project_id + mr_iid`を使う。MRを再発見して別MRへ差し替えない。固定先がclosed、merged、消失、またはbranch再利用で不整合になった場合は停止して確認する。

## 後方互換性

- `category`がなく`severity`だけがある旧entryは`imo`として扱う。
- `status`がないentryは`pending`として扱う。
- 旧書式（`**Local review [q]**` + `<pre>` + marker）で既に投稿済みのthreadは書き換えない。helperはpin済みnoteをそのまま再利用し、reply / resolveだけ新書式で続ける。旧AI replyのnote IDが`gitlab.replies`に無い場合、resolveは人間reply扱いで停止するので、その場合はGitLab上を確認して手動で閉じる。
- `id`がない旧entryは、処理前にhelperの`migrate-legacy --entry-index`でlock付きのstable IDを付与する。capture metadataがない旧entryはinline同期できないため、現在位置を確認したうえで`post-original --mode overview --confirmed-legacy`で投稿する。
- local-onlyのentry（既定、MRが無い、同期を拒否された場合）は`gitlab.mode: skipped`を記録し、報告に理由を書く。

## 状態

| status | 意味 |
|---|---|
| `pending` | 元commentの同期またはレビュー対応が未完了 |
| `awaiting_decision` | q、曖昧なimo、想定外の人間replyなどユーザー判断待ち |
| `awaiting_publish` | ローカル修正・検証済みだが、承認済みcommit/pushとGitLab reply/resolveが未完了 |
| `resolved` | GitLab同期まで完了、GitLab 未同期のままローカルで完了（Publish手順11）、またはlocal-only（既定を含む）で完了 |

コード変更が必要なentryを、修正直後に`resolved`へしない。`pending`から`awaiting_publish`へ進めるには、まず`append-message --kind answer --status awaiting_publish`で、何を直しどう検証したかを要約したai発言を`thread`へ足す（`append-message`は同じlock内でthreadへの追記と`status`変更を両方行うため、`yaml-patch`でのstatus変更は不要かつ`pending`のままでは拒否される）。次を保存する`yaml-patch`は、この`append-message`の後に行い、`status`キーを含めない（`status`を含む`yaml-patch`は`thread`の最後がai発言でなければ拒否されるため）。

- baseline commit
- 承認対象patchのdigest
- 対象path/hunk
- push予定remote/ref
- resolutionと検証結果（`resolution`キーには書かず、上記のai発言の本文に含める）

retry時にworking treeと保存済みpatch digestが一致しなければ、commitやreplyを行わず、現diffを再提示して判断を求める。

`pending`だが保存済みのpublish情報（patch digestなど）を持つentry（`awaiting_publish`から人間の返信で`pending`に戻ったもの）は、保存済みのpatch digestなど公開情報を前提が変わったものとして扱い、再評価してから進める。working treeが保存済みpatch digestと一致しなくなっていれば、上記のとおり現diffを再提示する。

### 応答対象

`pending`のentryで応答すべきは、`thread`内の最後のai発言より後にあるhuman発言すべて。旧`answer`/`resolution`/`validation`は、この並びで`thread`より前にあるai発言として数える（`comment`は最初のhuman発言）。`thread`にai発言が1つも無ければ、`comment`と全human発言に応答する。

`thread`の最後がai発言のまま`status`が`pending`のentryは、直前の対応が中断した続きなので、新規発言は無いものとして前回の手順を再開する。旧キーだけがあり`thread`が空の状態で先へ進める場合は、`append-message --status`で目的の状態へ進める。

### GitLab同期（thread往復）

`gitlab.discussion_id`があるentryは、`append-message`で`thread`へai発言を足すたびにGitLabへも同期する。まだGitLabに出していないai発言は、そのentryの`gitlab.replies`に、その発言の`thread`内位置`thread-<N>`（0始まり）と同じキーが無いもので判定する。該当する発言ごとに、その発言が応答したhuman発言（`thread`内のもの）を引用で先に置き、続けてai発言の本文を置いた文面を`reply --phase thread-<N>`でreplyする。`status`を`resolved`にしたら、resolve直前のGETでhelperが記録したnote ID以外の非system replyが無いか確かめてからresolveする。GitLabへのreply・resolveが失敗した場合（人間replyでresolveが止まる場合を含む）は、ユーザーに確認せずローカルの状態遷移を進め、対応結果の報告に「GitLab 未同期」と残す。

## GitLab preflight

依頼文がMRへの同期を求めたrunだけ、コードを修正する前に`gitlab.discussion_id`が無い全未解決entryへ実施する。既定のrunでは行わない。

1. helperの`discover`でGitLab host、source project、branch、open MR候補をread-onlyで取得する。
2. 候補が1件なら同期先を通知し、各entryへMR identityを固定する。
3. 0件なら、現在の変更、commit対象、push destination、MR targetを提示して、Commit / Push / MR作成を確認する。拒否された場合は同期を待つかlocal-onlyで続けるか確認する。
4. 複数件、detached HEAD、fork/remote不整合は対象を確認する。
5. helperの`position`で次を全entryについて検証する。
   - local HEADとMR headが一致する。
   - capture blobがworking treeと`HEAD:{relative_file}`のblobに一致する。
   - reviewed_textが保存行に一致する。
   - relative fileがMR diffのnew_pathへ一意に対応する。
   - old_path/new_pathとnew-side line/rangeを解決できる。
   - blob・reviewed_textの不一致は停止する。diff上にpositionを取れないentryだけをoverview fallback対象として記録し、preflight全体は止めない。
6. 全entryが同一のexpected headでpreflight済みになってから、元commentを投稿する。

GitLab側に未反映の保存済みdirty fileは正常なcaptureである。Commit / Push後にcapture blobとMR head blobが完全一致した場合だけ投稿する。

## 元commentの投稿

1. helperの`post-original`を使い、全entryの元commentをコード変更前に投稿する。
2. 各POST直前にexpected headを再照合する。途中でMR versionが変化した場合、投稿済みthreadは保持し、未投稿entryを自動的に別versionへ投稿せず停止する。
3. helperが`discussion_id`・`original_note_id`・`mode`をYAMLへ書く（投稿と同じlock内）。追加の`yaml-patch`は不要で、結果のURLとIDを報告に使う。
4. inline不可時（diff上にpositionを取れない、GitLab 15.8のfile-level comment不可）はMR全体へのoverview discussionへ自動fallbackする。
   - helperの`post-original --mode overview`を使い、同じsanitization・retry規則を適用する。
   - どのentryがinlineでなくMR全体コメントになったかを報告する（`gitlab.mode`はhelperが記録する）。
   - AI回答・resolutionは同じdiscussionへreplyする（inlineと同じ経路）。
   - capture metadataがない旧entryは`--confirmed-legacy`が必要なので、現在位置をユーザーへ提示して確認してから投稿する。
5. 冪等性はpinned ID（`original_note_id`、phaseごとの`replies`）と本文の完全一致で判定する。retry時は全discussion pageを検索し、pinned noteがあれば本文一致でreuse・不一致なら停止、pinnedが無ければ本文一致0件でcreate、1件でreuse、複数で停止する。他entryがpin済みのnoteは本文が同じでも再利用しない。

元comment、answer、resolutionはquick action、mention、絶対path、credentialをそのままGitLabへ出さない。helperが安全にrenderできない本文は投稿せず報告する。

## カテゴリ別の対応

### must

- 原則として修正する。
- protected contractとの衝突、重大な回帰、要求矛盾がある場合だけ保留する。
- 修正・focused test後は、何を直しどう検証したかを要約したai発言を`append-message --kind answer --status awaiting_publish`でthreadへ足し`awaiting_publish`にする（状態の節の順序を参照。GitLab同期は「GitLab同期（thread往復）」節を参照）。resolutionの本文（検証結果とcommit SHAを含む）はPublish時に`append-message --kind resolution`でthreadへ記録する。

### imo

- 技術的・プロダクト的に評価し、見解を示す。
- 採用して修正した場合は、何を直しどう検証したかを要約したai発言を`append-message --kind answer --status awaiting_publish`でthreadへ足し`awaiting_publish`にする（状態の節の順序を参照。GitLab同期は「GitLab同期（thread往復）」節を参照）。
- 不採用でコード変更がなければ、理由を`append-message --kind resolution --status resolved`でthreadへ記録する（GitLab同期は「GitLab同期（thread往復）」節を参照）。
- ユーザー固有の意図が必要なら見解を`append-message --kind answer --status awaiting_decision`でthreadへ記録する。

### q

- 質問へ回答し、質問だけを根拠にコードを修正しない。
- 回答を`append-message --kind answer --status awaiting_decision`でthreadへ記録する（GitLab同期は「GitLab同期（thread往復）」節を参照）。
- 明示判断後、変更不要なら最終回答を`append-message --kind resolution --status resolved`でthreadへ記録し（GitLab同期は「GitLab同期（thread往復）」節を参照）、変更が必要なら修正・検証後に、何を直しどう検証したかを要約したai発言を`append-message --kind answer --status awaiting_publish`でthreadへ足し`awaiting_publish`へ進める（状態の節の順序を参照。GitLab同期は「GitLab同期（thread往復）」節を参照）。

## Publish

readyなコード変更は1回のreview runで一つのbatchにまとめる。qの判断待ちは、他entryのreadyな修正を妨げない。

1. 既存のstaged変更を確認する。承認対象外がstagedなら停止する。
2. `.review/**`を除外し、明示path/hunkだけをstageする。`git add -A`を使わない。
3. commit直前の`git diff --cached`を全文提示し、保存済みpatch digestと一致することを確認する。
4. commit message、明示remote/ref（GitLab同期するentryがあればMR URLも）を提示し、Commit / Pushを確認する。
5. commit後にparentとの差分が承認済みcached diffと一致し、`.review/**`を含まないことを再確認する。
6. 確認済みsource projectのremote/refへpushする。tracking設定だけに依存したpushをしない。
7. `gitlab.discussion_id`があるentryがある時だけ、手順7・8を行う。MR headがpushしたcommitになったことを確認する。
8. 固定済みhost、source/target project、source branch、MR IIDが変わっていないことを再確認し、各entryの`gitlab.expected_head_sha`だけを検証済みのpush commitへ`yaml-patch`で更新する。他のMR identityは変更しない。
9. resolution、実行した検証、commit SHAを含むai発言を`append-message --kind resolution --status resolved`でYAMLの`thread`へ記録し、ローカルの状態を`resolved`にする。GitLab同期の成否は手順10・11で扱う（ローカルの状態遷移はGitLabの結果を待たない）。
10. 「GitLab同期（thread往復）」節の規則に従い、未同期のai発言（手順9で足したものを含む）ごとにreplyする。往復ごとに別のphaseになるので、同じnoteへ上書きしない。
11. resolve直前にdiscussionをGETし、helperが記録したnote ID以外の非system replyがないか確認する。無ければresolveする。GitLabへのreply・resolveが失敗した場合（人間replyでresolveが止まる場合を含む）は、ユーザーに確認せずローカルの状態遷移（`resolved`など）を進め、対応結果の報告に「GitLab 未同期」と残す。resolve後のGETでresolvedを確認できた場合だけGitLab側も同期済みとして報告する。

commitまたはpushを拒否された場合は`awaiting_publish`のまま保持し、threadをresolveしない。

## Partial failureとretry

- POST成功と同じlock内でpinを書くため、YAML未更新のまま停止する窓は無い。POST前に停止した場合は、同一本文のnoteを検索して再利用する。
- pin済みnoteが人手で削除されるとhelperは停止する。GitLab上の状態を確認し、YAMLの`gitlab.discussion_id` / `original_note_id` / `replies`を消してから再実行する。
- 同一本文のnoteを別アカウントが先に投稿していた場合も停止する。GitLab上でどちらを残すかを決めてから進める。
- resolveはGETで現在状態を確認してから冪等なPUTを行い、再度GETする。
- GitLab API、auth、network failureはローカル対応を破棄しない。手順9で確定させたローカルの状態遷移はそのまま進め、ユーザーへの確認なしにGitLab側は「GitLab 未同期」として報告する。preflight段階（元commentの初回投稿）のfailureは停止する。
- helper、Neovim capture、YAML update、archiveは`.review/.lock`を共通利用する。lockが残っている場合は、別writerがいないことを確認するまで削除しない。

## 対応フロー

1. YAMLを絶対パスで特定してparseする。
2. 依頼文がMRへの同期を求めた時だけ、GitLab preflightを`gitlab.discussion_id`が無い全entryへ行い、元commentを全件投稿する。既定では`gitlab.discussion_id`が無いentryにだけ`gitlab.mode: skipped`を記録する（`discussion_id`があるentryは手順5・6でreply・resolveする）。
3. 対象コードの該当範囲と前後を読み、カテゴリ順ではなく記録順に対応する。
4. focused testと必要な検証を実行する。
5. コード変更なしのreply/resolveを行う。
6. readyな修正をbatchでCommit / Push確認し、publish後にreply/resolveする。
7. 結果をentryごとに報告する。
8. 全entryが`resolved`の場合だけhelperの`archive`を使う。

## ファイル種別に応じたスキル活用

| 拡張子 | スキル |
|---|---|
| `.go` | coding-golang（実装）→ reviewing-golang（自己レビュー） |
| その他 | 汎用的に対応 |

## 対応結果の報告

```text
## レビュー対応結果

### 1. {file}:{start_line}-{end_line} [{category}]
- コメント: {要約}
- 対応: {何をしたか}
- 見解・回答: {imoまたはq。該当しなければ省略}
- ローカル状態: pending / awaiting_decision / awaiting_publish / resolved
- GitLab: MR URL / discussion ID / synced (inline | overview), waiting, skipped（理由）, GitLab 未同期
```

## アーカイブ

helperの`archive`は全entryが`resolved`であることを再検証し、同じ`.review/archive/{timestamp}.yaml`へatomicに移動する。archive先の絶対パスを報告する。
