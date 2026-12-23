if vim.g.nvim_lite then return end

vim.pack.add({ 'https://github.com/stevearc/conform.nvim' })

local conform = require('conform')
conform.setup({
  default_format_opts = { lsp_format = 'fallback' },
  formatters = {
    -- Keep incomplete snippets unchanged while formatting the other code blocks.
    injected = { options = { ignore_errors = true } },
  },
  formatters_by_ft = {
    lua = { 'stylua' },
    rust = { 'rustfmt' },
    nix = { 'nixfmt' },
    python = { 'ruff_format' },
    toml = { 'taplo' },
    sh = { 'shfmt' },
    javascript = { 'biome' },
    javascriptreact = { 'biome' },
    typescript = { 'biome' },
    typescriptreact = { 'biome' },
    markdown = function(bufnr)
      -- Let the IWE language server format knowledge base notes.
      if vim.fs.root(bufnr, '.iwe') then return {} end
      return { 'prettier' }
    end,
  },
})

vim.keymap.set({ 'n', 'x' }, '<leader>lf', function() conform.format({ async = true }) end, { desc = 'Format' })

vim.keymap.set(
  'n',
  '<leader>lF',
  function() conform.format({ async = true, formatters = { 'injected' }, lsp_format = 'never' }) end,
  { desc = 'Format injected code' }
)
