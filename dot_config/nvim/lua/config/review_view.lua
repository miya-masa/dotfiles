-- レビュー指摘 (.review/review_comments.yaml) を Neovim の中で読むための表示層。
-- 書き込みは lua/plugins/review.lua と review-respond の helper が持ち、ここは読むだけ。
-- YAML は yq で JSON にして読み、mtime が変わった時だけ読み直す。
local M = {}

local ns = vim.api.nvim_create_namespace("review_view")

-- status は review-respond の SKILL.md の「状態」表に合わせる。
local status_info = {
  awaiting_decision = { label = "あなたの番", hl = "DiagnosticWarn", order = 1 },
  pending = { label = "AI待ち", hl = "DiagnosticInfo", order = 2 },
  awaiting_publish = { label = "公開待ち", hl = "DiagnosticHint", order = 3 },
  resolved = { label = "解決済み", hl = "Comment", order = 4 },
}

local category_hl = {
  must = "DiagnosticError",
  imo = "DiagnosticInfo",
  q = "DiagnosticWarn",
}

---@type table<string, { mtime: string, entries: table[] }>
local cache = {}
---@type table<string, uv.uv_fs_event_t>
local watchers = {}

---@param root string
---@return string
local function yaml_path(root)
  return vim.fs.joinpath(root, ".review", "review_comments.yaml")
end

--- 作業ツリー上の実ファイルバッファだけを対象にする (review.lua の get_target と同じ条件)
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

---@param v any
---@return boolean
local function present(v)
  return v ~= nil and v ~= vim.NIL and v ~= ""
end

---@param v any
---@return string
local function text_of(v)
  if type(v) == "string" then
    return v
  end
  if vim.islist(v) then
    local lines = {}
    for _, item in ipairs(v) do
      table.insert(lines, "- " .. text_of(item))
    end
    return table.concat(lines, "\n")
  end
  return vim.inspect(v)
end

---@param v any
---@return string
local function first_line(v)
  local s = vim.trim(present(v) and text_of(v) or "")
  return (s:match("^[^\n]*"))
end

---@param root string
---@param raw table
---@return table
local function normalize(root, raw)
  local file = type(raw.file) == "string" and raw.file or ""
  -- 旧形式の相対パスは worktree root 基準 (review-respond と同じ)
  local abs = vim.fs.normalize(file:sub(1, 1) == "/" and file or vim.fs.joinpath(root, file))
  local status = type(raw.status) == "string" and raw.status or "pending"
  local start_line = tonumber(raw.start_line) or 1
  return {
    raw = raw,
    root = root,
    -- category が無く severity だけの旧 entry は imo 扱い (review-respond と同じ)
    category = type(raw.category) == "string" and raw.category or "imo",
    status = status,
    info = status_info[status] or { label = status, hl = "DiagnosticInfo", order = 2 },
    file = abs,
    rel = type(raw.relative_file) == "string" and raw.relative_file or vim.fs.relpath(root, abs) or file,
    start_line = start_line,
    end_line = tonumber(raw.end_line) or start_line,
  }
end

---@param root string
local function watch(root)
  if watchers[root] then
    return
  end
  local handle = vim.uv.new_fs_event()
  local timer = vim.uv.new_timer()
  if not handle or not timer then
    return
  end
  -- 書き手は atomic rename で差し替えるので、ファイルではなくディレクトリを見る
  local ok = handle:start(vim.fs.joinpath(root, ".review"), {}, function(_, filename)
    if filename ~= "review_comments.yaml" then
      return
    end
    timer:stop()
    timer:start(
      200,
      0,
      vim.schedule_wrap(function()
        M.refresh_root(root)
      end)
    )
  end)
  if ok then
    watchers[root] = handle
  else
    handle:close()
    timer:close()
  end
end

