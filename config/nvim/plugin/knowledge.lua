-- A missing file is only a conflict if this buffer previously read or saved it.
local root = vim.fn.expand('~/Knowledge')
local group = vim.api.nvim_create_augroup('KnowledgeNotes', { clear = true })
vim.api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost', 'BufWritePre' }, {
  group = group,
  pattern = root .. '/**/*.md',
  callback = function(ev)
    local path = vim.api.nvim_buf_get_name(ev.buf)
    if vim.bo[ev.buf].buftype ~= '' or vim.fn.fnamemodify(ev.file, ':p') ~= path then return end
    if ev.event ~= 'BufWritePre' then
      vim.b[ev.buf].knowledge_saved = path
    elseif vim.b[ev.buf].knowledge_saved == path and not vim.uv.fs_stat(path) then
      error('Note moved or deleted; use :saveas with a new path to keep your edits: ' .. path)
    end
  end,
})

vim.api.nvim_create_autocmd({ 'FocusGained', 'BufEnter' }, {
  group = group,
  callback = function(ev)
    local path = vim.b[ev.buf].knowledge_saved
    if path and not vim.bo[ev.buf].modified and vim.uv.fs_stat(path) then vim.cmd.checktime(ev.buf) end
  end,
})
