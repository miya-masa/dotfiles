-- 集中レビュー (Focus) の表示層。.review/focus.json は nvim-review skill の手順で
-- Agent が書き、ここは読むだけ。
--
-- Focus は Full diff の置き換えではない。diffview のファイル一覧は絞らず、
-- その上に「どこを重点的に見るか」の印と一覧を重ねる。見落としを隠さないよう、
-- 一覧には次の 3 つを常に出す:
--   * Agent が diff を読んでいない変更ファイル (未評価) を Focus と同じ一覧に並べる
--   * diffview の review mark (file panel の `w`) で確認済みにしたファイル数 / 全変更ファイル数
--   * 選定後に diff が変わっていれば「古い」
local M = {}

local ns = vim.api.nvim_create_namespace("review_focus")

---@type table<string, { mtime: string, doc: table|nil }>
local cache = {}

---@param root string
---@return string
local function focus_path(root)
  return vim.fs.joinpath(root, ".review", "focus.json")
end

--- 作業ツリー上の実ファイルバッファだけを対象にする (review_view と同じ条件)
---@param buf integer
---@return string|nil root
---@return string|nil file
local function buf_target(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" or vim.bo[buf].buftype ~= "" or name:match("^%a[%w+.-]*://") then
    return nil
  end
  local file = vim.fs.normalize(vim.fn.fnamemodify(name, ":p"))
  local root = vim.fs.root(file, ".git")
  if not root then
    return nil
  end
  return vim.fs.normalize(root), file
end

---@param root string
---@param args string[]
---@return string|nil stdout
---@return string|nil error
local function git(root, args)
  local cmd = { "git", "-C", root, "-c", "core.quotePath=false" }
  vim.list_extend(cmd, args)
  -- text = true は CRLF を LF に変えるので、diff のハッシュが Agent 側と合わなくなる
  local result = vim.system(cmd):wait()
  if result.code ~= 0 then
    return nil, vim.trim(result.stderr or "git command failed")
  end
  return result.stdout or "", nil
end

---@param raw any
---@return table|nil
local function normalize_item(raw)
  if type(raw) ~= "table" or type(raw.file) ~= "string" or raw.file == "" then
    return nil
  end
  local start_line = tonumber(raw.start_line)
  local reasons = {}
  if type(raw.reasons) == "table" then
    for _, r in ipairs(raw.reasons) do
      if type(r) == "string" then
        table.insert(reasons, r)
      end
    end
  end
  return {
    file = raw.file,
    start_line = start_line,
    end_line = start_line and (tonumber(raw.end_line) or start_line) or nil,
    reasons = reasons,
    note = type(raw.note) == "string" and raw.note or "",
  }
end

--- root の focus.json を読む。mtime が同じならキャッシュを返す。
---@param root string
---@return table|nil
function M.load(root)
  local path = focus_path(root)
  local stat = vim.uv.fs_stat(path)
  if not stat then
    cache[root] = nil
    return nil
  end
  local mtime = ("%d.%d"):format(stat.mtime.sec, stat.mtime.nsec)
  if cache[root] and cache[root].mtime == mtime then
    return cache[root].doc
  end

  local doc
  local f = io.open(path, "r")
  local content = f and f:read("*a") or ""
  if f then
    f:close()
  end
  local ok, decoded = pcall(vim.json.decode, content, { luanil = { object = true, array = true } })
  if ok and type(decoded) == "table" and type(decoded.base) == "string" and type(decoded.items) == "table" then
    local items = {}
    for _, raw in ipairs(decoded.items) do
      local item = normalize_item(raw)
      if item then
        table.insert(items, item)
      end
    end
    local read = {}
    for _, file in ipairs(type(decoded.read_files) == "table" and decoded.read_files or {}) do
      if type(file) == "string" then
        read[file] = true
      end
    end
    local skipped = {}
    for _, s in ipairs(type(decoded.skipped) == "table" and decoded.skipped or {}) do
      if type(s) == "table" and type(s.file) == "string" then
        skipped[s.file] = type(s.why) == "string" and s.why or ""
      end
    end
    doc = {
      base = decoded.base,
      diff_sha256 = type(decoded.diff_sha256) == "string" and decoded.diff_sha256 or "",
      items = items,
      read = read,
      skipped = skipped,
    }
  else
    vim.notify(("Failed to parse %s (base / items are required)"):format(path), vim.log.levels.ERROR)
  end
  -- 読めなかった版もキャッシュし、同じ内容で通知を繰り返さない
  cache[root] = { mtime = mtime, doc = doc }
  return doc
end

--- バッファ内の Focus 範囲に印を付ける。指摘の印 (review_view, priority 20) を優先する。
---@param buf integer
function M.refresh_buf(buf)
  if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then
    return
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local root, file = buf_target(buf)
  local doc = root and M.load(root)
  if not doc then
    return
  end
  local rel = vim.fs.relpath(root, file)
  local count = vim.api.nvim_buf_line_count(buf)
  for _, item in ipairs(doc.items) do
    if item.file == rel and item.start_line then
      local s = math.min(item.start_line, count)
      local e = math.max(math.min(item.end_line, count), s)
      for l = s, e do
        vim.api.nvim_buf_set_extmark(buf, ns, l - 1, 0, {
          sign_text = l == s and "F" or "▏",
          sign_hl_group = "DiagnosticHint",
          priority = 10,
        })
      end
      vim.api.nvim_buf_set_extmark(buf, ns, s - 1, 0, {
        virt_text = { { "  focus: " .. table.concat(item.reasons, ", "), "DiagnosticHint" } },
        virt_text_pos = "eol",
        priority = 10,
      })
    end
  end
end

--- 今のタブが root の diffview ならその view
---@param root string
---@return table|nil
local function current_diffview(root)
  local ok, lib = pcall(require, "diffview.lib")
  local view = ok and lib.get_current_view() or nil
  if not view or not view.set_file_by_path or not view.adapter then
    return nil
  end
  if vim.fs.normalize(view.adapter.ctx.toplevel) ~= root then
    return nil
  end
  return view
end

--- diffview の中なら該当ファイルの diff を開き、右側 (作業ツリー) の行へ移る
---@param root string
---@param item table
local function goto_item(root, item)
  local abs = vim.fs.joinpath(root, item.file)
  local view = current_diffview(root)
  if view then
    view:set_file_by_path(item.file, true, true)
    local opened = vim.wait(2000, function()
      return view.cur_entry ~= nil and view.cur_entry.path == item.file and not view:set_file_in_flight()
    end, 20)
    if not opened then
      vim.notify(("%s is not in this diff"):format(item.file), vim.log.levels.WARN)
      return
    end
  elseif vim.uv.fs_stat(abs) then
    vim.cmd.edit(vim.fn.fnameescape(abs))
  else
    vim.notify(("%s does not exist in the worktree (deleted?)"):format(item.file), vim.log.levels.WARN)
    return
  end

  if item.start_line and vim.api.nvim_buf_get_name(0) == abs then
    vim.cmd("normal! m'")
    local line = math.min(item.start_line, vim.api.nvim_buf_line_count(0))
    vim.api.nvim_win_set_cursor(0, { line, 0 })
    vim.cmd("normal! zz")
  end
end

--- Focus 一覧を picker で開く。Agent が読んでいない変更ファイルも末尾に並べる。
function M.pick()
  local root = buf_target(vim.api.nvim_get_current_buf()) or vim.fs.root(vim.fn.getcwd(), ".git")
  if not root then
    vim.notify("Review focus requires a Git worktree", vim.log.levels.WARN)
    return
  end
  root = vim.fs.normalize(root)
  local doc = M.load(root)
  if not doc then
    vim.notify(
      ("No review focus yet (%s). Ask the agent to open a focused review."):format(focus_path(root)),
      vim.log.levels.WARN
    )
    return
  end

  local diff, err = git(root, { "diff", "--no-ext-diff", "--no-color", doc.base })
  local names = diff and git(root, { "diff", "--no-ext-diff", "--name-only", "-z", doc.base })
  if not diff or not names then
    vim.notify(("Failed to read the diff against %s: %s"):format(doc.base, err or ""), vim.log.levels.ERROR)
    return
  end
  local stale = vim.fn.sha256(diff) ~= doc.diff_sha256
  local changed = vim.split(names, "\0", { trimempty = true })

  local view = current_diffview(root)
  local reviewed = {}
  if view then
    for _, path in ipairs(require("diffview.api").selections.get_paths(view)) do
      reviewed[path] = true
    end
  end

  local items = {}
  local focus_files = {}
  for _, item in ipairs(doc.items) do
    focus_files[item.file] = true
    table.insert(items, vim.tbl_extend("force", item, { kind = "focus" }))
  end
  local unread = 0
  local reviewed_count = 0
  for _, file in ipairs(changed) do
    if reviewed[file] then
      reviewed_count = reviewed_count + 1
    end
    if not doc.read[file] then
      unread = unread + 1
      table.insert(items, {
        kind = "unread",
        file = file,
        reasons = { "未評価" },
        note = doc.skipped[file] or "Agent が diff を読んでいない",
      })
    end
  end

  local parts = {
    ("Focus %d 箇所 (%d/%d files)"):format(#doc.items, vim.tbl_count(focus_files), #changed),
    ("未評価 %d"):format(unread),
  }
  if view then
    table.insert(parts, ("確認済み %d/%d"):format(reviewed_count, #changed))
  end
  local title = (stale and "[古い: 選定後に diff が変化] " or "") .. table.concat(parts, " · ")
  if stale then
    vim.notify("The diff changed after the focus was selected; line ranges may be off", vim.log.levels.WARN)
  end

  Snacks.picker.pick({
    title = title,
    items = vim.tbl_map(function(item)
      return {
        text = table.concat({ item.file, table.concat(item.reasons, " "), item.note }, " "),
        file = vim.fs.joinpath(root, item.file),
        pos = item.start_line and { item.start_line, 0 } or nil,
        focus = item,
      }
    end, items),
    format = function(pitem)
      local item = pitem.focus
      local loc = item.start_line and ("%s:%d-%d"):format(item.file, item.start_line, item.end_line) or item.file
      return {
        { reviewed[item.file] and "✓ " or "  ", "DiagnosticOk" },
        { loc, "SnacksPickerFile" },
        { " " },
        {
          table.concat(item.reasons, ", "),
          item.kind == "unread" and "DiagnosticWarn" or "DiagnosticHint",
        },
        { " " },
        { item.note, "SnacksPickerComment" },
      }
    end,
    preview = "file",
    confirm = function(picker, pitem)
      picker:close()
      if pitem then
        goto_item(root, pitem.focus)
      end
    end,
  })
end

function M.setup()
  local group = vim.api.nvim_create_augroup("review_focus", { clear = true })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "BufWritePost", "FocusGained" }, {
    group = group,
    callback = function(args)
      M.refresh_buf(args.event == "FocusGained" and vim.api.nvim_get_current_buf() or args.buf)
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    M.refresh_buf(buf)
  end
end

return M
