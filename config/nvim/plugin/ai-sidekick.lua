if vim.g.nvim_lite then return end

local sidekick_cli

local function load_sidekick()
  if sidekick_cli then return sidekick_cli end

  vim.pack.add({
    'https://github.com/folke/sidekick.nvim',
    'https://github.com/willian/sidekick-rex.nvim',
  })

  -- GUI/managed shells may omit Homebrew and user executables from PATH.
  local agy = 'agy'
  if vim.fn.executable(agy) == 0 and vim.fn.executable('/opt/homebrew/bin/agy') == 1 then
    agy = '/opt/homebrew/bin/agy'
  end
  local hermes = 'hermes'
  local hermes_local = vim.fn.expand('~/.local/bin/hermes')
  if vim.fn.executable(hermes) == 0 and vim.fn.executable(hermes_local) == 1 then hermes = hermes_local end
  local dst = 'dst'
  local dst_bun = vim.fn.expand('~/.bun/bin/dst')
  if vim.fn.executable(dst) == 0 and vim.fn.executable(dst_bun) == 1 then dst = dst_bun end

  local use_rex_mux = (vim.env.REX_BLOCK or '') ~= '' and (vim.env.TMUX or '') == '' and vim.fn.executable('rex') == 1
  if use_rex_mux then require('sidekick-rex').setup() end

  require('sidekick').setup({
    nes = { enabled = false },
    cli = {
      win = { layout = 'right' },
      mux = use_rex_mux and {
        enabled = true,
        backend = 'rex',
        create = 'split',
        split = { size = 0.4 },
      } or { enabled = false },
      tools = {
        codex = {}, -- Use Sidekick's built-in Codex configuration.
        opencode = {}, -- Use Sidekick's built-in OpenCode configuration.
        agy = {
          cmd = { agy },
          is_proc = '\\<agy\\>',
          url = 'https://antigravity.google/docs/cli/overview',
        },
        hermes = {
          cmd = { hermes, '--tui' },
          url = 'https://hermes-agent.nousresearch.com/docs/',
        },
        dst = {
          cmd = { dst },
          url = 'https://github.com/ccch1mneyyy/dsh-TUI#readme',
        },
      },
    },
  })

  sidekick_cli = require('sidekick.cli')

  if use_rex_mux then
    local State = require('sidekick.cli.state')
    local Config = require('sidekick.config')
    local Util = require('sidekick.util')
    local rex_backend = require('sidekick-rex.backend')
    local orig_toggle = sidekick_cli.toggle

    -- Sidekick appends a trailing newline to send(); raw `rex send` turns it into Enter.
    -- Use Rex's paste event (respects bracketed paste) and strip the trailing newline.
    function rex_backend:send(text)
      if type(text) ~= 'string' or text == '' then return end
      local body = #text > 1 and text:gsub('\r?\n$', '') or text
      local function paste()
        local payload = vim.json.encode({
          block_id = self.rex_block_id,
          event = { type = 'paste', payload = { text = body } },
        })
        Util.exec({ 'rex', 'api', 'call', '-s', vim.env.REX_BLOCK, 'block.event', payload })
      end
      if self.tool.mux_focus then
        local focus_payload = vim.json.encode({
          block_id = self.rex_block_id,
          event = { type = 'focus', payload = { action = 'in' } },
        })
        Util.exec({ 'rex', 'api', 'call', '-s', vim.env.REX_BLOCK, 'block.event', focus_payload })
        vim.defer_fn(paste, 50)
      else
        paste()
      end
    end

    local function rex_toggle_block(block_id, mode, focus)
      local split = Config.cli.mux.split or {}
      local size = (type(split.size) == 'number' and split.size > 0 and split.size < 1) and split.size or 0.4
      local payload = vim.json.encode({
        block_id = block_id,
        anchor_block_id = vim.env.REX_BLOCK,
        direction = split.vertical == false and 'vertical' or 'horizontal',
        ratio = 1 - size,
        focus = focus ~= false,
        mode = mode,
      })
      vim.system({ 'rex', '-s', vim.env.REX_BLOCK, 'do', '-b', vim.env.REX_BLOCK, 'toggle_sidekick', '--args', payload })
    end

    sidekick_cli.toggle = function(opts)
      local norm = type(opts) == 'string' and { name = opts } or vim.deepcopy(opts or {})
      norm.filter = norm.filter or {}
      norm.filter.name = norm.name or norm.filter.name or nil

      State.with(function(state, attached)
        if state.terminal then
          if not attached then state.terminal:toggle() end
          if state.terminal:is_open() and norm.focus ~= false then state.terminal:focus() end
          return
        end
        local session = state.session
        if session and session.backend == 'rex' and session.rex_block_id then
          rex_toggle_block(session.rex_block_id, attached and 'show' or 'toggle', norm.focus)
          return
        end
        orig_toggle(opts)
      end, {
        attach = true,
        filter = norm.filter,
      })
    end
  end

  return sidekick_cli
end

-- setup() replaces this entry point with Sidekick's native command.
vim.api.nvim_create_user_command('Sidekick', function(args)
  load_sidekick()
  require('sidekick.commands').cmd(args)
end, { nargs = '?', range = true, desc = 'Sidekick' })

vim.keymap.set({ 'n', 't', 'i', 'x' }, '<M-CR>', function() load_sidekick().toggle() end, { desc = 'Sidekick Toggle' })
vim.keymap.set('n', '<leader>aa', function() load_sidekick().toggle() end, { desc = 'Toggle AI CLI' })
vim.keymap.set(
  'n',
  '<leader>as',
  function() load_sidekick().select({ filter = { installed = true } }) end,
  { desc = 'Select AI CLI' }
)
vim.keymap.set(
  'n',
  '<leader>ac',
  function() load_sidekick().toggle({ name = 'codex', focus = true }) end,
  { desc = 'Toggle Codex' }
)
vim.keymap.set(
  'n',
  '<leader>ao',
  function() load_sidekick().toggle({ name = 'opencode', focus = true }) end,
  { desc = 'Toggle OpenCode' }
)
vim.keymap.set(
  'n',
  '<leader>ag',
  function() load_sidekick().toggle({ name = 'agy', focus = true }) end,
  { desc = 'Toggle Antigravity' }
)
vim.keymap.set(
  'n',
  '<leader>ah',
  function() load_sidekick().toggle({ name = 'hermes', focus = true }) end,
  { desc = 'Toggle Hermes' }
)
vim.keymap.set(
  'n',
  '<leader>ad',
  function() load_sidekick().toggle({ name = 'dst', focus = true }) end,
  { desc = 'Toggle dst' }
)
vim.keymap.set(
  { 'n', 'x' },
  '<leader>at',
  function() load_sidekick().send({ msg = '{this}' }) end,
  { desc = 'Send This to AI' }
)
vim.keymap.set('n', '<leader>af', function() load_sidekick().send({ msg = '{file}' }) end, { desc = 'Send File to AI' })
vim.keymap.set({ 'n', 'x' }, '<leader>ap', function() load_sidekick().prompt() end, { desc = 'Select AI Prompt' })
vim.keymap.set('n', '<leader>aq', function() load_sidekick().close() end, { desc = 'Detach AI CLI' })
