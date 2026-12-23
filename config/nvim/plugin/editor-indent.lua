if vim.g.nvim_lite then return end

vim.pack.add({ 'https://github.com/lukas-reineke/indent-blankline.nvim' })

require('ibl').setup({
  indent = {
    char = '│',
    smart_indent_cap = true,
    highlight = { 'DiagnosticInfo', 'DiagnosticHint', 'DiagnosticWarn', 'DiagnosticError' },
  },
  scope = {
    char = '┊',
    highlight = 'Special',
    show_start = false,
    show_end = false,
  },
  exclude = { filetypes = { 'snacks_picker_preview', 'snacks_dashboard' } },
})
