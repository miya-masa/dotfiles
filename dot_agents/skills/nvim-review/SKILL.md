---
name: nvim-review
description: 差分やファイルを作業 WS の Neovim に開く。「diff を見せて」「レビュー開いて」「nvim で見たい」「差分どこ」「集中レビューで開いて」で `nvim-review-open` を実行する（nvim は起動できないと答えない）。手作業の場所は work-ws、指摘への対応は review-respond。HERDR_ENV=1 が前提。
---

# nvim Review

人間が差分を読む先を用意する skill。通常は同梱の `scripts/nvim-review-open` を下の表の形で 1 回実行するだけで、判断も後片付けもしない。人間が頼んだ時だけ、重点的に見る箇所の選定（下の「集中レビュー」）を足す。

開く先は main の作業用 workspace（`work/<slug>`。上に Neovim、下に shell）。無ければ `sebas ws open` で作り（1 main 最大 1 つ、あれば使い回す）、そこの Neovim の RPC socket に繋いで `:DiffviewOpen <base>` を**新しいタブ**で開く。母艦の workspace にはペインを足さない。作業 WS そのものの用意・片付けは `work-ws` skill が持つ。

## 使い方

| 状況 | コマンド |
|---|---|
| 作業中の変更を見せる（既定） | `~/.agents/skills/nvim-review/scripts/nvim-review-open` |
| 比較起点を指定する | `~/.agents/skills/nvim-review/scripts/nvim-review-open --base <rev>` |
| コミット済みの 1 コミット | `~/.agents/skills/nvim-review/scripts/nvim-review-open --base HEAD^` |
| 別のリポジトリ（submodule 含む） | `~/.agents/skills/nvim-review/scripts/nvim-review-open --repo <path> --base <rev>` |
| untracked も diff に載せる | `--intent-to-add`（`git add -N` する。index を触るので既定は off） |
| 差分ではなくファイルを開く（下書き・レポート等。git を見ない） | `~/.agents/skills/nvim-review/scripts/nvim-review-open --file <path> [--file <path> ...]` |

`--base` を省くと default branch との merge-base を使う。submodule の差分は親リポジトリの diff に出ないので、見せたいなら `--repo` で別に開く。

## 前提と境界

- `HERDR_ENV=1` の外では動かない。その場合だけ「herdr の外なので開けない」と伝える。**「nvim は対話的だから起動できない」とは答えない。**
- 人間が insert / visual mode の間は開かない（打鍵が diffview 右側の実ファイルへ入るため）。1 行報告して終わるので、再試行しない。
- 人間のフォーカスは動かさない。開いたら「作業 WS `work/<slug>` に開きました（`Ctrl+s w` で移れます）」と 1 行添える。
- untracked は既定では diffview に出ない（diffview が commit と作業ツリーの比較では列挙しないため）。件数と一覧を stderr に出すので、報告に含める。
- 失敗しても 1 行報告して先へ進む。gate の待ち方は変えない。作業 WS の後片付けもしない。
- 使うのは人間の窓口のセッション（main）だけ。worker / reviewer は呼ばない（呼ぶと自分用の作業 WS ができる）。

## 集中レビュー（明示依頼時だけ）

「集中レビューで開いて」「重点的に見る所を選んで」など**人間が頼んだ時だけ**行う。Focus は Full diff の置き換えではない。diff は常に全体を開き、Focus は「どこを重点的に見るか」の目印として重ねるだけにする。Focus から外れた変更を「レビュー不要」とは書かない。

1. `nvim-review-open` に渡すのと同じ base を決める（`--base` を省くなら default branch との merge-base）。
2. `git -c core.quotePath=false diff --no-ext-diff --name-only <base>` で変更ファイルを全部挙げ、`git diff --no-ext-diff <base> -- <file>` をファイルごとに**全部**読む。必要なら周辺コードや呼び出し元も読む。読み切れなかったファイル（巨大・バイナリ・生成物）は読んだことにしない。
3. 変更の意味から、重点的に見るべき範囲を選ぶ。観点は、バグが入りやすいロジック変更、API / interface / データモデル、concurrency / transaction / state / error handling、security、後方互換性や既存挙動、テスト不足、小さく見えて波及が大きい変更。行数・拡張子・ディレクトリは判断材料にとどめ、それだけで選ばない。件数は絞る（目安は全体の要点が掴める数）。
4. `.review/focus.json` に書く（`.review/` が無ければ作る。既存の focus.json は上書きする）。`diff_sha256` は `git -c core.quotePath=false diff --no-ext-diff --no-color <base> | sha256sum` の値（Neovim 側が同じコマンドで照合する）。
5. `~/.agents/skills/nvim-review/scripts/nvim-review-open --base <base>` を実行する。
6. 人間への報告は、Focus の件数、未評価ファイル（`read_files` に入れなかったもの）、Neovim での見方（下）だけにする。Focus 外のファイルも Full diff で確認が要ると 1 行添える。

```json
{
  "base": "<base の commit sha>",
  "diff_sha256": "<sha256>",
  "read_files": ["diff を実際に読んだ変更ファイル (repo 相対)"],
  "skipped": [{ "file": "読まなかったファイル", "why": "生成物で 4000 行" }],
  "items": [
    {
      "file": "repo 相対パス",
      "start_line": 120,
      "end_line": 164,
      "reasons": ["error handling changed", "public API changed"],
      "note": "なぜここを見るべきかを 1 文で"
    }
  ]
}
```

- `items` は優先度の高い順に並べる。`start_line` / `end_line` は**作業ツリー側（新しい版）**の行番号で、hunk か関数程度の範囲にする。削除だけのファイルなど新しい版に行が無い時は、行を省いてファイル単位にする。
- `reasons` は短い英語タグを 1〜3 個（例: `business logic change` / `error handling changed` / `cross-module impact` / `public API changed` / `insufficient tests` / `concurrency risk` / `security` / `backward compatibility`）。`note` は日本語で 1 文。
- untracked file は diff に出ない。`--intent-to-add` を使わない限り `read_files` にも `items` にも入れず、報告で触れる。

Neovim 側では `<leader>rf` で Focus 一覧（理由付き）を開き、選ぶと diffview 上の該当箇所へ移る。作業ツリー側のバッファでは Focus 範囲に `F` の印と理由が出る。一覧のタイトルには「Focus 対象ファイル数 / 全変更ファイル数」「未評価の数」「確認済みの数」（file panel の `w` で付ける review mark）が出て、未評価ファイルも同じ一覧に並ぶ。選定後に diff が変わっていれば「古い」と出るので、その時は選び直す。

## 見た後

差分に指摘を付けるのは Neovim 側の `<leader>rc` / `rm` / `rq`（`.review/review_comments.yaml` に溜まる）。溜まった指摘への対応は `review-respond` が担当する。この skill はそこまで踏み込まない。
