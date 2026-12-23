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

local knowledge = vim.fn.expand('~/Knowledge/')
local function in_knowledge(buf) return vim.startswith(vim.api.nvim_buf_get_name(buf), knowledge) end

local function configure_image_keys(event)
  -- Markwright's rename updates only one buffer, not other notes sharing the image.
  local keys = in_knowledge(event.buf) and { '<leader>mP' } or { '<leader>mp', '<leader>mP' }
  for _, mode in ipairs({ 'n', 'x' }) do
    for _, key in ipairs(keys) do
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
    images = {
      dir = function(buf) return in_knowledge(buf) and (knowledge .. 'assets/notes') or 'assets' end,
      name = 'paste-%Y%m%d-%H%M%S',
      prompt_name = false,
      alt = 'empty',
    },
    lists = { done_date = false },
    diagnostics = { enabled = false }, -- iwes / Marksman
    toc = { update_on_save = false },
    usage = { enabled = false },
  })

  -- setup() attaches the first buffer immediately; run after its FileType hook thereafter.
  configure_image_keys(event)
  vim.api.nvim_create_autocmd('FileType', {
    group = 'markdown-setup',
    pattern = 'markdown',
    callback = configure_image_keys,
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
