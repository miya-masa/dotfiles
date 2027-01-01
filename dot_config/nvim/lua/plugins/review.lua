local M = {}

local categories = {
  must = true,
  imo = true,
  q = true,
}

local context_line_count = 2

---@param root string
---@param args string[]
---@return string|nil output
---@return string|nil error
local function git(root, args)
  local cmd = { "git", "-C", root }
  vim.list_extend(cmd, args)
  local result = vim.system(cmd, { text = true }):wait()
  if result.code ~= 0 then
    return nil, vim.trim(result.stderr or "git command failed")
  end
  return vim.trim(result.stdout or ""), nil
end

--- Resolve the absolute file path and its Git worktree root
---@return table|nil target
---@return string|nil error
local function get_target()
  local bufnr = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(bufnr)
  -- diff ビューアの base 側バッファは URI scheme (diffview:// 等) で弾かれる。
  -- Diffview の右側（作業ツリー側）は buftype が空の実ファイルバッファなので
  -- そのまま通る。差分を見ながらのレビューは右側で行う。
  if name == "" or vim.bo[bufnr].buftype ~= "" or name:match("^%a[%w+.-]*://") then
    return nil, "Review comments can only be added to working-tree files (in Diffview, use the right-hand side)"
  end

  if vim.bo[bufnr].modified then
    return nil, "Save the file before adding a review comment"
  end

  local file = vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
  local review_root = vim.fs.root(file, ".git")
  if not review_root then
    return nil, "Review comments require a file inside a Git worktree"
  end

  local relative_file = vim.fs.relpath(review_root, file)
  if not relative_file then
    return nil, "Failed to resolve the review file relative to its worktree"
  end

  local head_sha, head_err = git(review_root, { "rev-parse", "HEAD" })
  if not head_sha then
    return nil, ("Failed to resolve Git HEAD: %s"):format(head_err or "unknown error")
  end

  local file_blob, blob_err = git(review_root, { "hash-object", "--", relative_file })
  if not file_blob then
    return nil, ("Failed to hash the review file: %s"):format(blob_err or "unknown error")
  end

  return {
    bufnr = bufnr,
    file = file,
    display_file = relative_file,
    relative_file = relative_file,
    review_root = vim.fs.normalize(review_root),
    capture_head_sha = head_sha,
    capture_file_blob = file_blob,
  }
end

---@param target table
---@param start_line integer
---@param end_line integer
---@return table
local function snapshot_range(target, start_line, end_line)
  local line_count = vim.api.nvim_buf_line_count(target.bufnr)
  local before_start = math.max(0, start_line - context_line_count - 1)
  local after_end = math.min(line_count, end_line + context_line_count)

  return {
    reviewed_text = table.concat(vim.api.nvim_buf_get_lines(target.bufnr, start_line - 1, end_line, false), "\n"),
    context_before = vim.api.nvim_buf_get_lines(target.bufnr, before_start, start_line - 1, false),
    context_after = vim.api.nvim_buf_get_lines(target.bufnr, end_line, after_end, false),
  }
end

--- Get range from Normal mode cursor position
---@return table|nil range
---@return string|nil error
function M.get_range_normal()
  local target, err = get_target()
  if not target then
    return nil, err
  end

  local pos = vim.api.nvim_win_get_cursor(0)
  local range = {
    file = target.file,
    display_file = target.display_file,
    relative_file = target.relative_file,
    review_root = target.review_root,
    capture_head_sha = target.capture_head_sha,
    capture_file_blob = target.capture_file_blob,
    start_line = pos[1],
    start_col = pos[2] + 1,
    end_line = pos[1],
    end_col = pos[2] + 1,
  }
  return vim.tbl_extend("force", range, snapshot_range(target, range.start_line, range.end_line))
end

--- Get range from Visual mode selection
---@return table|nil range
---@return string|nil error
function M.get_range_visual()
  local target, err = get_target()
  if not target then
    return nil, err
  end

  local sl = vim.fn.line("v")
  local sc = vim.fn.col("v")
  local el = vim.fn.line(".")
  local ec = vim.fn.col(".")
  if sl > el or (sl == el and sc > ec) then
    sl, sc, el, ec = el, ec, sl, sc
  end
  local range = {
    file = target.file,
    display_file = target.display_file,
    relative_file = target.relative_file,
    review_root = target.review_root,
    capture_head_sha = target.capture_head_sha,
    capture_file_blob = target.capture_file_blob,
    start_line = sl,
    start_col = sc,
    end_line = el,
    end_col = ec,
  }
  return vim.tbl_extend("force", range, snapshot_range(target, range.start_line, range.end_line))
end

---@param dir string
---@param callback fun(): nil
---@return boolean ok
---@return string|nil reason "busy"|"error"|nil
local function with_review_lock(dir, callback)
  local lock_dir = vim.fs.joinpath(dir, ".lock")
  -- 既存の .lock ディレクトリに対する mkdir は 0 を返さず Vim:E739 を投げる。
  local mkdir_ok, mkdir_result = pcall(vim.fn.mkdir, lock_dir)
  if not mkdir_ok or mkdir_result ~= 1 then
    vim.notify(("Review data is busy; remove stale lock only after checking: %s"):format(lock_dir), vim.log.levels.ERROR)
    return false, "busy"
  end

  local ok, err = pcall(callback)
  vim.fn.delete(lock_dir, "d")
  if not ok then
    vim.notify(("Failed to save review comment: %s"):format(err), vim.log.levels.ERROR)
    return false, "error"
  end
  return true, nil
end

---@param filepath string
---@param content string
local function atomic_write(filepath, content)
  local tmp = ("%s.%d.%s.tmp"):format(filepath, vim.fn.getpid(), tostring(vim.uv.hrtime()))
  local f, open_err = io.open(tmp, "w")
  assert(f, open_err or "failed to open temporary review file")
  f:write(content)
  f:close()
  local ok, rename_err = os.rename(tmp, filepath)
  assert(ok, rename_err or "failed to replace review file")
end

--- Build a JSON object with the keys in the given order.
--- yq の load() は JSON をそのまま読むので、ここで決めた順序が YAML の
--- キー順になる。値は vim.json.encode に任せるので escape 漏れが無い。
---@param entries table[] {key, value} の並び
---@return string
local function ordered_json(entries)
  local parts = {}
  for _, kv in ipairs(entries) do
    table.insert(parts, ("%s:%s"):format(vim.json.encode(kv[1]), vim.json.encode(kv[2])))
  end
  return "{" .. table.concat(parts, ",") .. "}"
end

-- 既存 entry を保ったまま末尾へ 1 件足す。style の指定は 2 つとも必要:
--   * map / seq だけ block style に戻す (load した節は flow style で入る)。
--     scalar には触らない。触ると "123" のような値の引用符が外れて型が変わる。
--   * key の引用符を外す (見た目だけ)。
-- comment は読みやすさのため literal block を試みる。CR など block で表せない
-- 文字が入っていれば yq が double-quoted へ落とすので、壊れることはない。
local append_query = [[
.reviews = ((.reviews // []) + [load(strenv(REVIEW_ENTRY))])
| (.reviews[-1] | .. | select(tag == "!!map" or tag == "!!seq")) style=""
| (.reviews[-1] | .. | key) style=""
| .reviews[-1].comment style="literal"
]]

--- Save a review entry as YAML
---
--- 文字列連結で追記しない。review-respond の helper は PyYAML の safe_dump で
--- 全体を書き戻すのでリスト項目が column 0 に来る。固定インデントで足すと
--- そこで壊れる (`reviews: []` になった後、末尾に改行が無いファイル、
--- CR 混じりの comment も同様)。yq に構造として読ませて書き戻す。
---@param range table
---@param comment string
---@param category "must"|"imo"|"q"
function M.save_yaml(range, comment, category)
  assert(categories[category], "invalid review category")

  local dir = vim.fs.joinpath(range.review_root, ".review")
  local filepath = vim.fs.joinpath(dir, "review_comments.yaml")

  vim.fn.mkdir(dir, "p")

  local timestamp = os.date("%Y-%m-%dT%H:%M:%S%z")
  local entry_id = vim.fn.sha256(table.concat({
    range.file,
    timestamp,
    tostring(vim.uv.hrtime()),
    comment,
  }, "\0"))

  -- 貼り付けで混じる CR を落とす。escape されるので YAML は壊れないが、
  -- そのまま agent へ渡っても意味が無い。
  comment = (comment:gsub("\r\n?", "\n"))

  -- 順序は review-respond の SKILL.md が示す並びに合わせる。
  local entry_json = ordered_json({
    { "id", entry_id },
    { "file", range.file },
    { "relative_file", range.relative_file },
    { "category", category },
    { "status", "pending" },
    { "capture_head_sha", range.capture_head_sha },
    { "capture_file_blob", range.capture_file_blob },
    { "reviewed_text", range.reviewed_text },
    { "context_before", range.context_before },
    { "context_after", range.context_after },
    { "start_line", range.start_line },
    { "end_line", range.end_line },
    { "start_col", range.start_col },
    { "end_col", range.end_col },
    { "timestamp", timestamp },
    { "comment", comment },
  })

  if not with_review_lock(dir, function()
    local entry_path = ("%s.entry.%d.%s.json"):format(filepath, vim.fn.getpid(), tostring(vim.uv.hrtime()))
    local entry_file, entry_err = io.open(entry_path, "w")
    assert(entry_file, entry_err or "failed to open temporary review entry")
    entry_file:write(entry_json)
    entry_file:close()

    -- 空 / 不在なら空の document から始める。既存を読めないまま上書きしない。
    local source = filepath
    local seed_path = nil
    local current = io.open(filepath, "r")
    local existing = current and current:read("*a") or ""
    if current then
      current:close()
    end
    if vim.trim(existing) == "" then
      seed_path = entry_path .. ".seed.yaml"
      local seed = io.open(seed_path, "w")
      assert(seed, "failed to open temporary review seed")
      seed:write("reviews: []\n")
      seed:close()
      source = seed_path
    end

    local result = vim.system({ "yq", "-e", append_query, source }, {
      text = true,
      env = { REVIEW_ENTRY = entry_path },
    }):wait()

    os.remove(entry_path)
    if seed_path then
      os.remove(seed_path)
    end

    assert(
      result.code == 0 and vim.trim(result.stdout or "") ~= "",
      ("yq failed to update %s: %s"):format(filepath, vim.trim(result.stderr or "unknown error"))
    )
    atomic_write(filepath, result.stdout)
  end) then
    return
  end

  vim.notify(("Review comment saved [%s]"):format(category), vim.log.levels.INFO)
  require("config.review_view").refresh_root(range.review_root)
end

-- 人間の resolve / reopen は status と記録用の 2 キーだけを書き換える。
local resolve_query = [[
(.reviews[] | select(.id == strenv(REVIEW_ID)))
  |= (.status = "resolved" | .resolved_by = "human" | .resolved_at = strenv(REVIEW_AT))
]]
local reopen_query = [[
(.reviews[] | select(.id == strenv(REVIEW_ID))) |= (.status = "pending" | del(.resolved_by) | del(.resolved_at))
]]
local status_query = [[.reviews[] | select(.id == strenv(REVIEW_ID)) | .status // "pending"]]

--- Resolve / reopen a review entry loaded by config.review_view
--- GitLab の状態 (discussion_id / resolved_by) は見ない。GitLab はローカルの
--- やり取りを残す従属ログで、resolve / reopen はここでは GitLab の discussion
--- に触れない (D6, D15)。
---@param entry table
---@param resolve boolean
function M.set_resolved(entry, resolve)
  local raw = entry.raw
  if type(raw.id) ~= "string" or raw.id == "" then
    vim.notify("This review entry has no id (legacy); run review-respond migrate-legacy first", vim.log.levels.ERROR)
    return
  end

  local dir = vim.fs.joinpath(entry.root, ".review")
  local filepath = vim.fs.joinpath(dir, "review_comments.yaml")
  local env = { REVIEW_ID = raw.id, REVIEW_AT = os.date("%Y-%m-%dT%H:%M:%S%z") }
  if not with_review_lock(dir, function()
    -- 表示した後に AI が書き換えていたら、古い判断で上書きしない
    local current = vim.system({ "yq", "-e", status_query, filepath }, { text = true, env = env }):wait()
    assert(current.code == 0, ("review entry not found: %s"):format(raw.id))
    assert(vim.trim(current.stdout or "") == entry.status, "review entry changed after it was shown; check it again")

    local result = vim.system({ "yq", "-e", resolve and resolve_query or reopen_query, filepath }, {
      text = true,
      env = env,
    }):wait()
    assert(
      result.code == 0 and vim.trim(result.stdout or "") ~= "",
      ("yq failed to update %s: %s"):format(filepath, vim.trim(result.stderr or "unknown error"))
    )
    atomic_write(filepath, result.stdout)
  end) then
    return
  end

  vim.notify(("Review comment %s [%s]"):format(resolve and "resolved" or "reopened", entry.category), vim.log.levels.INFO)
  require("config.review_view").refresh_root(entry.root)
end

--- Resolve / reopen the review entry on the cursor line
---@param resolve boolean
function M.resolve_at_cursor(resolve)
  local candidates = vim.tbl_filter(function(e)
    return (e.status == "resolved") ~= resolve
  end, require("config.review_view").cursor_entries())
  if #candidates == 0 then
    vim.notify(("No review comment to %s on this line"):format(resolve and "resolve" or "reopen"), vim.log.levels.INFO)
    return
  end
  if #candidates == 1 then
    M.set_resolved(candidates[1], resolve)
    return
  end
  vim.ui.select(candidates, {
    prompt = resolve and "Resolve review comment" or "Reopen review comment",
    format_item = function(e)
      return ("[%s] %s"):format(e.category, (vim.trim(tostring(e.raw.comment or "")):match("^[^\n]*")))
    end,
  }, function(choice)
    if choice then
      M.set_resolved(choice, resolve)
    end
  end)
end

-- 表示後に status か thread の長さが変わっていないかだけを読む (書き込みはしない)。
local reply_check_query = [[
.reviews[] | select(.id == strenv(REVIEW_ID)) | {"status": (.status // "pending"), "len": ((.thread // []) | length)}
]]

-- thread の末尾に human の発言を足し、status を pending に戻す (resolved なら reopen を兼ねる)。
-- style の指定は append_query と同じ理由 (map/seq を block style に戻し、key の
-- 引用符を外す)。body は yq の double-quoted style で書く (D8): タブや CR を
-- 含んでいても helper の load_review_document と PyYAML の両方で読み直せる。
local reply_query = [[
(.reviews[] | select(.id == strenv(REVIEW_ID)))
  |= (.thread = ((.thread // []) + [load(strenv(REPLY_ENTRY))])
      | .status = "pending"
      | del(.resolved_by)
      | del(.resolved_at))
| ((.reviews[] | select(.id == strenv(REVIEW_ID)) | .thread[-1]) | .. | select(tag == "!!map" or tag == "!!seq")) style=""
| ((.reviews[] | select(.id == strenv(REVIEW_ID)) | .thread[-1]) | .. | key) style=""
| (.reviews[] | select(.id == strenv(REVIEW_ID)) | .thread[-1].body) style="double"
]]

--- Reply to a review entry loaded by config.review_view.
--- resolved entry への返信は reopen を兼ねる。GitLab の状態は見ない (D6, D7)。
---@param entry table
---@param body string
---@return boolean ok
---@return string|nil reason "no_id"|"stale"|"busy"|"error"|nil
function M.reply(entry, body)
  local raw = entry.raw
  if type(raw.id) ~= "string" or raw.id == "" then
    return false, "no_id"
  end

  -- 貼り付けで混じる CR を落とす (save_yaml と同じ)。trim は空判定にだけ使い、
  -- 保存する本文はここ以外で手を加えない。
  body = (body:gsub("\r\n?", "\n"))
  if vim.trim(body) == "" then
    return false, nil
  end

  local dir = vim.fs.joinpath(entry.root, ".review")
  local filepath = vim.fs.joinpath(dir, "review_comments.yaml")
  local at = os.date("%Y-%m-%dT%H:%M:%S%z")
  local expected_len = #(raw.thread or {})

  local stale = false
  local ok, lock_reason = with_review_lock(dir, function()
    local env = { REVIEW_ID = raw.id }
    local check = vim.system({ "yq", "-e", "-o=json", "-I=0", reply_check_query, filepath }, {
      text = true,
      env = env,
    }):wait()
    local current
    if check.code == 0 then
      local decode_ok, decoded = pcall(vim.json.decode, vim.trim(check.stdout or ""))
      if decode_ok then
        current = decoded
      end
    end
    if type(current) ~= "table" or current.status ~= entry.status or current.len ~= expected_len then
      -- 表示後に変わっていたので、失敗として通知せず呼び出し元へ upvalue で返す
      -- (with_review_lock の失敗通知と二重に出さない)。
      stale = true
      return
    end

    local entry_json = ordered_json({
      { "author", "human" },
      { "at", at },
      { "body", body },
    })
    local entry_path = ("%s.reply.%d.%s.json"):format(filepath, vim.fn.getpid(), tostring(vim.uv.hrtime()))
    local entry_file, entry_err = io.open(entry_path, "w")
    assert(entry_file, entry_err or "failed to open temporary reply entry")
    entry_file:write(entry_json)
    entry_file:close()

    local result = vim.system({ "yq", "-e", reply_query, filepath }, {
      text = true,
      env = vim.tbl_extend("force", env, { REPLY_ENTRY = entry_path }),
    }):wait()
    os.remove(entry_path)

    assert(
      result.code == 0 and vim.trim(result.stdout or "") ~= "",
      ("yq failed to update %s: %s"):format(filepath, vim.trim(result.stderr or "unknown error"))
    )
    atomic_write(filepath, result.stdout)
  end)

  if not ok then
    return false, lock_reason
  end
  if stale then
    return false, "stale"
  end

  vim.notify("Reply saved", vim.log.levels.INFO)
  require("config.review_view").refresh_root(entry.root)
  return true, nil
end

--- Open the reply input popup for one review entry
---@param entry table
function M.open_reply(entry)
  local raw = entry.raw
  if type(raw.id) ~= "string" or raw.id == "" then
    vim.notify("This review entry has no id (legacy); run review-respond migrate-legacy first", vim.log.levels.ERROR)
    return
  end

  local title = string.format(" Reply: %s L%d [%s] ", entry.rel, entry.start_line, entry.category)

  Snacks.win({
    title = title,
    title_pos = "center",
    footer = " <CR>: save  q: cancel ",
    footer_pos = "center",
    position = "float",
    relative = "editor",
    width = 80,
    height = 10,
    border = "rounded",
    backdrop = 60,
    enter = true,
    bo = {
      modifiable = true,
      filetype = "markdown",
    },
    wo = {
      wrap = true,
      linebreak = true,
    },
    keys = {
      ["<CR>"] = {
        function(self)
          local body = self:text()
          if vim.trim(body) == "" then
            self:close()
            return
          end
          local ok, reason = M.reply(entry, body)
          if ok then
            self:close()
            return
          end
          -- 失敗しても閉じずに本文を残す (D17)。
          if reason == "stale" then
            vim.notify(
              "This review entry changed after it was shown; yank the reply text and reopen it",
              vim.log.levels.WARN
            )
          elseif reason == "busy" then
            vim.notify("Review data is busy; wait a moment and press <CR> again", vim.log.levels.WARN)
          end
        end,
        desc = "Save",
        mode = "n",
      },
      q = "close",
    },
    on_win = function()
      vim.cmd("startinsert")
    end,
  })
end

--- Reply to the review entry on the cursor line
function M.reply_at_cursor()
  local candidates = require("config.review_view").cursor_entries()
  if #candidates == 0 then
    vim.notify("No review comment on this line", vim.log.levels.INFO)
    return
  end
  if #candidates == 1 then
    M.open_reply(candidates[1])
    return
  end
  vim.ui.select(candidates, {
    prompt = "Reply to review comment",
    format_item = function(e)
      return ("[%s] %s"):format(e.category, (vim.trim(tostring(e.raw.comment or "")):match("^[^\n]*")))
    end,
  }, function(choice)
    if choice then
      M.open_reply(choice)
    end
  end)
end

--- Open the review comment popup
---@param call_mode string "n" or "v"
---@param category? "must"|"imo"|"q"
function M.open(call_mode, category)
  category = category or "imo"
  assert(categories[category], "invalid review category")

  local range, err
  if call_mode == "v" then
    range, err = M.get_range_visual()
  else
    range, err = M.get_range_normal()
  end

  if not range then
    vim.notify(err or "Failed to resolve review target", vim.log.levels.ERROR)
    return
  end

  local title = string.format(
    " Review: %s L%d:%d-L%d:%d [%s] ",
    range.display_file,
    range.start_line, range.start_col,
    range.end_line, range.end_col,
    category
  )

  Snacks.win({
    title = title,
    title_pos = "center",
    footer = " <CR>: save  q: cancel ",
    footer_pos = "center",
    position = "float",
    relative = "editor",
    width = 80,
    height = 10,
    border = "rounded",
    backdrop = 60,
    enter = true,
    bo = {
      modifiable = true,
      filetype = "markdown",
    },
    wo = {
      wrap = true,
      linebreak = true,
    },
    keys = {
      ["<CR>"] = {
        function(self)
          local comment = vim.trim(self:text())
          if comment == "" then
            self:close()
            return
          end
          M.save_yaml(range, comment, category)
          self:close()
        end,
        desc = "Save",
        mode = "n",
      },
      q = "close",
    },
    on_win = function()
      vim.cmd("startinsert")
    end,
  })
end

return {
  "folke/snacks.nvim",
  _review = M,
  keys = {
    { "<leader>rc", function() M.open("n", "imo") end, desc = "Review Comment (imo)", mode = "n" },
    { "<leader>rc", function() M.open("v", "imo") end, desc = "Review Comment (imo)", mode = "v" },
    { "<leader>rm", function() M.open("n", "must") end, desc = "Review Comment (must)", mode = "n" },
    { "<leader>rm", function() M.open("v", "must") end, desc = "Review Comment (must)", mode = "v" },
    { "<leader>rq", function() M.open("n", "q") end, desc = "Review Comment (question)", mode = "n" },
    { "<leader>rq", function() M.open("v", "q") end, desc = "Review Comment (question)", mode = "v" },
    -- 読む側は lua/config/review_view.lua
    { "<leader>rl", function() require("config.review_view").pick() end, desc = "Review Threads (list)" },
    { "<leader>rv", function() require("config.review_view").show() end, desc = "Review Thread (view)" },
    { "]r", function() require("config.review_view").jump(1) end, desc = "Next Review Comment" },
    { "[r", function() require("config.review_view").jump(-1) end, desc = "Prev Review Comment" },
    { "<leader>rx", function() M.resolve_at_cursor(true) end, desc = "Resolve Review Comment" },
    { "<leader>rX", function() M.resolve_at_cursor(false) end, desc = "Reopen Review Comment" },
    { "<leader>rr", function() M.reply_at_cursor() end, desc = "Reply to Review Comment" },
    -- 集中レビューの一覧 (lua/config/review_focus.lua)。Full diff は絞らない
    { "<leader>rf", function() require("config.review_focus").pick() end, desc = "Review Focus (list)" },
  },
}
