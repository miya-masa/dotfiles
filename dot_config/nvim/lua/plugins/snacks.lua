-- herdr ペイン内（$TMUX 無し）では herdr-navigate へフォールバックする。
-- tmux 内では従来どおり vim-tmux-navigator を呼ぶ（挙動は変えない）。
-- terminal window 専用（win.keys）なので常に stopinsert を先頭に挟む
-- （既存 rhs の <C-\><C-n> に相当）。core.lua とは重複するが、ファイル跨ぎの
-- 共有モジュールにはしない（この変更のスコープ外）。
local function nav(wincmd_dir, herdr_dir, tmux_cmd)
  return function()
    vim.cmd("stopinsert")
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

return {
  {
    "snacks.nvim",
    keys = {
      {
        "<leader>dk",
        function()
          Snacks.terminal("lazydocker", { cwd = LazyVim.root() })
        end,
        desc = "Lazydocker (Root Dir)",
      },
    },
    opts = {
      animate = {
        enabled = false,
      },
      -- herdr の pane は cell を 6x13 px と報告するので、cell 数の上限 80x40 だと
      -- 480x520 px に縮んで図の文字が読めない。上限はウィンドウの幅・高さに任せる
      -- （snacks が placement でウィンドウ寸法に丸める）。ただし 297 を超えてはいけない。
      -- snacks は画像の各 cell の行・列を 297 種の結合文字で表す（placement.lua の
      -- diacritics）ので格子を 297 で打ち切るが、端末には元の幅で配置を指示するため、
      -- 超えた分の右側・下側が切れて出る。
      image = {
        doc = {
          inline = true,
          float = true,
          max_width = 297,
          max_height = 297,
        },
        convert = {
          -- mermaid は端末の scale（6 px cell では 1）で描かれ小さいので 3 倍で描く。
          -- 引数は snacks 既定（lua/snacks/image/init.lua の convert.mermaid）の -s だけ替えたもの。
          mermaid = function()
            local theme = vim.o.background == "light" and "neutral" or "dark"
            return { "-i", "{src}", "-o", "{file}", "-b", "transparent", "-t", theme, "-s", "3" }
          end,
        },
      },
      dashboard = {
        preset = {
          header = (function()
            local lines = {
              [[           __                                     __]],
              [[  ___ ___ /\_\  __  __    ___             __  __ /\_\    ___ ___]],
              [[ /' __` __\/\ \/\ \/\ \  /'__`\   _______/\ \/\ \\/\ \ /' __` __`\]],
              [[/\ \/\ \/\ \ \ \ \ \_\ \/\ \L\.\_/\______\ \ \_/ |\ \ \/\ \/\ \/\ \]],
              [[\ \_\ \_\ \_\ \_\/`____ \ \__/.\_\/______/\ \___/  \ \_\ \_\ \_\ \_\]],
              [[ \/_/\/_/\/_/\/_/`/___/> \/__/\/_/         \/__/    \/_/\/_/\/_/\/_/]],
              [[                    /\___/]],
              [[                    \/__/]],
            }
            local max = 0
            for _, l in ipairs(lines) do
              if #l > max then
                max = #l
              end
            end
            for i, l in ipairs(lines) do
              lines[i] = l .. string.rep(" ", max - #l)
            end
            return table.concat(lines, "\n")
          end)(),
        },
      },
      terminal = {
        win = {
          keys = {
            nav_h = { "<C-h>", nav("h", "left", "TmuxNavigateLeft"), desc = "Tmux Navigate Left", mode = "t" },
            nav_j = { "<C-j>", nav("j", "down", "TmuxNavigateDown"), desc = "Tmux Navigate Down", mode = "t" },
            nav_k = { "<C-k>", nav("k", "up", "TmuxNavigateUp"), desc = "Tmux Navigate Up", mode = "t" },
            nav_l = { "<C-l>", nav("l", "right", "TmuxNavigateRight"), desc = "Tmux Navigate Right", mode = "t" },
          },
        },
      },
    },
  },
  -- snacks.image は md 内の画像の幅をウィンドウ全体の幅（行番号・サインの列を含む）で
  -- 決めるが、画像は行番号の列の右から描くので、上限を外すと右端がその列の幅だけ切れる。
  -- placement が読まれる時に state() を包み、描くたびに「ウィンドウ幅 - 行番号の列 - 字下げ
  -- - 右の余白 2」を inline 画像の max_width にする（余白は 1 行に収まる小さな画像で snacks が
  -- 幅を 2 足すぶんも吸収する）。snacks の内部（placement の state / wins / opts）に
  -- 頼るので、失敗した時は何もせず元の動きに任せる。画像ファイルを直接開いた時の
  -- placement にも、幅・高さ 297 の上限を付ける。
  {
    "snacks.nvim",
    opts = function()
      local name = "snacks.image.placement"
      package.preload[name] = function()
        package.preload[name] = nil
        local P
        for i = 2, #package.loaders do
          local loader = package.loaders[i](name)
          if type(loader) == "function" then
            P = loader(name)
            break
          end
        end
        if type(P) ~= "table" or type(P.state) ~= "function" then
          return P
        end
        local state = P.state
        P.state = function(self)
          pcall(function()
            -- 画像ファイルを直接開いた時の placement は上限を持たないので、全画面で
            -- 297 を超えないよう同じ上限を付ける（理由は image.doc の max_width の説明）。
            self.opts.max_width = math.min(self.opts.max_width or 297, 297)
            self.opts.max_height = math.min(self.opts.max_height or 297, 297)
            if not self.opts.inline then
              return
            end
            -- リスト・引用の中の画像は書き始めの列だけ右へずらして描かれる
            -- （placement.lua の offset = range[2]）ので、その分も引く。
            local col = (self.opts.range or self.opts.pos or {})[2] or 0
            local width
            for _, win in ipairs(self:wins()) do
              local info = vim.fn.getwininfo(win)[1]
              width = math.min(width or math.huge, info.width - info.textoff - col - 2)
            end
            if width then
              self._max_width = self._max_width or self.opts.max_width or width
              -- 1 行に収まる inline 画像は snacks が fit の後に幅を 2 足す
              -- （placement.lua の size.width + 2）ので、297 を超えないよう 295 で抑える。
              self.opts.max_width = math.max(1, math.min(self._max_width, width, 295))
            end
          end)
          return state(self)
        end
        return P
      end
    end,
  },
  -- dashboard の項目キーは nowait のバッファローカル map なので、"g" があると
  -- gt / gT（nvim-review のタブから戻った時のタブ移動）が Find Text に食われる。
  -- extras が足す keys も含めて組み上がった後に "g" を "/" へ付け替える。
  {
    "snacks.nvim",
    opts = function(_, opts)
      for _, item in ipairs(vim.tbl_get(opts, "dashboard", "preset", "keys") or {}) do
        if item.key == "g" then
          item.key = "/"
        end
      end
    end,
  },
}
