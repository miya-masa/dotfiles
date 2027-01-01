-- LazyVim の lang.markdown が入れる render-markdown.nvim の上書き。
return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      -- 既定では diff 窓では描画しないので、diffview で表が生のまま見える。
      -- diff 中も描画する。左右の行を揃えるため wrap は diffview 側の hook
      -- (plugins/core.lua) で切っている。
      render = { diff = true },
      -- 既定の 'hide' は ``` の行を conceal_lines で行ごと消すため、diff で
      -- 描画した側だけ行が詰まり左右がずれる。'thin' は行を残して上書きする。
      code = { border = "thin" },
    },
  },
}
