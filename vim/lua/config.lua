-- mise shims first, so every LSP/tool binary below is found
vim.env.PATH = vim.env.HOME .. "/.local/share/mise/shims:" .. vim.env.PATH

require("vimrc")
require("config.options")
require("config.filetypes")
require("config.keymaps")
require("rex.navigation")
require("config.vim_test")


-- UI ----------------------------------------------------------------------
require("pierre").setup({
  gamut = "p3",
  bold = true,
  italic = true,
  styles = {
    comments = { italic = true },
    keywords = { italic = true },
    conditionals = { "italic", "bold" },
    functions = { bold = true },
  },
})
vim.cmd.colorscheme("pierre")

-- Experimental (private vim._core namespace): first suspect for redraw glitches
require("vim._core.ui2").enable()

require("lualine").setup({ options = { theme = "auto", icons_enabled = true } })
require("trouble").setup({})
require("todo-comments").setup()
require("mini.pairs").setup()
require("nvim-highlight-colors").setup({})
require("hlchunk").setup({
  chunk = { enable = true },
  indent = { enable = false },
})


-- Treesitter --------------------------------------------------------------
require("nvim-treesitter").setup()
require("nvim-treesitter").install({
  "c", "lua", "rust", "ruby", "python", "json", "vim", "vimdoc", "yaml", "toml",
  "html", "htmldjango", "css", "javascript", "typescript", "tsx", "query",
  "markdown", "markdown_inline", "embedded_template", -- embedded_template = eruby
})

-- Start treesitter for every filetype that has a parser
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("UserTreesitter", { clear = true }),
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

-- Defaults already cover html/htmldjango/eruby/js/ts/markdown/...
require("nvim-ts-autotag").setup({ opts = { enable_close_on_slash = true } })
require("treesitter-context").setup()


-- LSP ---------------------------------------------------------------------
-- Configure first, then enable. One formatter per filetype (see formatter_for).

-- Same position encoding for every server (ruff prefers UTF-8, the rest UTF-16)
vim.lsp.config("*", {
  capabilities = { general = { positionEncodings = { "utf-16" } } },
})

vim.lsp.config("biome", {
  filetypes = { "javascript", "css", "json", "jsonc" },
})

vim.lsp.config("tailwindcss", {
  -- lspconfig's default list contains VS Code ids that aren't Neovim filetypes
  filetypes = {
    "html", "htmldjango", "eruby", "markdown",
    "css", "scss",
    "javascript", "javascriptreact", "typescript", "typescriptreact",
  },
  settings = {
    tailwindCSS = {
      -- Regex fragments, matched case-insensitively before `=`
      classAttributes = {
        "class", "className", "class:list", "classList", "ngClass",
        ".*className", "extra_class",
      },
      classFunctions = { "tw", "clsx", "tw\\.[a-z-:]+" },
      experimental = {
        -- {{ field|add_class:"..." }} (django-widget-tweaks)
        classRegex = { 'add_class:"([^"]*)"' },
      },
    },
  },
})

vim.lsp.config("ty", {
  settings = { ty = { experimental = { rename = true, autoImport = true } } },
})

vim.lsp.config("ruff", {
  init_options = { settings = { format = { preview = true } } },
})

vim.lsp.config("tsc", {
  settings = { completions = { completeFunctionCalls = true } },
})

vim.lsp.config("ruby_lsp", {
  init_options = {
    formatter = "auto",
    linters = { "rubocop_internal", "erb_lint" },
  },
})

-- Herb is HTML+ERB only
vim.lsp.config("herb_ls", { filetypes = { "eruby" } })

vim.lsp.config("djls", {
  cmd = { "djls", "serve" },
  filetypes = { "htmldjango", "python" },
  root_markers = { "manage.py", "pyproject.toml", ".git" },
})

vim.lsp.enable({
  "biome",
  "djls",
  "herb_ls",
  "jsonls",
  "lua_ls",
  "marksman",
  "ruby_lsp",
  "ruff",
  "superhtml",
  "tailwindcss",
  "tsc",
  "ty",
})

vim.diagnostic.config({
  virtual_text = { current_line = true },
  float = { source = "if_many" },
})


-- Linting (erb_lint as errors) ----------------------------------------------
local lint = require("lint")
lint.linters_by_ft = { eruby = { "erb_lint" } }
lint.linters.erb_lint = require("lint.util").wrap(lint.linters.erb_lint, function(diagnostic)
  diagnostic.severity = vim.diagnostic.severity.ERROR
  return diagnostic
end)

-- nvim-lint only runs when asked to
vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
  group = vim.api.nvim_create_augroup("UserLint", { clear = true }),
  callback = function() lint.try_lint() end,
})


-- Completion --------------------------------------------------------------
require("blink.cmp").setup({
  keymap = { preset = "enter" },
  cmdline = { enabled = true },
  completion = {
    documentation = { auto_show = true, auto_show_delay_ms = 300 },
    ghost_text = { enabled = true },
  },
  signature = { enabled = true },
  fuzzy = { implementation = "prefer_rust_with_warning" },
  sources = {
    -- buffer already ranks below LSP (score_offset -3 by default)
    default = { "lsp", "path", "snippets", "buffer" },
  },
})


-- Formatting --------------------------------------------------------------
-- One formatter per filetype; `false` = don't format. Unlisted filetypes use
-- whatever attached server can format.
local formatter_for = {
  html = "superhtml",
  css = "biome",
  javascript = "biome",
  json = "biome",
  jsonc = "biome",
  python = "ruff",
  ruby = "ruby_lsp",
  eruby = "herb_ls",
}

local function format(bufnr, async)
  local name = formatter_for[vim.bo[bufnr].filetype]
  if name == false then return end
  vim.lsp.buf.format({ bufnr = bufnr, name = name, async = async })
end

vim.g.format_on_save = true

vim.api.nvim_create_autocmd("BufWritePre", {
  group = vim.api.nvim_create_augroup("UserFormatOnSave", { clear = true }),
  callback = function(ev)
    if vim.g.format_on_save then format(ev.buf, false) end
  end,
})

vim.api.nvim_create_user_command("Format", function() format(0, false) end,
  { desc = "Format buffer with LSP" })

vim.api.nvim_create_user_command("FormatToggle", function()
  vim.g.format_on_save = not vim.g.format_on_save
  vim.notify("Format on save: " .. (vim.g.format_on_save and "on" or "off"))
end, { desc = "Toggle format on save" })


-- Keymaps -----------------------------------------------------------------
vim.keymap.set("n", "<space>e", vim.diagnostic.open_float)
vim.keymap.set("n", "<space>q", vim.diagnostic.setloclist)
vim.keymap.set("n", "g/", function() require("fff").live_grep() end, { desc = "LiFFFe grep" })
vim.keymap.set("n", "<C-p>", function() require("fff").find_files() end, { desc = "FFFind files" })

-- K, grn, gra, grr, gri, grt are Neovim defaults; these add your own on top
vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
    vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
    vim.keymap.set("n", "<space>D", vim.lsp.buf.type_definition, opts)
    vim.keymap.set("n", "<space>rn", vim.lsp.buf.rename, opts)
    vim.keymap.set({ "n", "v" }, "<space>ca", vim.lsp.buf.code_action, opts)
    vim.keymap.set("n", "<space>f", function() format(ev.buf, true) end, opts)
  end,
})
