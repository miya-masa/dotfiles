---
name: ui-demo-video
description: Web UI（プロトタイプ・開発中の画面）を自動で操作・録画し、字幕・クリックの強調・ズーム・チャプター付きのデモ動画（mp4 / gif）にする。「デモ動画を作って」「UI の紹介動画」「この画面の操作を動画にして」「プロトタイプのデモを撮って」で使う。操作や確認だけなら agent-browser。
---

# UI デモ動画

自然文の依頼から操作手順（`steps.json`）を作り、agent-browser で録画し、HyperFrames で演出を付けて mp4 にする。

```
steps.json ──record.mjs──▶ raw.webm + timeline.json ──compose.mjs──▶ demo.mp4（+ demo.gif / chapters.txt）
```

## 前提

- `agent-browser`、`ffmpeg`、`node`、ネットワーク（初回は HyperFrames と描画用の Chrome Headless Shell を取りに行くので数十 MB 落ちる）。
- Claude Code で sandbox が有効な時は、`record.mjs` と `compose.mjs` を `dangerouslyDisableSandbox: true` で実行する。sandbox 内では Chrome が userns 制限で起動しない。`record.mjs` は Chrome を `--args "--no-sandbox"` で起動する。
- HyperFrames は `npx hyperframes@0.8.122` に版を固定し、`HYPERFRAMES_NO_TELEMETRY=1` / `HYPERFRAMES_SKIP_SKILLS=1` を付けて呼ぶ（`compose.mjs` が付ける）。手で `hyperframes init` しない（AI skill を取りに行く）。

## 出力先

依頼者が指定しなければ、git repo 内なら main repo root（worktree 内でも main worktree 側）の `.aidocs/demo-videos/<slug>/`、それ以外は `~/work/.aidocs/demo-videos/<slug>/`。`<slug>` は依頼内容から kebab-case で付け、既存の別のデモと同じ名前にしない。同じ出力先で撮り直すと成果物は上書きされる。

## 手順

1. **下見**: 対象 URL を agent-browser で開き、`snapshot -i` と screenshot で見せる機能と要素を洗い出す（ソースより実画面を優先する。版が違うことがある）。
2. **steps.json を下書き**: 出力先に `steps.json` として保存する（撮り直しはこれを直して録画し直す）。書式は [references/steps-format.md](references/steps-format.md)。要素を特定する書き方と、録画中の失敗を検出する書き方（`expect` など）もそこにある。1 手順 1 操作で、字幕は「何をすると何が分かるか」を 1 文で書く。
3. **依頼者に見せて OK をもらう**: 手順と字幕の一覧（番号・操作・字幕・章）を見せる。OK が出るまで録画しない。
4. **録画**: `node <skill>/scripts/record.mjs <出力先>`。手順の途中で失敗すると手順番号を出して終了コード 1 で止まる（そこまでの録画は残る）。steps.json を直して録画し直す。steps.json の書式の誤りや前提コマンドの不足は録画前に終了コード 2 で止まる。agent-browser のセッション名は `ui-demo-video` 固定なので、2 本を同時に録画しない。
5. **操作が効いたか確かめる**: 各手順の数秒後のフレームを抜き出して並べ、画面が変わっているか見る。click は成功と表示されても何も起きないことがある（2 行に折り返したリンクなど）。
   ```bash
   jq -r '.steps[].t' <出力先>/timeline.json | while read t; do ffmpeg -v error -y -ss "$(echo "$t+2" | bc)" -i <出力先>/raw.webm -frames:v 1 -vf scale=426:-1 "<出力先>/.check-$t.png"; done
   ```
6. **合成**: `node <skill>/scripts/compose.mjs <出力先> [--gif] [--no-chapter-cards]`（知らないオプションは終了コード 2）。レンダリングの前に `hyperframes check` が重なり・コントラスト等を検証し、error があれば終了コード 1 で止まる（warning は通す）。完成した mp4 の要所（タイトル・各章の頭・最後）を数フレーム抜いて、字幕の重なりや強調の位置ずれが無いか見る。
7. **報告**: 出力先の path、長さ、章の一覧（あれば `chapters.txt`）を返す。

アップロードや共有はこの skill に含めない。依頼された時だけ、その時に行う。

## 仕上がり

- 1920x1080 / 30fps の mp4。録画（既定 1280x720）を拡大し、16:9 以外は黒帯で収める。
- タイトルカードと終了カード（`title` がある時、各 3 秒）、冒頭の説明（`intro_caption`）、番号付きの字幕、操作する要素の枠、クリックの波紋、`zoom` を付けた手順は操作位置へ 1.25 倍のズーム。
- テンポは `steps.json` の `wait`（既定 4.5 秒）と `intro_hold` で調整する。もっとゆっくりにしたい時はこの 2 つを伸ばして録画し直す。合成では録画冒頭の 0.3 秒を切るだけで、手順の間の待ち時間は削らない。
- 波紋・枠・ズームは操作を記録した時刻より 0.15 秒早く始める（画面が遷移する前に見えるように）。
- `--gif`: 800px / 10fps の gif も出す（長い動画は数十 MB になる）。

## チャプター（任意）

章の最初の手順に `chapter` を書いた時だけ有効になる。

- 章の区切りで動画を止めて 2.5 秒の見出しカード（`Chapter 2 / 5 見出し`）を挟む。`--no-chapter-cards` でカードだけ外せる。
- 左下に現在の章（`2 / 5 見出し`）を出す。
- mp4 にチャプター情報を書き込む（VLC / QuickTime で章ジャンプできる。Google Drive のプレーヤーは表示しない）。
- `chapters.txt` に `0:29 見出し` の形式で書き出す（YouTube の概要欄などに貼れる）。
- 最初の章は、どの手順に付けても動画の先頭から始まる扱いで、カードを挟まない。

## やらないこと

- GSAP や外部 CDN のアニメーションライブラリを足さない（演出は CSS animation だけで作る）。
- 依頼者の OK 前に録画・合成しない。
- 共有リンクの作成やアップロードを勝手に行わない。
