if vim.g.nvim_lite then return end

---@type AutoSession.Config
local opts = {
  enabled = vim.env.KITTY_SCROLLBACK_NVIM ~= 'true',
  post_restore_cmds = {
    -- Forces Neovim to re-detect the filetype and attach Treesitter
    function() vim.cmd('bufdo e') end,
    -- Startup FileType hooks can override EditorConfig after the session reload.
    function()
      vim.schedule(function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and type(vim.b[buf].editorconfig) == 'table' then
            require('editorconfig').config(buf)
          end
        end
      end)
    end,
  },
}

local function auto_session_setup()
  vim.pack.add({ 'https://github.com/rmagatti/auto-session' })
  require('auto-session').setup(opts)
end

auto_session_setup()
