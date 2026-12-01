-- aidiff
-- Review what an AI agent changed (private repo, cloned over SSH)

return {
  url = 'git@github.com:Damian-Wantzing/aidiff.git',
  build = 'make release',
  cmd = 'AIDiff',
  keys = {
    { '<leader>i', '<cmd>AIDiff<cr>', desc = 'aidiff: toggle viewer' },
  },
}
