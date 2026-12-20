if vim.g.nvim_lite or vim.fn.executable('iwes') == 0 then return end

vim.pack.add({ 'https://github.com/iwe-org/iwe.nvim' })
require('iwe').setup({
  picker = { backend = 'snacks' },
  mappings = { enable_markdown_mappings = false },
  telescope = { enabled = false },
})

-- Global shortcuts always target the personal notebook, regardless of cwd.
local home = vim.fn.expand('~/Knowledge')
local function notes(key, action, desc) vim.keymap.set('n', '<leader>n' .. key, action, { desc = desc }) end

notes('h', function() vim.cmd.edit(home .. '/README.md') end, 'Notebook Home')
notes('f', function() Snacks.picker.files({ cwd = home, ft = 'md' }) end, 'Find Notes')
notes('g', function() Snacks.picker.grep({ cwd = home, ft = 'md' }) end, 'Grep Notes')
local function capture(lines)
  local base = home .. '/inbox/' .. os.date('%Y%m%d%H%M%S')
  local path, suffix = base .. '.md', 1
  while vim.uv.fs_lstat(path) or vim.fn.bufnr(path) ~= -1 do
    suffix = suffix + 1
    path = base .. '-' .. suffix .. '.md'
  end
  vim.fn.mkdir(home .. '/inbox', 'p')
  vim.cmd.edit(path)
  if lines then
    vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
    vim.cmd('normal! G$')
  end
  vim.cmd.startinsert({ bang = true })
end

notes('n', function() capture() end, 'Capture Note')
vim.keymap.set('x', '<leader>nn', function()
  local lines = vim.fn.getregion(vim.fn.getpos('v'), vim.fn.getpos('.'), { type = vim.fn.mode() })
  vim.cmd('normal! ' .. vim.keycode('<Esc>'))
  capture(lines)
end, { desc = 'Capture Selection' })
notes('i', function() Snacks.picker.files({ cwd = home .. '/inbox', ft = 'md' }) end, 'Find Inbox Notes')
notes('N', function()
  vim.ui.input({ prompt = 'Note slug (kebab-case): ' }, function(slug)
    if not slug or slug == '' then return end
    if not slug:match('^[a-z0-9][a-z0-9%-]*$') or slug:find('%-%-') or slug:sub(-1) == '-' then
      return vim.notify('Use lowercase words separated by hyphens', vim.log.levels.WARN)
    end
    vim.ui.input({ prompt = 'Title: ' }, function(title)
      if not title or vim.trim(title) == '' then return end
      local cmd = { 'iwe', 'new', '--key', 'notes/' .. slug, '--', title }
      local result = vim.system(cmd, { cwd = home, text = true }):wait()
      if result.code ~= 0 then return vim.notify(result.stderr, vim.log.levels.ERROR) end
      vim.cmd.edit(vim.trim(result.stdout))
    end)
  end)
end, 'New Named Note')

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('iwe-mappings', { clear = true }),
  callback = function(event)
    local client = vim.lsp.get_client_by_id(event.data.client_id)
    if not client or client.name ~= 'iwes' then return end
    local function map(key, plug, desc, mode)
      vim.keymap.set(mode or 'n', '<leader>n' .. key, '<Plug>(iwe-' .. plug .. ')', { buffer = event.buf, desc = desc })
    end
    map('b', 'picker-backlinks', 'Backlinks')
    map('p', 'picker-paths', 'Note Paths')
    map('r', 'picker-roots', 'Root Notes')
    map('l', 'lsp-link', 'Link Selection', 'x')
  end,
})
