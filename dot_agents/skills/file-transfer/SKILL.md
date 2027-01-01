---
name: file-transfer
description: 他のマシン（ssh config の Host）やクラウド（rclone の remote）とファイルを `xfer` で一覧・送受信する。「別のマシンに送って」「向こうから持ってきて」「Drive に置いて」「scp して」「rsync して」など。同じマシンの中のコピーには使わない。
---

# File Transfer

別マシンとクラウドへの送受信は `xfer` だけで行う。`xfer` は行き先の名前を ssh config の Host か rclone の remote 名に限り、中で rclone を呼ぶ（マシンへは rclone の sftp に `ssh <Host>` を使わせるので、ProxyJump や tailscale の名前も ssh config どおりに効く）。

## 使う形

| やること | コマンド | 確認 |
|---|---|---|
| 向こうのディレクトリの中を見る | `xfer ls <name>:<path>` | なし |
| 向こうから持ってくる | `xfer get <name>:<path> <localdir> [--dry-run]` | あり |
| こちらから向こうへ置く | `xfer put <localpath> <name>:<dir> [--dry-run]` | あり |

- `<name>` は `~/.ssh/config`・`~/.ssh/conf.d/*` の Host か、`rclone listremotes` に出る remote 名だけ。依頼者が言った名前がどちらにも無ければ、似た名前を推測で埋めずに一覧を見せて聞く。
- マシンの `<path>` はホームからの相対パス。絶対パスは `/` から書く。`~` は使わない。
- 手元のパスに `:` が含まれていても、手元のファイルとして扱う。4 番目の引数は `--dry-run` だけ受け付ける。
- `get` と `put` は rclone copy と同じ意味になる。ディレクトリを渡すと中身を `<localdir>` / `<dir>` の下へ写す。ファイルを渡すと同じ名前で置く。
- 送った後、`xfer` が `rclone check --one-way` で照合する。共通のハッシュが無い相手とは size だけの比較になる。その時はその旨を報告に書き、中身まで確かめたいと言われたら `rclone check --download` を使う。

## 手順

1. **対象を決める**: 手元のファイルは、依頼のパスを `ls` で確かめる。向こうのファイルは `xfer ls` で一覧を取って決める。候補が複数あるか曖昧なら、転送の前に依頼者に聞く。
2. **置き場所を決める**: 依頼に無ければ案（例: マシンならホームの `Downloads/`）を出して聞く。
3. **上書きを確かめる**: `xfer ls` で行き先を見る。同じ名前があれば `--dry-run` で何が変わるかを見せ、上書きしてよいか聞く。
4. **送る**: `xfer get` / `xfer put` を実行する（権限の確認が出る）。照合の結果（一致した件数）を報告する。

## やらないこと

- `rclone sync` / `move` / `delete`・rsync の `--delete` のような、行き先を消す・揃える操作。依頼者が明示した時だけ、先に `--dry-run` を見せてから行う。
- rclone を直接呼んで、接続文字列（`":sftp,ssh='…':"`）や `--sftp-ssh` を書くこと。`xfer` で足りない時（名前を変えて置く等）は、依頼者に理由を書いて確かめてから rclone を直接使う。その時はコマンド名を裸で書き、サブコマンドを直後、フラグを後ろに置く（`rclone copyto <src> <dst> --dry-run`。前にフラグを置くと、確認を出す権限の規則 `Bash(rclone copyto:*)` に当たらない）。名前を変えて置いた後は `rclone lsl` か `rclone lsjson --hash` で size とハッシュを比べる（`rclone check` は名前が違うと照合できない）。
- `xfer sync`（人の手作業用の rsync ラッパー。zsh の alias は `rsu`）。引数を省くと確認なしで既定の場所へ送るため、agent からは使わない。
- `xfer open`（人が手で使う、Mac へ送って開くコマンド）。送り先のマシンでコマンドを動かすため、agent からは使わない。
- `scp`。`xfer` が使えない時（相手に sftp が無い等）の予備に限る。
- sandbox が有効な時は、`xfer` を sandbox の外で実行する（sandbox の中では rclone が設定を読めない）。
