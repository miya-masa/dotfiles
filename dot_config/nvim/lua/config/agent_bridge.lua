-- Neovim -> Agent の橋渡し。
--
-- Claude Code / Codex のペインへ、今見ている場所やレビュー指摘を投入する。
-- 送り先は、作業用 WS の nvim ならその WS を作った main、それ以外は同じ
-- workspace の agent。Agent の起動・一覧・状態表示は herdr の
-- サイドバーの仕事なので、ここには持ち込まない（持つのは「送る」1 方向だけ）。
--
-- 逆方向（Agent -> Neovim）は Agent 側が nvim-review skill の nvim-review-open を呼び、
-- config/options.lua が listen している RPC socket 経由で diffview を開く。

local M = {}

--- herdr CLI はエラー時に exit 1 を返し、stderr へ
--- `{"error":{"code":...,"message":...},"id":...}` を 1 行出す。生の JSON を
--- そのまま notify に流すと読めないので message だけ取り出す。
---@param args string[]
---@return string|nil stdout
---@return string|nil error
local function herdr(args)
  local cmd = { "herdr" }
  vim.list_extend(cmd, args)
  local result = vim.system(cmd, { text = true }):wait()

  if result.code ~= 0 then
    local stderr = vim.trim(result.stderr or "")
    local ok, decoded = pcall(vim.json.decode, stderr)
    if ok and type(decoded) == "table" and type(decoded.error) == "table" and decoded.error.message then
      return nil, decoded.error.message
    end
    return nil, stderr ~= "" and stderr or "herdr command failed"
  end

  return vim.trim(result.stdout or ""), nil
end

---@param args string[]
---@return string|nil stdout
local function git(args)
  local root = M.repo_root()
  if not root then
    return nil
  end
  local cmd = { "git", "-C", root }
  vim.list_extend(cmd, args)
  local result = vim.system(cmd, { text = true }):wait()
  if result.code ~= 0 then
    return nil
  end
  return vim.trim(result.stdout or "")
end

--- 現在のバッファが属する Git worktree の root
---@return string|nil
function M.repo_root()
  local name = vim.api.nvim_buf_get_name(0)
  local start = (name ~= "" and not name:match("^%a[%w+.-]*://")) and vim.fs.dirname(name) or vim.uv.cwd()
  local root = vim.fs.root(start, ".git")
  return root and vim.fs.normalize(root) or nil
end

--- default branch との merge-base。diff の起点。
---@return string|nil
function M.base_rev()
  local head = git({ "symbolic-ref", "--quiet", "refs/remotes/origin/HEAD" })
  local candidates = {}
  if head then
    table.insert(candidates, (head:gsub("^refs/remotes/", "")))
  end
  vim.list_extend(candidates, { "origin/main", "origin/master", "main", "master" })

  for _, candidate in ipairs(candidates) do
    local base = git({ "merge-base", candidate, "HEAD" })
    if base and base ~= "" then
      return base
    end
  end
  return nil
end

--- 作業用 WS（sebas ws）の nvim なら、その WS を持つ main ペインの id。
--- 記録は resume で main のペインが変わると付け替わるので、起動時の env より優先する。
---@return string|nil
local function owner_pane_id()
  local ws = vim.env.HERDR_WORKSPACE_ID
  if ws and ws ~= "" and vim.fn.executable("sebas") == 1 then
    local result = vim.system({ "sebas", "ws", "show", "--workspace", ws }, { text = true }):wait()
    if result.code == 0 then
      local ok, record = pcall(vim.json.decode, result.stdout or "")
      if ok and type(record) == "table" and record.owner_pane_id then
        return record.owner_pane_id
      end
    end
  end
  local env = vim.env.NVIM_AGENT_PANE
  return env ~= "" and env or nil
end

--- 盤（sebas）が開いた差分レビューのタブなら、問いを出した main のペイン id。
--- 盤はタブに `vim.t.sebas_review = { ledger = <台帳のパス>, worktree = <パス> }` を置く。
--- resume で main のペインが変わるので、押した時に台帳を読む。
--- 差分レビューのタブでない時は nil、台帳から引けない時は false。
---@return string|false|nil
local function review_owner()
  local review = vim.t.sebas_review
  if type(review) ~= "table" or not review.ledger then
    return nil
  end
  local ok, lines = pcall(vim.fn.readfile, review.ledger)
  if not ok then
    return false
  end
  local decoded, record = pcall(vim.json.decode, table.concat(lines, "\n"))
  if decoded and type(record) == "table" and type(record.pane) == "string" and record.pane ~= "" then
    return record.pane
  end
  return false
