-- aidiff
-- Review what an AI agent changed (private repo, cloned over SSH)

return {
  url = 'git@github.com:Damian-Wantzing/aidiff.git',
  build = 'make release',
  cmd = 'AIDiff',
  keys = {
    { '<leader>id', '<cmd>AIDiff<cr>', desc = 'a[I]diff: toggle [D]iff viewer' },
    {
      '<leader>is',
      function()
        require('aidiff.cli').run { 'snap', vim.fn.getcwd() }
      end,
      desc = 'a[I]diff: take [S]napshot',
    },
  },
}
