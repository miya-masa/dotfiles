-- herdr ペイン内（$TMUX 無し）では herdr-navigate へフォールバックする。
-- tmux 内では従来どおり vim-tmux-navigator を呼ぶ（挙動は変えない）。
-- term=true の場合のみ、terminal mode から抜けるための stopinsert を先頭に挟む
-- （既存 rhs の <C-\><C-n> に相当。normal mode の 5 本には無い）。
local function nav(wincmd_dir, herdr_dir, tmux_cmd, term)
  return function()
    if term then
      vim.cmd("stopinsert")
    end
    if vim.env.TMUX then
      vim.cmd(tmux_cmd)
      return
    end
    local w = vim.fn.winnr()
    vim.cmd("wincmd " .. wincmd_dir)
    if vim.fn.winnr() == w then
      vim.fn.jobstart({ vim.env.HOME .. "/.local/libexec/herdr-navigate", "--force", herdr_dir })
    end
  end
end

-- <C-\> は縮退経路（tmux 無しなら <C-w>p）が他と形が違うため共通化しない。
local function nav_prev(tmux_cmd, term)
  return function()
    if term then
      vim.cmd("stopinsert")
    end
    if vim.env.TMUX then
      vim.cmd(tmux_cmd)
    else
      vim.cmd("wincmd p")
    end
  end
end

