-- Neo-tree is a Neovim plugin to browse the file system
-- https://github.com/nvim-neo-tree/neo-tree.nvim

return {
  'nvim-neo-tree/neo-tree.nvim',
  version = '*',
  dependencies = {
    'nvim-lua/plenary.nvim',
    'nvim-tree/nvim-web-devicons', -- not strictly required, but recommended
    'MunifTanjim/nui.nvim',
  },
  cmd = 'Neotree',
  keys = {
    {
      '<C-n>',
      function()
        local closed = require('window').close_aidiff()
        if closed == false then
          return
        end
        -- coming from the aidiff view, show the tree instead of toggling it away
        vim.cmd(closed and 'Neotree focus' or 'Neotree toggle')
      end,
      desc = 'NeoTree reveal',
    },
  },
  opts = {
    filesystem = {
      filtered_items = {
        visible = true,
        show_hidden_count = true,
        hide_dotfiles = false,
      },
      use_libuv_file_watcher = true,
      follow_current_file = { enabled = true },
    },
  },
}
