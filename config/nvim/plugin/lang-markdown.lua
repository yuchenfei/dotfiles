if vim.g.nvim_lite then return end

---@type render.md.UserConfig
local opts = {
  anti_conceal = {
    ignore = {
      head_border = true,
      head_background = true,
    },
  },
  completions = { lsp = { enabled = true } },
  heading = {
    render_modes = true, -- Keep rendering while inserting
    icons = { '󰼏 ', '󰎨 ', '󰼑 ', '󰎲 ', '󰼓 ', '󰎴 ' },
    border = false,
  },
  code = {
    position = 'right',
    width = 'block',
    left_pad = 0, -- Keep code aligned with ibl's buffer columns.
    right_pad = 1,
    min_width = 80,
    border = 'thick',
  },
  checkbox = {
    unchecked = { icon = '󰄱', highlight = 'RenderMarkdownUnchecked', scope_highlight = 'RenderMarkdownUnchecked' },
    checked = { icon = '󰄵', highlight = 'RenderMarkdownChecked', scope_highlight = 'RenderMarkdownChecked' },
  },
  pipe_table = {
    preset = 'round',
  },
  link = {
    image = ' ',
    hyperlink = ' ',
    wiki = { icon = ' ', highlight = 'RenderMarkdownWikiLink', scope_highlight = 'RenderMarkdownWikiLink' },
  },
  sign = { enabled = false }, -- Turn off sign rendering
}

local function disable_image_keys(event)
  -- Leave attachment placement undecided; smart image paste is off by default.
  for _, mode in ipairs({ 'n', 'x' }) do
    for _, key in ipairs({ '<leader>mp', '<leader>mP' }) do
      local map = vim.fn.maparg(key, mode, false, true)
      if map.buffer == 1 and vim.startswith(map.desc or '', 'markwright:') then
        vim.keymap.del(mode, key, { buffer = event.buf })
      end
    end
  end
end

local function markdown_setup(event)
  vim.pack.add({ 'https://github.com/edieguez/markwright' })
  require('markwright').setup({
    follow = { key = '' }, -- keep gx
    nav = { next = '', prev = '', outline = false }, -- Snacks references and Aerial
    lists = { done_date = false },
    diagnostics = { enabled = false }, -- iwes / Marksman
    toc = { update_on_save = false },
    usage = { enabled = false },
  })

  -- setup() attaches the first buffer immediately; run after its FileType hook thereafter.
  disable_image_keys(event)
  vim.api.nvim_create_autocmd('FileType', {
    group = 'markdown-setup',
    pattern = 'markdown',
    callback = disable_image_keys,
  })

  vim.pack.add({ 'https://github.com/MeanderingProgrammer/render-markdown.nvim' })

  require('render-markdown').setup(opts)

  Snacks.toggle({
    name = 'Render Markdown',
    get = require('render-markdown').get,
    set = require('render-markdown').set,
  }):map('<leader>tm')
end

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('markdown-setup', { clear = true }),
  pattern = { 'markdown' },
  once = true,
  callback = markdown_setup,
})
