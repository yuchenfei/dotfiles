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
  local pi = vim.fn.exepath('pi')
  if pi == '' then pi = vim.fn.expand('~/.bun/bin/pi') end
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
        pi = {
          cmd = { pi },
          is_proc = '\\<pi\\>',
        },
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
    local orig_start = rex_backend.start

    -- Register only newly created splits, never an existing CLI discovered by Sidekick.
    function rex_backend:start()
      local result = orig_start(self)
      if self.started and self.rex_block_id then
        local dir = vim.fn.expand('~/.cache/sidekick-rex')
        vim.fn.mkdir(dir, 'p', 448)
        vim.fn.writefile({ self.tool.name }, dir .. '/' .. self.rex_block_id)
        -- The CLI may have set its first title before registration.
        local sync = [[dofile(os.getenv("HOME") .. "/.config/rex/sidekick.lua").sync(rex.session_id, rex.block_id)]]
        vim.system({ 'rex', 'do', '-s', self.rex_block_id, '-b', self.rex_block_id, '-e', sync })
      end
      return result
    end

    -- Sidekick appends a trailing newline to send(); raw `rex send` turns it into Enter.
    -- Use Rex's paste event (respects bracketed paste) and strip the trailing newline.
    function rex_backend:send(text, submit)
      if type(text) ~= 'string' or text == '' then return end
      local body = #text > 1 and text:gsub('\r?\n$', '') or text
      local function paste()
        local payload = vim.json.encode({
          block_id = self.rex_block_id,
          event = { type = 'paste', payload = { text = body } },
        })
        local ok = Util.exec({ 'rex', 'api', 'call', '-s', vim.env.REX_BLOCK, 'block.event', payload })
        if ok and submit then self:submit() end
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

    function rex_backend:organize(command)
      rex_toggle_block(self.rex_block_id, 'show', true)
      self:send(command, true)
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

vim.keymap.set('n', '<leader>ai', function() load_sidekick().toggle({ name = 'pi' }) end, { desc = 'Toggle Pi' })

if vim.fn.executable('iwes') == 1 then
  local home = vim.fn.expand('~/Knowledge')
  local function organize(target, selected)
    load_sidekick()
    local state = require('sidekick.cli.state')
    local existing = state.get({ name = 'pi', attached = true })
    if #existing > 1 then
      return vim.notify('Multiple Pi sessions attached; detach the others first', vim.log.levels.WARN)
    end

    local msg = require('util.notes').request(target, selected)
    if existing[1] then
      local command = msg:gsub('^/skill:organize ', '/new-organize ')
      local term = existing[1].terminal
      if term then
        term:show()
        term:focus()
        vim.api.nvim_chan_send(term.job, '\\27[200~' .. command .. '\\27[201~\\r')
      else
        existing[1].session:organize(command)
      end
      return
    end

    -- A fresh Pi already has an empty session. Avoid pasting into startup dialogs.
    local session = require('sidekick.cli.session')
    session.setup()
    local tool = require('sidekick.config').get_tool('pi')
    table.insert(tool.cmd, msg)
    local instance = session.new({ tool = tool })
    state.attach(state.get_state(instance), { show = true, focus = true })
  end

  local function organize_current(range)
    local file = vim.api.nvim_buf_get_name(0)
    local path = vim.fs.relpath(home, file)
    if not path or not path:match('^[%w_ /\128-\255-]+%.md$') or vim.bo.buftype ~= '' or path == 'AGENTS.md' then
      return vim.notify('Open a Markdown note in ~/Knowledge first', vim.log.levels.WARN)
    end
    if vim.fn.search([[\S]], 'cnw') == 0 then
      return vim.notify('Write something before organizing', vim.log.levels.WARN)
    end
    vim.cmd.update()
    local real = vim.uv.fs_realpath(file)
    if not real or not vim.fs.relpath(home, real) or vim.bo.modified then
      return vim.notify('Cannot organize an unsaved or external file', vim.log.levels.WARN)
    end
    if not range then return organize(path) end

    local target = '--selection ' .. path .. ' ' .. range
    local script = home .. '/.skills/organize/scripts/targets.py'
    local result = vim.system({ 'python3', '-B', script, target }, { text = true }):wait(5000)
    if result.code ~= 0 then
      local err = vim.trim(result.stderr or '')
      return vim.notify(err ~= '' and err or 'Cannot read selection', vim.log.levels.WARN)
    end
    local selection = vim.json.decode(result.stdout)
    organize(target .. ' @' .. selection.digest, selection.notes)
  end

  vim.keymap.set('n', '<leader>no', function() organize_current() end, { desc = 'Organize Current Note' })
  vim.keymap.set('x', '<leader>no', function()
    local a, b = vim.fn.line('v'), vim.fn.line('.')
    vim.cmd('normal! ' .. vim.keycode('<Esc>'))
    organize_current(('%d:%d'):format(math.min(a, b), math.max(a, b)))
  end, { desc = 'Organize Links on Selected Lines' })
  vim.keymap.set('n', '<leader>nO', function() organize('inbox') end, { desc = 'Review Saved Inbox Notes' })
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
  { 'n', 'x' },
  '<leader>at',
  function() load_sidekick().send({ msg = '{this}' }) end,
  { desc = 'Send This to AI' }
)
vim.keymap.set('n', '<leader>af', function() load_sidekick().send({ msg = '{file}' }) end, { desc = 'Send File to AI' })
vim.keymap.set({ 'n', 'x' }, '<leader>ap', function() load_sidekick().prompt() end, { desc = 'Select AI Prompt' })
vim.keymap.set('n', '<leader>aq', function() load_sidekick().close() end, { desc = 'Detach AI CLI' })