--- root の review entry を読む。mtime が同じならキャッシュを返す。
---@param root string
---@return table[]
function M.entries(root)
  local path = yaml_path(root)
  local stat = vim.uv.fs_stat(path)
  if not stat then
    cache[root] = nil
    return {}
  end
  local mtime = ("%d.%d"):format(stat.mtime.sec, stat.mtime.nsec)
  if cache[root] and cache[root].mtime == mtime then
    return cache[root].entries
  end

  local entries = {}
  local result = vim.system({ "yq", "-o=json", "-I=0", ".", path }, { text = true }):wait()
  if result.code ~= 0 then
    vim.notify(("Failed to read %s: %s"):format(path, vim.trim(result.stderr or "")), vim.log.levels.ERROR)
  else
    local ok, doc = pcall(vim.json.decode, result.stdout, { luanil = { object = true, array = true } })
    if not ok then
      vim.notify(("Failed to parse %s: %s"):format(path, doc), vim.log.levels.ERROR)
    elseif type(doc) == "table" and type(doc.reviews) == "table" then
      for _, raw in ipairs(doc.reviews) do
        if type(raw) == "table" then
          table.insert(entries, normalize(root, raw))
        end
      end
    end
  end
  -- 読めなかった版もキャッシュし、同じ内容で通知を繰り返さない
  cache[root] = { mtime = mtime, entries = entries }
  watch(root)
  return entries
end

---@param buf integer
---@param include_resolved? boolean
---@return table[]
local function buf_entries(buf, include_resolved)
  local root, file = buf_target(buf)
  if not root then
    return {}
  end
  local rel = vim.fs.relpath(root, file)
  local found = {}
  for _, e in ipairs(M.entries(root)) do
    if (include_resolved or e.status ~= "resolved") and (e.rel == rel or e.file == file) then
      table.insert(found, e)
    end
  end
  return found
end

---@param raw table
---@return table[]
local function valid_thread(raw)
  if type(raw.thread) ~= "table" then
    return {}
  end
  local out = {}
  for _, item in ipairs(raw.thread) do
    if type(item) == "table" and type(item.body) == "string" then
      table.insert(out, item)
    end
  end
  return out
end