return {
  {
    "christoomey/vim-tmux-navigator",
    -- プラグイン自身の plugin/tmux_navigator.vim が既定でグローバルに
    -- <C-h/j/k/l/\> を再定義し、下の keys 定義（$TMUX 分岐）を上書きしてしまう
    -- （tmux 内では従来どおり TmuxNavigateLeft 等を呼ぶだけなので気付かなかった）。
    -- 無効化して keys 側のマッピングを常に有効にする。
    init = function()
      vim.g.tmux_navigator_no_mappings = 1
      -- 既定マッピングと同じブロックにある netrw workaround も一緒に無効化
      -- されるため、tmux 内の挙動を変えないよう明示的に復元する。
      vim.g.Netrw_UserMaps = { { "<C-l>", "<C-U>TmuxNavigateRight<cr>" } }
    end,
    cmd = {
      "TmuxNavigateLeft",
      "TmuxNavigateDown",
      "TmuxNavigateUp",
      "TmuxNavigateRight",
      "TmuxNavigatePrevious",
      "TmuxNavigatorProcessList",
    },
    keys = {
      { "<c-h>", nav("h", "left", "TmuxNavigateLeft") },
      { "<c-j>", nav("j", "down", "TmuxNavigateDown") },
      { "<c-k>", nav("k", "up", "TmuxNavigateUp") },
      { "<c-l>", nav("l", "right", "TmuxNavigateRight") },
      { "<c-\\>", nav_prev("TmuxNavigatePrevious") },

      -- Terminal
      { "<c-h>", nav("h", "left", "TmuxNavigateLeft", true), mode = "t" },
      { "<c-j>", nav("j", "down", "TmuxNavigateDown", true), mode = "t" },
      { "<c-k>", nav("k", "up", "TmuxNavigateUp", true), mode = "t" },
      { "<c-l>", nav("l", "right", "TmuxNavigateRight", true), mode = "t" },
      { "<c-\\>", nav_prev("TmuxNavigatePrevious", true), mode = "t" },
    },
  },
  {
    -- side-by-side diff。旧 codediff.nvim からの移行 (2026-08-21)。
    -- codediff は組み込みの scrollbind を捨てて自前のスクロール同期を持つため
    -- Neovim の差分描画最適化 (grid_scroll) が効かず、SSH 越しにスクロールが
    -- 体感で破綻していた (実測: 標準 diff 246 B/scroll に対し 3236 B/scroll)。
    -- diffview は組み込みの diff mode を使うのでこの問題が起きない
    -- (小 hunk で 164 B/scroll)。
    -- 本家 sindrets/diffview.nvim は 2024-06 で更新が止まっているため、
    -- 活発にメンテされている fork の diffview+ を使う (コマンド名は本家と同じ)。
    "dlyongemallo/diffview-plus.nvim",
    version = "*",
    cmd = {
      "DiffviewOpen",
      "DiffviewToggle",
      "DiffviewClose",
      "DiffviewFileHistory",
      "DiffviewDiffFiles",
      "DiffviewToggleFiles",
      "DiffviewFocusFiles",
      "DiffviewLog",
    },
    opts = {
      file_panel = {
        -- 既定の 35 桁固定だと広い画面でもパスが切れる。画面幅の 22% を
        -- 35〜60 桁に収める。固定幅は開いた時にだけ適用されるので、
        -- <C-w>> / <C-Right> などで手で広げた幅はそのまま保たれる。
        win_config = function()
          return { position = "left", width = math.min(60, math.max(35, math.floor(vim.o.columns * 0.22))) }
        end,
        -- file panel の `w` で付く選択マークを「確認済み」の印に使う。
        -- 全ファイルに印の欄を出し、未確認のファイルが一覧で分かるようにする。
        -- 集中レビュー (config/review_focus.lua) も確認済みの数をここから読む。
        always_show_marks = true,
      },
      -- 確認済みの印を repo × base ごとに保存し、diff を開き直しても残す
      persist_selections = { enabled = true },
      hooks = {
        -- 作業ツリー側は既存バッファを表示するので、LazyVim が markdown 等に
        -- 付ける wrap / spell (lazyvim_wrap_spell) が右側にだけ残る。wrap が
        -- 片側だけだと折り返した分だけ左右の行がずれ、表が崩れて見える。
        -- spell の下線も片側だけに出る。diff 窓では両方とも切って左右を
        -- 揃える。setlocal なので元の編集窓には効かない。
        --
        -- render-markdown は diffview:// 側 (旧版) を中身の揃う前に一度描画し、
        -- 直後の描画要求を debounce (100ms) で捨てる。スクロールするまで旧版
        -- だけ生のまま残るので、debounce が明けてから描画し直させる。
        diff_buf_win_enter = function(bufnr, winid)
          vim.opt_local.wrap = false
          vim.opt_local.spell = false
          if vim.bo[bufnr].filetype == "markdown" then
            vim.defer_fn(function()
              if vim.api.nvim_win_is_valid(winid) and vim.api.nvim_win_get_buf(winid) == bufnr then
                require("render-markdown").render({ buf = bufnr, win = winid })
              end
            end, 200)
          end
        end,
      },
    },
  },
  {
    "vim-jp/vimdoc-ja",
    event = "CmdlineEnter",
    -- lazy が更新後に走らせる :helptags が同梱の doc/tags-ja を作り直して
    -- git 上の変更になり、次の :Lazy update が止まる。build は :helptags の
    -- 後に走るので、ここで配布版に戻す。
    build = "git checkout -- doc/tags-ja",
  },
  {
    "jbyuki/venn.nvim",
    keys = {
      { "<leader>tv", ":lua Toggle_venn()<CR>", noremap = true, desc = "Toggle Venn" },
    },
    config = function()
      function _G.Toggle_venn()
        local venn_enabled = vim.inspect(vim.b.venn_enabled)
        if venn_enabled == "nil" then
          vim.b.venn_enabled = true
          vim.cmd([[setlocal ve=all]])
          vim.api.nvim_buf_set_keymap(0, "n", "J", "<C-v>j:VBox<CR>", { noremap = true })
          vim.api.nvim_buf_set_keymap(0, "n", "K", "<C-v>k:VBox<CR>", { noremap = true })
          vim.api.nvim_buf_set_keymap(0, "n", "L", "<C-v>l:VBox<CR>", { noremap = true })
          vim.api.nvim_buf_set_keymap(0, "n", "H", "<C-v>h:VBox<CR>", { noremap = true })
          vim.api.nvim_buf_set_keymap(0, "v", "<CR>", ":VBox<CR>", { noremap = true })
          print("venn on")
        else
          vim.cmd([[setlocal ve=]])
          vim.api.nvim_buf_del_keymap(0, "n", "J")
          vim.api.nvim_buf_del_keymap(0, "n", "K")
          vim.api.nvim_buf_del_keymap(0, "n", "L")
          vim.api.nvim_buf_del_keymap(0, "n", "H")
          vim.api.nvim_buf_del_keymap(0, "v", "<CR>")
          vim.b.venn_enabled = nil
          print("venn off")
        end
      end
    end,
  },
  {
    "RaafatTurki/hex.nvim",
    cmd = { "HexDump", "HexAssemble", "HexToggle" },
    opts = {},
  },
}
