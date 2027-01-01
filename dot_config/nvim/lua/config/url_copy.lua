-- カーソル行の最初の URL を + レジスタに入れる。+ への書き込みは options.lua の
-- vim.g.clipboard で OSC 52 として端末へ出るので、herdr と SSH を通って手元の
-- 端末のクリップボードに入る。OSC 52 は応答を返さないため、手元に届いたかは
-- nvim からは分からない。表示は「送った」の意味にとどめる。
local M = {}

-- URL は ASCII の文字だけで書かれる（RFC 3986）。日本語の文中では URL の直後に
-- 全角の括弧や句読点が続くことが多いので、ASCII 以外の文字で止める。
-- 空白、" < > ` ] でも止める（] は markdown の [url](url) を 1 本で止めるため）。
-- ' と ) は URL の中に現れうるので残し、末尾の ' と釣り合わない ) は後で落とす。
local URL_PATTERN = "[hH][tT][tT][pP][sS]?://[^%s<>\"`%]\128-\255]+"

-- URL の後ろに付きやすい句読点と、markdown の強調・取り消し線・表の記号は
-- URL に含めない。
local TRAILING = "[%.,;:!%?%]}>'\"%*|~]$"

local function count(s, ch)
  return select(2, s:gsub("%" .. ch, ""))
end

-- 行の中で最初に現れる http(s) の URL を返す。無ければ nil。
-- markdown のリンク [text](url) や (url) の閉じ括弧は落とし、
-- https://en.wikipedia.org/wiki/Foo_(bar) のように URL の中で釣り合う括弧は残す。
function M.first_url(line)
  local url = line:match(URL_PATTERN)
  if not url then
    return nil
  end
  -- ( より ) が多い分の ) は URL の外の括弧なので、そこで切る。
  local depth = 0
  for i = 1, #url do
    local c = url:sub(i, i)
    if c == "(" then
      depth = depth + 1
    elseif c == ")" then
      if depth == 0 then
        url = url:sub(1, i - 1)
        break
      end
      depth = depth - 1
    end
  end
  while true do
    local trimmed = url:gsub(TRAILING, "")
    if trimmed:sub(-1) == ")" and count(trimmed, ")") > count(trimmed, "(") then
      trimmed = trimmed:sub(1, -2)
    end
    if trimmed == url then
      break
    end
    url = trimmed
  end
  if url:match("^[hH][tT][tT][pP][sS]?://$") then
    return nil
  end
  return url
end

function M.copy_line_url()
  local url = M.first_url(vim.api.nvim_get_current_line())
  if not url then
    vim.notify("この行に URL がありません（クリップボードは変えていません）", vim.log.levels.WARN)
    return
  end
  vim.fn.setreg("+", url)
  vim.notify("URL をクリップボードへ送りました: " .. url, vim.log.levels.INFO)
end

return M