--- thread の最後の発言を優先し、無ければ従来どおり `resolution` / `answer` / `comment` を優先して 1 行にする
---@param e table
---@return string
local function last_message(e)
  local thread = valid_thread(e.raw)
  if #thread > 0 then
    local last = thread[#thread]
    local who = last.author == "human" and "あなた" or "AI"
    return who .. ": " .. first_line(last.body)
  end
  for _, key in ipairs({ "resolution", "answer" }) do
    if present(e.raw[key]) then
      return "AI: " .. first_line(e.raw[key])
    end
  end
  return "あなた: " .. first_line(e.raw.comment)
end

---@param ts any
---@return string
local function when(ts)
  if type(ts) ~= "string" or ts == "" then
    return ""
  end
  return " · " .. ts:sub(1, 16):gsub("T", " ")
end

--- reviewed_text に含まれる ``` より長い fence を選ぶ
---@param text string
---@return string
local function fence_for(text)
  local longest = 2
  for run in text:gmatch("`+") do
    longest = math.max(longest, #run)
  end
  return string.rep("`", longest + 1)
end

--- 1 件の指摘をスレッドとして markdown にする
---@param e table
---@return string
function M.render(e)
  local raw = e.raw
  local out = {}
  local function add(...)
    vim.list_extend(out, { ... })
  end

  add(("# %s L%d-%d [%s] · %s"):format(e.rel, e.start_line, e.end_line, e.category, e.info.label))
  if present(raw.reviewed_text) then
    local code = text_of(raw.reviewed_text)
    local fence = fence_for(code)
    add("", fence .. (vim.filetype.match({ filename = e.file }) or ""), code, fence)
  end
  add("", "## あなた" .. when(raw.timestamp), "", vim.trim(text_of(raw.comment or "")))

  local answered = false
  if present(raw.answer) then
    add("", "## AI の回答", "", vim.trim(text_of(raw.answer)))
    answered = true
  end
  if present(raw.resolution) then
    add("", "## AI の対応", "", vim.trim(text_of(raw.resolution)))
    answered = true
  end
  if present(raw.validation) then
    add("", "**検証**", "", vim.trim(text_of(raw.validation)))
  end

  local thread = valid_thread(raw)
  for _, item in ipairs(thread) do
    local heading
    if item.author == "human" then
      heading = "## あなた"
    else
      heading = item.kind == "resolution" and "## AI の対応" or "## AI"
    end
    add("", heading .. when(item.at), "", vim.trim(text_of(item.body)))
  end

  if raw.resolved_by == "human" then
    add("", "_あなたが resolve しました" .. when(raw.resolved_at) .. "_")
  end

  local commit = raw.published_commit
  local mr_url = type(raw.publish) == "table" and raw.publish.mr_url or nil
  if present(commit) or present(mr_url) then
    local parts = {}
    if present(commit) then
      table.insert(parts, "commit " .. tostring(commit):sub(1, 12))
    end
    if present(mr_url) then
      table.insert(parts, tostring(mr_url))
    end
    add("", "**公開**: " .. table.concat(parts, " · "))
  end
  if type(raw.gitlab) == "table" and present(raw.gitlab.mr_iid) then
    add("", ("**GitLab**: !%s (%s)"):format(raw.gitlab.mr_iid, tostring(raw.gitlab.mode or "未投稿")))
  end

  if #thread > 0 then
    if thread[#thread].author == "human" then
      add("", "_AI はまだ対応していません_")
    end
  elseif not answered then
    if e.status == "pending" then
      add("", "_AI はまだ対応していません_")
    else
      add("", ("_AI の返答が YAML に記録されていません (status: %s)_"):format(e.status))
    end
  end
  return table.concat(out, "\n")
end

--- バッファの未解決指摘に行印を付ける
---@param buf integer
function M.refresh_buf(buf)
  if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then
    return
  end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  local count = vim.api.nvim_buf_line_count(buf)
  for _, e in ipairs(buf_entries(buf)) do
    -- AI の修正で行が減っていても印は出す (末尾へ寄せる)
    vim.api.nvim_buf_set_extmark(buf, ns, math.min(e.start_line, count) - 1, 0, {
      sign_text = e.category:sub(1, 1):upper(),
      sign_hl_group = category_hl[e.category] or "DiagnosticInfo",
      virt_text = { { ("  %s · %s"):format(e.category, e.info.label), e.info.hl } },
      virt_text_pos = "eol",
      priority = 20,
    })
  end
end

---@param root string
function M.refresh_root(root)
  -- watcher 経由では mtime が同じでも読み直す (同一秒・同一 nsec の差し替え対策)
  cache[root] = nil
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and buf_target(buf) == root then
      M.refresh_buf(buf)
    end
  end
end

---@param entries table[]
---@return table[]
local function sorted(entries)
  local list = vim.list_slice(entries)
  table.sort(list, function(a, b)
    if a.info.order ~= b.info.order then
      return a.info.order < b.info.order
    end
    if a.rel ~= b.rel then
      return a.rel < b.rel
    end
    return a.start_line < b.start_line
  end)
  return list
end

--- worktree の指摘一覧を picker で開く。<c-a> で解決済みの表示を切り替える。
function M.pick()
  local root = buf_target(vim.api.nvim_get_current_buf()) or vim.fs.root(vim.fn.getcwd(), ".git")
  if not root then
    vim.notify("Review threads require a Git worktree", vim.log.levels.WARN)
    return
  end
  root = vim.fs.normalize(root)
  if not vim.uv.fs_stat(yaml_path(root)) then
    vim.notify(("No review comments yet (%s)"):format(yaml_path(root)), vim.log.levels.WARN)
    return
  end

  local show_all = false
  local function title()
    return show_all and "Review threads (all · <c-a>: 未解決のみ)"
      or "Review threads (未解決 · <c-a>: すべて)"
  end

  Snacks.picker.pick({
    title = title(),
    finder = function()
      local items = {}
      for _, e in ipairs(sorted(M.entries(root))) do
        if show_all or e.status ~= "resolved" then
          local words = {
            e.category,
            e.rel,
            e.info.label,
            first_line(e.raw.comment),
            first_line(e.raw.answer),
            first_line(e.raw.resolution),
          }
          for _, item in ipairs(valid_thread(e.raw)) do
            table.insert(words, first_line(item.body))
          end
          table.insert(items, {
            text = table.concat(words, " "),
            file = e.file,
            pos = { e.start_line, 0 },
            entry = e,
            preview = { text = M.render(e), ft = "markdown", loc = false },
          })
        end
      end
      return items
    end,
    format = function(item)
      local e = item.entry
      return {
        { ("%-4s"):format(e.category), category_hl[e.category] or "DiagnosticInfo" },
        { " " },
        { ("%s:%d"):format(e.rel, e.start_line), "SnacksPickerFile" },
        { " " },
        { e.info.label, e.info.hl },
        { " " },
        { last_message(e), "SnacksPickerComment" },
      }
    end,
    preview = "preview",
    confirm = "jump",
    actions = {
      review_toggle_resolved = function(picker)
        show_all = not show_all
        picker.title = title()
        picker:refresh()
      end,
      review_reply = function(picker, item)
        picker:close()
        if item then
          require("plugins.review")._review.open_reply(item.entry)
        end
      end,
    },
    win = {
      input = {
        keys = {
          ["<c-a>"] = { "review_toggle_resolved", mode = { "n", "i" }, desc = "Toggle resolved" },
          ["<c-r>"] = { "review_reply", mode = { "n" }, desc = "Reply" },
        },
      },
      list = {
        keys = {
          ["<c-r>"] = { "review_reply", mode = { "n" }, desc = "Reply" },
        },
      },
    },
  })
end

--- カーソル行にかかる指摘 (解決済みを含む)
---@return table[]
function M.cursor_entries()
  local buf = vim.api.nvim_get_current_buf()
  local count = vim.api.nvim_buf_line_count(buf)
  local cur = vim.api.nvim_win_get_cursor(0)[1]
  local found = {}
  for _, e in ipairs(buf_entries(buf, true)) do
    local s = math.min(e.start_line, count)
    local t = math.max(math.min(e.end_line, count), s)
    if s <= cur and cur <= t then
      table.insert(found, e)
    end
  end
  return found
end

--- カーソル行にかかる指摘のスレッドを float で読む
function M.show()
  local entries = M.cursor_entries()
  local texts = vim.tbl_map(M.render, entries)
  if #texts == 0 then
    vim.notify("No review comment on this line", vim.log.levels.INFO)
    return
  end

  local function reply_to(e)
    require("plugins.review")._review.open_reply(e)
  end

  Snacks.win({
    title = " Review thread ",
    title_pos = "center",
    footer = " r: reply  q: close ",
    footer_pos = "center",
    position = "float",
    relative = "editor",
    width = 0.7,
    height = 0.7,
    border = "rounded",
    backdrop = 60,
    enter = true,
    text = table.concat(texts, "\n\n---\n\n"),
    bo = {
      filetype = "markdown",
      modifiable = false,
    },
    wo = {
      wrap = true,
      linebreak = true,
      conceallevel = 2,
    },
    keys = {
      q = "close",
      r = function(self)
        self:close()
        if #entries == 1 then
          reply_to(entries[1])
          return
        end
        vim.ui.select(entries, {
          prompt = "Reply to review comment",
          format_item = function(e)
            return ("[%s] %s"):format(e.category, (vim.trim(tostring(e.raw.comment or "")):match("^[^\n]*")))
          end,
        }, function(choice)
          if choice then
            reply_to(choice)
          end
        end)
      end,
    },
  })
end

--- 同じバッファの前後の未解決指摘へ移動する
---@param dir 1|-1
function M.jump(dir)
  local buf = vim.api.nvim_get_current_buf()
  local count = vim.api.nvim_buf_line_count(buf)
  local cur = vim.api.nvim_win_get_cursor(0)[1]
  local lines = {}
  for _, e in ipairs(buf_entries(buf)) do
    table.insert(lines, math.min(e.start_line, count))
  end
  table.sort(lines)

  local target
  if dir > 0 then
    for _, l in ipairs(lines) do
      if l > cur then
        target = l
        break
      end
    end
  else
    for i = #lines, 1, -1 do
      if lines[i] < cur then
        target = lines[i]
        break
      end
    end
  end
  if not target then
    vim.notify("No more review comments in this direction", vim.log.levels.INFO)
    return
  end
  vim.cmd("normal! m'")
  vim.api.nvim_win_set_cursor(0, { target, 0 })
end

function M.setup()
  local group = vim.api.nvim_create_augroup("review_view", { clear = true })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "BufWritePost", "FocusGained" }, {
    group = group,
    callback = function(args)
      M.refresh_buf(args.event == "FocusGained" and vim.api.nvim_get_current_buf() or args.buf)
    end,
  })
  -- VeryLazy で呼ばれるので、既に開いているバッファにもここで印を付ける
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    M.refresh_buf(buf)
  end
end

return M
