# README の文体

README の読み手は、自分に関係があるかを判断し、手を動かす人。通読されず、見出しとコードブロックを拾い読みされる前提で書く。

## 日英共通

| 規則 | 理由 |
|---|---|
| 1 行説明と概要で「何か」を言い切る。キャッチコピーや形容（「強力な」「シンプルな」）を使わない | 読み手は 1 画面目で関係があるか判断する |
| 手順は番号付きリスト、手順以外の列挙は箇条書き、項目と値の対応は表 | 拾い読みで構造が分かる |
| コマンド・パス・識別子・環境変数はコード表記にする。コマンドはコピーしてそのまま動く形（プロンプト記号 `$` を付けない） | コピペの失敗を防ぐ |
| 期待する結果を書く（「`ok` が返れば成功」） | 読み手が成否を判断できる |
| 前提・条件は指示の前に書く（「Docker が動いている状態で、次を実行する」） | 実行してから前提を知ることを防ぐ |
| リンク文字列は行き先が分かる言葉にする（「こちら」「here」にしない） | リンクだけを拾い読みしても意味が通る |
| 画像には代替テキストを付ける | 画像が表示されない環境でも読める |
| 同じ内容を README と別文書の両方に書かない。詳細は別文書に置いてリンクする | 片方だけ更新されて食い違う |
| 太字で強調しない。構造（見出し・表・順序）で示す | 太字が増えると何も目立たなくなる |

## 日本語

- 常体で書く（「〜する」「〜できる」）。です・ます調にしない。ただし既存の README が敬体なら、書き直しの時も敬体を保つ。
- 1 文 1 メッセージ。60 字を超える文は割る。
- 「〜することができます」→「〜できる」、「〜を行う」→ 動詞で言う（「設定を行う」→「設定する」）。
- 「〜と考えられます」「〜になります」で断定を弱めない。確かめていないことは書かないか TODO にする。
- 英単語を和文に中途半端に混ぜない。原文のままにするのは技術名・コマンド・API 名・エラー文だけ。
- 見出しは名詞で止める（「インストール」「環境変数」）。

## English

Google developer documentation style guide の要点に揃える。

- Address the reader as "you". Avoid "we".
- Use active voice and present tense.
- Use sentence case for headings ("Quick start", not "Quick Start").
- Start each procedure step with an imperative verb ("Run", "Set").
- Put conditions before instructions ("If you use Docker, run ...").
- Use American English spelling and the serial comma.

## 点検表

書き終えたら次を確かめる。

- [ ] 1 行説明だけで何をするものか分かる
- [ ] Quick start のコマンドが repo の入口（Makefile・package scripts など）に実在する
- [ ] 推測で書いた値が無い（確かめられない値は `<!-- TODO: 〜を確認 -->`）
- [ ] 骨格の順序どおりで、該当しない節は見出しごと省いている
- [ ] 相対リンクの参照先が repo にある
- [ ] 「強力」「簡単に」「シームレス」などの形容、両論併記、同じ内容の繰り返しが無い

## 参考

- [Make a README](https://www.makeareadme.com/) — 節の候補と、それぞれに何を書くか
- [Standard Readme](https://github.com/RichardLitt/standard-readme/blob/main/spec.md) — 節の順序と必須・任意の区別
- [Google developer documentation style guide](https://developers.google.com/style/highlights) — 英語の文体
- [Diátaxis](https://diataxis.fr/) — チュートリアル・手順・リファレンス・説明を分け、README は入口として各文書へ案内する
