---
name: web-publish
description: dev server・Web ページ・画面を LAN と tailscale の他の端末から開けるよう 0.0.0.0 で公開し、URL を報告する。「Webページ公開して」「LAN で見せて」「スマホから見たい」「tailscale で見られるように」で使う。画面を見せる問いに URL を付ける時も使う。
---

# Web Publish

dev server や静的ページを、認証なしのまま LAN（Wi-Fi 含む）と tailnet に出す。行うのは、頼まれた時と、ユーザーに画面を見せる問い・報告に URL を付ける時（ユーザーは別の端末から開く）。それ以外の起動は localhost のままにする。impeccable など、他の skill が dev server を使う動作は変えない。

## 起動語の見分け

- Web・ページ・画面・dev server・LAN・tailscale を伴う「公開して」「LAN で見せて」等はこの skill。
- 単独の「公開して」は文脈で決める。直前の話題が画面ならこの skill。

## 手順

1. **既に起動中か確かめる**: `ss -ltnp` で対象プロジェクトの dev server を探し、PID の cwd（`readlink /proc/<PID>/cwd`）とコマンドラインで、どの worktree のものかを見る。「このセッションが起動したもの」は、このセッションが背景で起動して PID を控えたもの（またはその子孫。`ss` に出るのは子の node のことがある）に限る。
   - cwd が今の worktree の外にあるもの（他の worktree・他のセッションの作業）: listen 先によらず止めず、その URL も報告しない。別の port で、このセッションの分を 2 の形で起動する。
   - cwd が今の worktree で、`0.0.0.0`（または `*`）で listen している: 起動者によらず起動し直さず、その port で 3 へ進む。
   - cwd が今の worktree で、`127.0.0.1` / `localhost` で listen しているもの:
     - このセッションが起動したもの: 止めて、同じ port で 2 の形で起動し直す。
     - それ以外（手で起動した等）: 止めず、別の port で 2 の形で起動する。
2. **0.0.0.0 で起動する**: 背景で起動し、PID を控える。port はユーザーの指定があればそれ、無ければ道具の既定。使用中なら次の空き port にする。
   | 道具 | bind の指定 |
   |---|---|
   | vite | `pnpm exec vite --host 0.0.0.0 --port <port> --strictPort`（npm なら `npx vite ...`）。`pnpm dev -- --host ...` は `--` ごと vite に渡り、host と port が無視される |
   | next | `pnpm exec next dev -H 0.0.0.0 -p <port>`（npm なら `npx next dev ...`） |
   | 静的ファイル | `python3 -m http.server <port> --bind 0.0.0.0 --directory <dir>`。`<dir>` は成果物の dir（`dist` 等）に限り、プロジェクトの root は渡さない（一覧表示で `.env` や `.git` まで見えるため） |

   bind の指定が分からない道具は、推測で起動せずユーザーに確かめる。
3. **IP を取る**: 毎回取り直す（DHCP で変わりうる）。
   - LAN: デフォルトルートの NIC の IP。`ip -4 route get 1.1.1.1` の `src` の値。
   - tailscale: `tailscale ip -4`。
   - 取れない側（tailscale が落ちている、デフォルトルートが無い等）は「取得できず」とし、URL を作らない。
4. **届くか確かめる**: 自機から両 URL へ `curl -s -o /dev/null -w '%{http_code}' http://<IP>:<port>/` を実行し、HTTP status を控える。他の端末から届くかは確かめられないので「未確認」と書く。
5. **報告する**:
   ```
   公開しました（認証なし。同じ LAN と tailnet の端末から見えます）
   - LAN:       http://<LAN IP>:<port>/        （自機から HTTP <status>）
   - tailscale: http://<tailscale IP>:<port>/  （自機から HTTP <status>）
   他の端末からの到達は未確認です。
   止める: kill <PID>
   ```
   `止める:` の行は、このセッションが起動したサーバーの時だけ付ける。`<PID>` は listen している子のプロセスまで止まるもの（控えた PID が `pnpm exec` 等の親なら、`ss -ltnp` に出た子の PID も並べる）にする。既に起動していたものを使った時は、誰が起動したものかを書く。
   MagicDNS 名（`*.ts.net`）は案内しない。vite の host check で弾かれうるため、IP の URL だけにする。

## やらないこと

- `tailscale serve` は使わない。端末に既にある serve の設定を上書きしうる。
- 他のセッション・他の worktree が起動したサーバーを止める。
- 公開を頼まれた時と、画面を見せる問い・報告に URL を付ける時のほかに、0.0.0.0 で起動する。
