# steps.json の書式

## 全体

| キー | 型 | 必須 | 既定 | 意味 |
|---|---|---|---|---|
| `url` | string | 必須 | – | 録画を始める画面。ここを開いてから録画を始める |
| `viewport` | `{ "width", "height" }` | – | `{1280, 720}` | ブラウザの表示サイズ。16:9 以外は合成時に黒帯で収める |
| `title` | string | – | なし | タイトルカードと終了カードの見出し。無ければ両カードを出さない |
| `subtitle` | string | – | なし | カードの副題 |
| `intro_caption` | string | – | なし | 最初の操作までの間に出す説明の字幕 |
| `intro_hold` | ms | – | 5000 | 録画開始から最初の操作までの待ち |
| `steps` | array | 必須 | – | 操作の一覧。空は不可 |

## steps[]

| キー | 型 | 必須 | 既定 | 意味 |
|---|---|---|---|---|
| `action` | `click` / `type` / `hover` / `select` | 必須 | – | 操作 |
| `sel` | string | 必須 | – | 対象の要素。下の「要素の指定」 |
| `value` | string | `type` / `select` で必須 | – | `type` は入力する文字列（1 文字ずつ 160ms 間隔で打つ）、`select` は選ぶ option の表示名 |
| `caption` | string | – | なし | この操作の字幕。無ければ字幕を出さない（番号も飛ぶ） |
| `zoom` | bool | – | false | 操作位置へズームする。`hover` にも効く |
| `wait` | ms（0 以上） | – | 4500 | 操作の後、次の操作までの待ち。テンポはこれで決まる |
| `scroll` | bool | – | false | 操作の前に要素を画面内へスクロールする（パネル内の下の方の項目など） |
| `expect` | string | – | なし | 操作と `wait` の後、URL にこの文字列が含まれていなければ失敗にする |
| `chapter` | string | – | なし | この手順から新しい章を始める。1 つも無ければチャプターは作らない |

`hover` には波紋を出さず、枠とズームだけを付ける。

## 要素の指定

- `xpath=` が確実。agent-browser の座標取得（`get box`）は `role=` や `text=` を受け付けない。
  - ボタン: `xpath=//button[normalize-space()='探す']`
  - ラベルで囲まれたラジオ: `xpath=//label[normalize-space()='紙の本']`
  - aria-label: `xpath=//select[@aria-label='並び']`
  - 同じものが複数あるなら番号を付ける: `xpath=(//button[normalize-space()='+3'])[1]`
- CSS セレクタも使える（`a[href="/books/1"]`）。
- 複数一致した時は最初の要素を操作する。見つからなければその手順で失敗する。
- `snapshot -i` の `@e1` などの ref は録画のたびに変わるので使わない。

## 失敗を検出する書き方

- 画面が遷移する click には `expect` を付ける。2 行に折り返したリンクは中心が要素の外に落ち、click が成功と表示されても遷移しないことがある。
- 遷移しない操作（タブ、パネル、絞り込み）は録画後のフレーム確認（SKILL.md の手順 5）で確かめる。

## 例

```json
{
  "url": "http://localhost:5174/",
  "title": "Book Shelf｜本を探す",
  "subtitle": "文で探す・条件で絞る・まとめてカートへ",
  "intro_caption": "「本を探す」では、店の本を文と条件で探せる",
  "steps": [
    {"action": "type", "sel": "xpath=//input[@aria-label='探したい本を文で入力']", "value": "雨の夜に一人で読める短い推理小説", "caption": "探したい本を、ふだんの言葉で入力する", "zoom": true, "chapter": "文で探す"},
    {"action": "click", "sel": "xpath=//button[normalize-space()='探す']", "caption": "「探す」で関連度の高い順に並ぶ", "wait": 5000},
    {"action": "click", "sel": "xpath=//button[normalize-space()='条件']", "caption": "「条件」で、分野・著者・出版社などを指定できる", "wait": 5000, "chapter": "条件で絞り込む"},
    {"action": "select", "sel": "xpath=//h3[normalize-space()='出版社']/following::select[1]", "value": "example-books", "scroll": true, "caption": "出版社を選ぶと、その場で絞り込まれる", "zoom": true},
    {"action": "click", "sel": "xpath=//button[contains(normalize-space(),'カートへ')]", "caption": "「カートへ」で、選んだ本をカートに入れる", "wait": 6000, "expect": "/cart", "chapter": "選んでカートへ"}
  ]
}
```

## 出力

| ファイル | 作るもの | 中身 |
|---|---|---|
| `raw.webm` | record.mjs | 加工前の録画（失敗した時はそこまで） |
| `timeline.json` | record.mjs | 各手順の時刻・要素の座標・字幕・章。失敗した時は `failed: {step, error}` が付き、compose.mjs は合成を拒否する |
| `demo.mp4` | compose.mjs | 完成した動画（章があればチャプター情報付き） |
| `demo.gif` | compose.mjs `--gif` | 800px / 10fps |
| `chapters.txt` | compose.mjs | 章がある時だけ |
| `.compose/` | compose.mjs | 合成の作業用（HyperFrames のプロジェクト）。消してよい |

record.mjs は開始時に `raw.webm` / `timeline.json` を、compose.mjs は開始時に `demo.mp4` / `demo.gif` / `chapters.txt` / `.compose/` を消してから作り直す。
