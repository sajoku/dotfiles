-- mise shims first, so every LSP/tool binary below is found
vim.env.PATH = vim.env.HOME .. "/.local/share/mise/shims:" .. vim.env.PATH

-- Require config files
require("vimrc")
require("config.options")
require("config.filetypes")
require("config.keymaps")
require("rex.navigation")

require("config.vim_test")


require('mini.pairs').setup()

require('nvim-highlight-colors').setup({})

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

-- Experimental (private vim._core namespace). If redraw/highlight glitches
-- persist, comment this out first to rule it out.
require('vim._core.ui2').enable()

require("lualine").setup {
  options = {
    --theme = "catppuccin",
    theme = 'auto',
    icons_enabled = true,
  }
}

require("trouble").setup({})


-- Django templates: Vim only detects htmldjango if a `{% extends/block/load %}`
-- shows up in the first lines, so partials/includes become plain `html` and get
-- the wrong parser + LSPs. Force anything under templates/ to htmldjango.
-- (Drop this if config.filetypes already handles it.)
vim.filetype.add({
  pattern = {
    [".*/templates/.*%.html"] = "htmldjango",
  },
})


-- Treesitter --------------------------------------------------------------
require('nvim-treesitter').setup() -- setup before install (sets install dir)

require('nvim-treesitter').install({
  "c", "lua", "rust", "ruby", "python", "json", "vim", "vimdoc", "yaml", "toml",
  "html", "htmldjango", "css", "javascript", "typescript", "tsx", "query",
  "markdown", "markdown_inline", "embedded_template", -- embedded_template = eruby
})

-- Start treesitter for ANY filetype that has a parser installed, instead of a
-- hand-maintained list that drifts from the install list (that drift is why
-- tsx/jsx/markdown/eruby buffers ended up with no highlighting).
vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('UserTreesitter', { clear = true }),
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
    end
  end,
})

require("nvim-ts-autotag").setup({
  opts = {
    enable = true,
    enable_rename = true,
    enable_close = true,
    enable_close_on_slash = true,
    filetypes = {
      "html", "htmldjango",
      "javascript", "typescript", "javascriptreact", "typescriptreact",
      "svelte", "vue", "tsx", "jsx", "rescript", "ts",
      "rb", "ruby", "xml", "php", "markdown", "astro",
      "glimmer", "handlebars", "hbs", "eruby",
    }
  }
})

require("treesitter-context").setup({
  enable = true,
  max_lines = 0,
  trim_scope = "outer",
  min_window_height = 0,
  patterns = {
    default = { "class", "function", "method", "for", "while", "if", "switch", "case" },
    tex = { "chapter", "section", "subsection", "subsubsection" },
    rust = { "impl_item", "struct", "enum" },
    scala = { "object_definition" },
    vhdl = { "process_statement", "architecture_body", "entity_declaration" },
    markdown = { "section" },
    elixir = { "anonymous_function", "arguments", "block", "do_block", "list", "map", "tuple", "quoted_content" },
    json = { "pair" },
    yaml = { "block_mapping_pair" },
  },
  exact_patterns = {},
  zindex = 20,
  mode = "cursor",
  separator = nil,
})


-- LSP ---------------------------------------------------------------------
-- Rule of thumb: configure first, then enable. Each filetype should have ONE
-- formatter (see `formatter_for` below).

-- All servers on one position encoding. Some (ruff) prefer UTF-8, others
-- UTF-16; UTF-16 is the one every server must support. Merges with blink's
-- capabilities rather than replacing them.
vim.lsp.config("*", {
  capabilities = {
    general = { positionEncodings = { "utf-16" } },
  },
})