end

--- 送り先の agent ペインを列挙する（自分自身は除く）。作業用 WS なら main の 1 つだけ。
--- 盤の差分レビューのタブなら、問いを出した main の 1 つだけ（盤と同じ WS のセバスへは送らない）。
---@return table[] panes
---@return boolean reported 空の理由を通知済みか
local function agent_panes()
  local review = review_owner()
  if review == false then
    vim.notify("差分レビューの送り先の main を台帳から引けません", vim.log.levels.ERROR)
    return {}, true
  end
  local owner = review or owner_pane_id()
  if owner then
    local out = herdr({ "pane", "get", owner })
    local ok, decoded = pcall(vim.json.decode, out or "")
    local pane = ok and vim.tbl_get(decoded, "result", "pane") or nil
    if not pane or pane.agent == nil then
      vim.notify(("送信先の main が居ません (%s)"):format(owner), vim.log.levels.ERROR)
      return {}, true
    end
    return { pane }, false
  end

  local ws = vim.env.HERDR_WORKSPACE_ID
  if not ws or ws == "" then
    return {}, false
  end

  local out, err = herdr({ "pane", "list", "--workspace", ws })
  if not out then
    vim.notify(("herdr pane list failed: %s"):format(err or "unknown"), vim.log.levels.ERROR)
    return {}, true
  end

  local ok, decoded = pcall(vim.json.decode, out)
  if not ok then
    return {}, false
  end

  return vim.tbl_filter(function(pane)
    return pane.agent ~= nil and pane.pane_id ~= vim.env.HERDR_PANE_ID
  end, vim.tbl_get(decoded, "result", "panes") or {}), false
end

--- 貼った先で続きを書けるようフォーカスも移す。herdr CLI の `pane focus` は
--- 方向指定しか受け取らないので socket API を直接叩く。作業用 WS から main へ
--- 送った時は、pane.focus が main の workspace へ切り替える（実測）。
---@param pane_id string
local function focus_pane(pane_id)
  vim.system({ vim.env.HOME .. "/.local/libexec/herdr-api", "pane.focus", vim.json.encode({ pane_id = pane_id }) }, { text = true }):wait()
end

---@param pane table
---@param text string
---@param submit boolean 送信まで確定するか
local function deliver(pane, text, submit)
  -- context は貼るだけにする。`agent prompt` は本文と Enter を atomically 送る
  -- ので、@file だけが独り歩きして agent が動き出してしまう。続きの指示を
  -- 書き足せるよう、貼る側は Enter を送らない `pane send-text` を使う。
  local args = submit and { "agent", "prompt", pane.pane_id, text }
    or { "pane", "send-text", pane.pane_id, text }

  local _, err = herdr(args)
  if err then
    vim.notify(("failed to send to %s: %s"):format(pane.agent, err), vim.log.levels.ERROR)
    return
  end

  -- 盤の差分レビューのタブからは、盤で続けて読めるようフォーカスを動かさない
  if not vim.t.sebas_review then
    focus_pane(pane.pane_id)
  end
  vim.notify(
    ("%s %s (%s)"):format(submit and "submitted to" or "pasted into", pane.agent, pane.pane_id),
    vim.log.levels.INFO
  )
end

--- agent ペインへテキストを渡す。複数居れば選ばせる。
---@param text string
---@param submit? boolean 既定は false（貼るだけ）
function M.send(text, submit)
  local panes, reported = agent_panes()

  if #panes == 0 then
    if not reported then
      vim.notify("no agent pane in this herdr workspace", vim.log.levels.WARN)
    end
    return
  end

  if #panes == 1 then
    deliver(panes[1], text, submit or false)
    return
  end

  vim.ui.select(panes, {
    prompt = submit and "Submit to agent:" or "Paste into agent:",
    format_item = function(pane)
      return ("%s  %s  [%s]"):format(pane.pane_id, pane.agent, pane.agent_status or "?")
    end,
  }, function(choice)
    if choice then
      deliver(choice, text, submit or false)
    end
  end)
end

--- 現在ファイルの repo 相対パス
---@return string|nil
local function relative_path()
  local name = vim.api.nvim_buf_get_name(0)
  if name == "" or name:match("^%a[%w+.-]*://") then
    return nil
  end
  local root = M.repo_root()
  local file = vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
  return root and vim.fs.relpath(root, file) or file
