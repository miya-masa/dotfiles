-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Agent bridge (<leader>a): herdr の隣ペインで走っている Claude Code / Codex と
-- のやり取り。実体は lua/config/agent_bridge.lua。
-- レビュー指摘を書く側は <leader>r (lua/plugins/review.lua) が持つ。
local function bridge(fn)
  return function()
    require("config.agent_bridge")[fn]()
  end
end

vim.keymap.set({ "n", "v" }, "<leader>a", "", { desc = "+agent" })
vim.keymap.set("n", "<leader>ao", bridge("open_review_diff"), { desc = "Open Review Diff (base..worktree)" })
vim.keymap.set("n", "<leader>af", bridge("send_file"), { desc = "Send File to Agent" })
vim.keymap.set("n", "<leader>aF", bridge("send_changed_files"), { desc = "Send Changed Files to Agent" })
vim.keymap.set({ "n", "x" }, "<leader>as", bridge("send_selection"), { desc = "Send Line/Selection to Agent" })
vim.keymap.set("n", "<leader>aR", bridge("request_review_response"), { desc = "Request Review Response" })

-- カーソル行の最初の URL を手元の端末のクリップボードへ送る（OSC 52）。
-- 実体は lua/config/url_copy.lua。
vim.keymap.set("n", "<leader>y", "", { desc = "+yank" })
vim.keymap.set("n", "<leader>yu", function()
  require("config.url_copy").copy_line_url()
end, { desc = "Copy URL on Line to Clipboard" })

-- 検索のハイライトだけを消す。LazyVim 既定の <Esc> と <leader>ur も残る。
vim.keymap.set("n", "<leader><CR>", "<Cmd>nohlsearch<CR>", { desc = "Clear Search Highlight" })
