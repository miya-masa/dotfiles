-- Autocmds are automatically loaded on the VeryLazy event
-- Default autocmds that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/autocmds.lua
--
-- Add any additional autocmds here
-- with `vim.api.nvim_create_autocmd`
--
-- Or remove existing autocmds by their group name (which is prefixed with `lazyvim_` for the defaults)
-- e.g. vim.api.nvim_del_augroup_by_name("lazyvim_wrap_spell")
-- Terminalウィンドウに入ったら常にTerminalモード(Insert)にする

vim.api.nvim_create_autocmd({ "FocusGained", "TermOpen" }, {
  group = vim.api.nvim_create_augroup("TerminalAutoInsertOnFocus", { clear = true }),
  callback = function()
    local buf = vim.api.nvim_get_current_buf()
    if vim.bo[buf].buftype == "terminal" then
      -- タイミング負け対策
      vim.schedule(function()
        -- すでにinsertなら何もしない
        local m = vim.api.nvim_get_mode().mode
        if vim.bo[buf].buftype == "terminal" and not m:match("i") then
          vim.cmd("startinsert")
        end
      end)
    end
  end,
})

-- LSP で畳んでいるウィンドウでは、畳んだ行を LSP の collapsedText と
-- treesitter の色で出す (vim.lsp.foldtext)。LazyVim は対応する LSP がある時だけ
-- foldexpr を LSP に切り替える (lazyvim/plugins/lsp/init.lua の folds)。
-- LSP の無いバッファで vim.lsp.foldtext を使うと色の無い 1 行目になるため、
-- foldexpr が LSP のウィンドウだけに付ける。LazyVim が foldexpr を切り替えるのは
-- LspAttach より後なので、OptionSet で拾う。
local lsp_foldexpr = "v:lua.vim.lsp.foldexpr()"
local fold_group = vim.api.nvim_create_augroup("LspFoldText", { clear = true })
local function set_lsp_foldtext()
  if vim.wo.foldexpr == lsp_foldexpr then
    vim.wo[0][0].foldtext = "v:lua.vim.lsp.foldtext()"
  end
end
vim.api.nvim_create_autocmd("OptionSet", { group = fold_group, pattern = "foldexpr", callback = set_lsp_foldtext })
vim.api.nvim_create_autocmd("BufWinEnter", { group = fold_group, callback = set_lsp_foldtext })

-- レビュー指摘の行印と YAML の監視 (lua/config/review_view.lua)
require("config.review_view").setup()
-- 集中レビューの範囲の印 (lua/config/review_focus.lua)
require("config.review_focus").setup()