end

--- 選択範囲を `@file#Lstart-Lend` で送る。normal モードではカーソル行を送る。
--- 文字単位の選択は、開始行と終了行の列 (文字位置、1 始まり) を `(col a-b)` で添える。
function M.send_selection()
  local path = relative_path()
  if not path then
    vim.notify("this buffer has no file to send", vim.log.levels.WARN)
    return
  end

  -- normal モードでは "v" もカーソル位置を返すので、行は 1 行になる
  local first = { vim.fn.line("v"), vim.fn.charcol("v") }
  local last = { vim.fn.line("."), vim.fn.charcol(".") }
  if first[1] > last[1] or (first[1] == last[1] and first[2] > last[2]) then
    first, last = last, first
  end

  local text = ("@%s#L%d-%d "):format(path, first[1], last[1])
  if vim.fn.mode() == "v" then
    -- `v$` は行の文字数 + 1 を返すので、最後の文字に切り詰める
    local function col(pos)
      return math.min(pos[2], math.max(vim.fn.strchars(vim.fn.getline(pos[1])), 1))
    end
    text = text .. ("(col %d-%d) "):format(col(first), col(last))
  end
  M.send(text)
end

--- 現在ファイルを `@file` で送る
function M.send_file()
  local path = relative_path()
  if not path then
    vim.notify("this buffer has no file to send", vim.log.levels.WARN)
    return
  end
  M.send("@" .. path .. " ")
end

--- base からの変更ファイル一覧を送る
function M.send_changed_files()
  local base = M.base_rev()
  if not base then
    vim.notify("failed to resolve the base revision", vim.log.levels.WARN)
    return
  end

  -- quotePath 既定 (true) だと非 ASCII のパスが "\346\227\245..." で出るので切る。
  -- untracked は diff に出ないので別に足す (agent は新規ファイルを足しがち)。
  local tracked = git({ "-c", "core.quotePath=false", "diff", "--name-only", base }) or ""
  local untracked = git({ "-c", "core.quotePath=false", "ls-files", "--others", "--exclude-standard" }) or ""

  local files = {}
  for _, path in ipairs(vim.split(tracked .. "\n" .. untracked, "\n")) do
    if path ~= "" then
      table.insert(files, "@" .. path)
    end
  end
  if #files == 0 then
    vim.notify("no changes against the base", vim.log.levels.INFO)
    return
  end
  M.send(table.concat(files, " ") .. " ")
end

--- .review に溜めた指摘への対応を依頼する
function M.request_review_response()
  -- 盤の差分レビューのタブでは、左窓やファイル一覧からでも MR の worktree を指す
  local review = vim.t.sebas_review
  local root = (type(review) == "table" and review.worktree) or M.repo_root()
  if not root then
    vim.notify("not inside a Git worktree", vim.log.levels.WARN)
    return
  end

  local review_file = vim.fs.joinpath(root, ".review", "review_comments.yaml")
  if not vim.uv.fs_stat(review_file) then
    vim.notify("no review comments yet (.review/review_comments.yaml)", vim.log.levels.WARN)
    return
  end

  -- これは完結した依頼なので、貼るだけでなく送信まで確定する。
  if vim.t.sebas_review then
    -- 盤から来た指摘は手元で閉じ、直した差分は承認の問いの出し直しで見る（sebas の差分レビュー）
    M.send(
      ("review-respond で %s の pending なレビュー指摘に対応してください。"):format(review_file)
        .. "盤から来た指摘なので MR の discussion には投稿せず、手元で閉じてください。"
        .. "対応は次の承認の問いに指摘ごとに並べてください。"
        .. "直しの commit・push は確認せずに行い、直した差分は新しい head の承認の問いで出し直してください。",
      true
    )
    return
  end
  M.send("review-respond で .review/review_comments.yaml の pending なレビュー指摘に対応してください。", true)
end

--- base..作業ツリー の diffview を開く（Agent が開くのと同じ範囲）
function M.open_review_diff()
  local base = M.base_rev()
  if not base then
    vim.notify("failed to resolve the base revision", vim.log.levels.WARN)
    return
  end

  -- パスに空白が入ると ex コマンドの引数分割で壊れるので escape する。
  local root = M.repo_root()
  vim.cmd(("DiffviewOpen %s%s"):format(base, root and (" -C" .. vim.fn.fnameescape(root)) or ""))
end

return M