-- Biome: JS/CSS/JSON. Not htmldjango (it doesn't understand {% %} / {{ }}),
-- not html (superhtml owns html).
vim.lsp.config("biome", {
  filetypes = { "javascript", "css", "json", "jsonc" },
})

-- Default list has ~50 entries, many of them VS Code language ids that aren't
-- Neovim filetypes (django-html, erb, postcss...) -> checkhealth warnings.
vim.lsp.config("tailwindcss", {
  filetypes = {
    "html", "htmldjango", "eruby", "markdown",
    "css", "scss",
    "javascript", "javascriptreact", "typescript", "typescriptreact",
  },
  settings = {
    tailwindCSS = {
      includeLanguages = {
        htmldjango = "html",
      },
      classAttributes = {
        "class", "className", "class:list", "classList", "ngClass",
        "extra_class", ".*className", "add_class", "extra_class="
      },
      classFunctions = { "tw", "clsx", "tw\\.[a-z-:]+" },
      lint = {
        cssConflict = "warning",
        invalidApply = "error",
        invalidConfigPath = "error",
        invalidScreen = "error",
        invalidTailwindDirective = "error",
        invalidVariant = "error",
        recommendedVariantOrder = "warning",
        usedBlocklistedClass = "warning",
        suggestCanonicalClasses = "warning",
      },
      sortSelection = true,
      codeAction = true,
      validate = true,
    }
  },
})

-- superhtml ships in nvim-lspconfig (html + superhtml filetypes, root .git),
-- so no manual vim.lsp.start() needed.

vim.lsp.config("ty", {
  settings = {
    ty = {
      experimental = {
        rename = true,
        autoImport = true,
      },
    },
  },
})

vim.lsp.config("ruff", {
  init_options = {
    settings = { format = { preview = true } }
  }
})

vim.lsp.config("tsc", {
  settings = {
    completions = { completeFunctionCalls = true }
  }
})

-- ruby_lsp already defaults to { "ruby", "eruby" }; `filetypes` inside
-- init_options was ignored anyway, so it's removed.
vim.lsp.config("ruby_lsp", {
  init_options = {
    formatter = "auto",
    linters = { "rubocop_internal", "erb_lint" },
  }
})

-- Herb is an HTML+ERB tool: keep it on eruby only. On html/htmldjango it was
-- a third/fourth server parsing (and formatting) templates it doesn't understand.
vim.lsp.config("herb_ls", {
  filetypes = { "eruby" },
})

vim.lsp.config('djls', {
  cmd = { 'djls', 'serve' },
  filetypes = { 'htmldjango', 'python' },
  root_markers = { 'manage.py', 'pyproject.toml', '.git' },
})

vim.lsp.enable({
  "biome",
  "tailwindcss",
  "superhtml",
  "lua_ls",
  "marksman",
  "ty",
  "ruff",
  "tsc",
  "jsonls",
  "ruby_lsp",
  "herb_ls",
  "djls",
  -- "taplo", "csskit", "html", "cssls", "pyrefly",
})

local lint = require("lint")
lint.linters_by_ft = {
  eruby = { "erb_lint" },
}
lint.linters.erb_lint = require("lint.util").wrap(lint.linters.erb_lint, function(diagnostic)
  diagnostic.severity = vim.diagnostic.severity.ERROR
  return diagnostic
end)


local blink = require("blink.cmp")
blink.setup({
  keymap = { preset = "enter" },
  cmdline = { enabled = true },
  completion = {
    documentation = { auto_show = true, auto_show_delay_ms = 300 },
    menu = { auto_show = true },
    ghost_text = { enabled = true },
  },
  signature = { enabled = true },
  fuzzy = { implementation = "prefer_rust_with_warning" },
  sources = {
    default = { "lsp", "path", "snippets", "buffer", "ripgrep" },
    providers = {
      ripgrep = {
        module = "blink-ripgrep",
        name = "Ripgrep",
        opts = {
          prefix_min_len = 3,
          context_size = 5,
          max_filesize = "1M",
          additional_rg_options = {},
        },
      },
    },
  },
})

-- Diagnostics & LSP keymaps
vim.keymap.set("n", "<space>e", vim.diagnostic.open_float)
vim.keymap.set("n", "<space>q", vim.diagnostic.setloclist)

-- Show warning and errors on the current line
vim.diagnostic.config({
  --virtual_text = { source = "if_many", prefix = "" },
  virtual_text = { current_line = true },
  float = { source = "if_many" },
})

require('hlchunk').setup({
  chunk = {
    enable = true
  },
  indent = {
    enable = false
  }
})


-- Formatting --------------------------------------------------------------
-- One formatter per filetype. Without this, vim.lsp.buf.format() runs EVERY
-- attached server that can format, one after another (e.g. html got
-- superhtml + biome + herb_ls). `false` = don't format on save.
-- Filetypes not listed use whatever attached server can format.
local formatter_for = {
  html = "superhtml",
  htmldjango = false,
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

-- Format on save (toggle with :FormatToggle)
vim.g.format_on_save = true

vim.api.nvim_create_autocmd("BufWritePre", {
  group = vim.api.nvim_create_augroup("UserFormatOnSave", { clear = true }),
  callback = function(ev)
    if vim.g.format_on_save then format(ev.buf, false) end
  end,
})

vim.api.nvim_create_user_command("Format", function()
  format(0, false)
end, { desc = "Format buffer with LSP" })

vim.api.nvim_create_user_command("FormatToggle", function()
  vim.g.format_on_save = not vim.g.format_on_save
  vim.notify("Format on save: " .. (vim.g.format_on_save and "on" or "off"))
end, { desc = "Toggle format on save" })

vim.api.nvim_create_autocmd("LspAttach", {
  group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set("n", "gD", vim.lsp.buf.declaration, opts)
    vim.keymap.set("n", "gd", vim.lsp.buf.definition, opts)
    vim.keymap.set("n", "K", vim.lsp.buf.hover, opts)
    vim.keymap.set("n", "gi", vim.lsp.buf.implementation, opts)
    vim.keymap.set("n", "<space>wa", vim.lsp.buf.add_workspace_folder, opts)
    vim.keymap.set("n", "<space>wr", vim.lsp.buf.remove_workspace_folder, opts)
    vim.keymap.set("n", "<space>wl", function()
      print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
    end, opts)
    vim.keymap.set("n", "<space>D", vim.lsp.buf.type_definition, opts)
    vim.keymap.set("n", "<space>rn", vim.lsp.buf.rename, opts)
    vim.keymap.set({ "n", "v" }, "<space>ca", vim.lsp.buf.code_action, opts)
    vim.keymap.set("n", "gr", vim.lsp.buf.references, opts)
    vim.keymap.set("n", "<space>f", function() format(ev.buf, true) end, opts)
  end,
})


vim.keymap.set('n', 'g/', function() require('fff').live_grep() end, { desc = 'LiFFFe grep' })
vim.keymap.set('n', '<C-p>', function() require('fff').find_files() end, { desc = 'FFFind files' })


require("todo-comments").setup()
