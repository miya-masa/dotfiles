---
name: proofreading-ja
description: 日本語の文書を、意味を保ったまま推敲する。writing 系 skill が書き終えた後の最後の段と、「推敲して」「yomiyasu で推敲して」と頼まれた時に使う。同梱の yomiyasu の手順で、AI っぽい言い回し・直訳語・読みにくさを直す。英語の文書、構成や情報量の見直しには使わない。
---

# proofreading-ja

同梱の yomiyasu（`yomiyasu/SKILL.md`、3.1.0）の手順で推敲する。この skill を通した依頼は、yomiyasu を名前を出して頼まれたものとして扱う。yomiyasu の `${CLAUDE_SKILL_DIR}` は、この skill の `yomiyasu/` の絶対パスに読み替える。

構成・取捨・長さは呼ぶ側の skill が決める。この段では変えない。

## 1. 受け取るもの

| 項目 | 内容 |
|---|---|
| 文書 | ファイルのパスか本文 |
| 種別 | yomiyasu の `--doc-type`。下の表で決め、当たらなければ渡さない |
| 読み手 | expert / informed / general。分からなければ渡さない |
| stance | 説明（報告・記録）/ 決まり（手順・仕様・お知らせ）/ 勧め（提案・依頼） |
| 変えない文言 | テンプレートの節名（絵文字を含む）、ページ名・識別子など、呼ぶ側が固定と指定したもの |

| 文書 | 種別 |
|---|---|
| 障害報告 | incident |
| 提案・意思決定記録 | proposal |
| 手順書・マニュアル | manual |
| 議事録・MTG 後のまとめ | minutes |
| Slack・メール・チャット | mail |
| MR・PR の説明 | pr |
| それ以外（検証・調査の報告、README、アジェンダ） | 渡さない |

## 2. 実行の仕方

1. 作業フォルダ `/tmp/claude/yomiyasu/<YYYYMMDD-HHMMSS>-<文書名>/` を作り、原文を `source.md` に写す。ファイルの無い文面（チャットや文書サービスの下書き）も、ここに書いてから通す。
2. 推敲した全文を同じフォルダの `final.md` に書く。
3. 検査は、作業フォルダを cwd にして呼ぶ（yomiyasu は作業フォルダの外と、点で始まるフォルダの中のファイルを読まない）。

   ```bash
   env -C /tmp/claude/yomiyasu/<実行名> python3 <この skill>/yomiyasu/scripts/yomiyasu_check.py run --source source.md --final final.md --stance=<立場> [--doc-type <種別>] [--reader <読み手>] --fact-gaps --words <この skill>/words --state-dir /tmp/claude/yomiyasu/state
   ```

   lint だけを見る時も同じ cwd と `--words` で呼ぶ。
4. yomiyasu の Step 5 の verify（`--state-dir` を同じに）が通ったら、`final.md` を元の場所へ写す。写した後も作業フォルダの `source.md` が原文の控えとして残る。ファイルの無い文面（チャットや文書サービスの下書き）は、`final.md` の全文を呼ぶ側へ返し、どこにも書き戻さない。書き込みは呼ぶ側の skill の手順で行う。途中で止まったら元の文書は変えず、推敲は未完と呼ぶ側へ返す。
5. yomiyasu の返答の欄（変えたところ・残した AI っぽいところ・書き手に確かめたい点）は文書に入れず、呼ぶ側への報告に回す。

yomiyasu の hook は使わない。

## 3. ハーネスの決まり（yomiyasu の手順より優先）

- 呼ぶ側が「変えない文言」に指定したものは、yomiyasu の決まり（絵文字・ダッシュを外す等）に当たっても変えない。
- 箇条書きと表を地の文に戻さない。excess_list の候補は見送る。
- `words/allow.txt` の語は、lint の候補から外れるだけでなく、推敲でも直さない。
- 文体（常体・敬体）、言い切りの強さ、文の分け方は、書いた時のまま保つ。
- 区切りのダッシュは yomiyasu の既定どおり外す。外した後も、項目の対応（内容と根拠、確認方法と証跡）が読めるようにする（例: `内容。根拠は〜だ。` / `確認方法。証跡: 〜`）。外した後の文末は、原文のほかの文と同じ文体に揃え、体言止めや「〜こと」に変えない。
- 地の文のソフトウェアの「版」と英語の version は「バージョン」にする。インラインコード・コードブロック・識別子・固有名詞・引用は直さない。「改訂版」のような出版物の言い方は残す。
- 検査の候補が 0 件でも、意味が同じ証拠にしない。meaning_risk の候補は 1 件ずつ原文と比べる。

## 4. yomiyasu の版を上げる時

上流の `skills/yomiyasu/` で `yomiyasu/` を丸ごと置き換え、上流で消えたファイルを消す。`yomiyasu/` の中は書き換えない。
