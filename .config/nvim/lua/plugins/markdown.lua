-- Markdown on top of LazyVim's lang.markdown extra (render-markdown + markdown-preview):
-- open the preview through Windows (WSL), tick checkboxes with <leader>mx, quiet the
-- fussy lint rules (.markdownlint-cli2.yaml beside init.lua) and don't reformat notes on save.
if vim.g.vscode then
  return {}
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function(ev)
    vim.b[ev.buf].autoformat = false
    vim.keymap.set("n", "<leader>mx", function()
      local line = vim.api.nvim_get_current_line()
      local new
      if line:match("%[ %]") then
        new = line:gsub("%[ %]", "[x]", 1)
      elseif line:match("%[[xX]%]") then
        new = line:gsub("%[[xX]%]", "[ ]", 1)
      end
      if new then
        vim.api.nvim_set_current_line(new)
      end
    end, { buffer = ev.buf, desc = "Toggle checkbox" })

    -- gx: open the link under the cursor, also a reference link like [mail 9 Dec][14]
    -- whose URL is defined further down as "[14]: https://...". Opens through Windows (wslview).
    vim.keymap.set("n", "gx", function()
      local line = vim.api.nvim_get_current_line()
      local col = vim.api.nvim_win_get_cursor(0)[2] + 1
      local url
      for s, label, ref, e in line:gmatch("()%[([^%]]*)%]%[([^%]]+)%]()") do
        if col >= s and col < e then
          for _, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
            url = l:match("^%[" .. vim.pesc(ref) .. "%]:%s*(%S+)") or url
          end
        end
      end
      if not url then
        for s, u, e in line:gmatch("()%[[^%]]*%]%((https?://[^)]+)%)()") do
          if col >= s and col < e then
            url = u
          end
        end
      end
      url = url or line:match("^%[[^%]]+%]:%s*(%S+)") or vim.fn.expand("<cfile>")
      if url and url:match("^https?://") then
        vim.ui.open(url)
      else
        vim.notify("No link under the cursor", vim.log.levels.WARN)
      end
    end, { buffer = ev.buf, desc = "Open link (also reference links)" })
  end,
})

return {
  {
    "mfussenegger/nvim-lint",
    optional = true,
    opts = {
      linters = {
        ["markdownlint-cli2"] = {
          args = { "--config", vim.fn.stdpath("config") .. "/.markdownlint-cli2.yaml", "-" },
        },
      },
    },
  },
  {
    "iamcco/markdown-preview.nvim",
    init = function()
      if vim.fn.executable("wslview") == 1 then
        vim.g.mkdp_browser = "wslview"
      end
      vim.g.mkdp_echo_preview_url = 1
    end,
  },
}
