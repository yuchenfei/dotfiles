if vim.g.nvim_lite then return end

local function aerial_setup()
  vim.pack.add({ 'https://github.com/stevearc/aerial.nvim' })

  require('aerial').setup({
    backends = { 'lsp', 'treesitter', 'markdown', 'asciidoc', 'man' },
    attach_mode = 'global',
    layout = {
      max_width = { 40, 0.25 },
      min_width = 24,
      default_direction = 'prefer_right',
      placement = 'edge',
    },
    use_icon_provider = false,
    icons = {
      Array = '',
      Boolean = '󰨙',
      Class = '',
      Collapsed = '',
      Constant = '󰏿',
      Constructor = '',
      Enum = '',
      EnumMember = '',
      Event = '',
      Field = '',
      File = '',
      Function = '󰊕',
      Interface = '',
      Key = '',
      Method = '󰊕',
      Module = '',
      Namespace = '󰦮',
      Null = '',
      Number = '󰎠',
      Object = '',
      Operator = '',
      Package = '',
      Property = '',
      String = '',
      Struct = '󰆼',
      TypeParameter = '',
      Variable = '󰀫',
      lua = { Package = '' },
    },
    show_guides = true,
    guides = {
      mid_item = '├─',
      last_item = '└─',
      nested_top = '│ ',
      whitespace = '  ',
    },
    on_attach = function(bufnr)
      vim.keymap.set('n', '[a', '<cmd>AerialPrev<cr>', { buffer = bufnr, desc = 'Prev Symbol (Aerial)' })
      vim.keymap.set('n', ']a', '<cmd>AerialNext<cr>', { buffer = bufnr, desc = 'Next Symbol (Aerial)' })
    end,
  })

  vim.keymap.set('n', '<leader>lo', '<cmd>AerialToggle<cr>', { desc = 'Outline (Aerial)' })
  vim.keymap.set('n', '<leader>lO', '<cmd>AerialNavToggle<cr>', { desc = 'Outline Nav (Aerial)' })
end

vim.api.nvim_create_autocmd({ 'BufReadPre', 'BufNewFile' }, {
  group = vim.api.nvim_create_augroup('aerial-setup', { clear = true }),
  once = true,
  callback = aerial_setup,
})
