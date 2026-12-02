local M = {}

-- per tabpage: { right = window handle or nil, stack = array of buffer handles }
local states = {}

local function state()
  for tab in pairs(states) do
    if not vim.api.nvim_tabpage_is_valid(tab) then
      states[tab] = nil
    end
  end

  local tab = vim.api.nvim_get_current_tabpage()
  states[tab] = states[tab] or { right = nil, stack = {} }
  return states[tab]
end

-- open a new window to the right of `anchor` (or the current window)
local function new_right_window(buf, anchor)
  local win = vim.api.nvim_open_win(buf, false, {
    split = 'right',
    win = anchor or 0,
  })
  state().right = win
  return win
end

local function is_claude_window(win)
  local buf = vim.api.nvim_win_get_buf(win)
  local terminal = package.loaded['claudecode.terminal']
  if terminal and terminal.get_active_terminal_bufnr() == buf then
    return true
  end
  -- terminal names are term://{cwd}//{pid}:{cmd}, so only look at the command
  return vim.bo[buf].buftype == 'terminal' and vim.api.nvim_buf_get_name(buf):match '//%d+:.*claude' ~= nil
end

local excluded_filetypes = {
  ['neo-tree'] = true,
  ['dap-repl'] = true,
  qf = true,
  help = true,
}

local function is_excluded_filetype(filetype)
  return excluded_filetypes[filetype] or filetype:match '^dapui_' ~= nil
end

-- windows that may serve as the right window: no floats, side panels or claude code
local function candidate_windows()
  local candidates = {}
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.api.nvim_win_get_config(win).relative == '' and not is_excluded_filetype(vim.bo[buf].filetype) and not is_claude_window(win) then
      candidates[#candidates + 1] = win
    end
  end
  return candidates
end

-- the rightmost candidate window, and whether it is right of another candidate
local function find_rightmost()
  local left_col = math.huge
  local right_col = -1
  local right_win = nil

  for _, win in ipairs(candidate_windows()) do
    local col = vim.api.nvim_win_get_position(win)[2]
    left_col = math.min(left_col, col)
    if col > right_col then
      right_col = col
      right_win = win
    end
  end

  return right_win, right_win ~= nil and right_col > left_col
end

-- determine the right window from the current layout, as a previous right
-- window may have become the only or the left window
local function right_window(buf)
  local rightmost, is_right = find_rightmost()

  -- all candidates share one column, so there is no right window yet
  if not is_right then
    return new_right_window(buf, rightmost)
  end

  state().right = rightmost
  return rightmost
end

local function remove_all(list, value)
  for index = #list, 1, -1 do
    if list[index] == value then
      table.remove(list, index)
    end
  end
end

M.set_buffer_in_right = function(buf)
  local stack = state().stack
  local window = right_window(buf)
  local current = vim.api.nvim_win_get_buf(window)

  remove_all(stack, buf)

  if current ~= buf then
    stack[#stack + 1] = current
  end

  vim.api.nvim_win_set_buf(window, buf)
end

-- close the aidiff view if it is open: nil when it was not open, false when it
-- stays open because its diff has unsaved edits
M.close_aidiff = function()
  local diffview = package.loaded['aidiff.diffview']
  if not diffview or not diffview.find_windows().sidebar then
    return nil
  end
  require('aidiff.sidebar').close()
  return diffview.find_windows().sidebar == nil
end

M.activate_right = function()
  vim.api.nvim_set_current_win(right_window(vim.api.nvim_get_current_buf()))
end

vim.api.nvim_create_autocmd('WinClosed', {
  callback = function(args)
    local closed = tonumber(args.match)
    local tab = vim.api.nvim_win_get_tabpage(closed)
    local tab_state = states[tab]

    -- only restore when the right window itself is closed from within it (e.g. :q),
    -- not when it is closed as a side effect of :only, :tabclose or another window
    if not tab_state or closed ~= tab_state.right or closed ~= vim.api.nvim_get_current_win() or find_rightmost() ~= closed then
      return
    end

    vim.schedule(function()
      if not vim.api.nvim_tabpage_is_valid(tab) or tab ~= vim.api.nvim_get_current_tabpage() then
        return
      end

      local stack = tab_state.stack
      local next = table.remove(stack)
      while next and not vim.api.nvim_buf_is_valid(next) do
        next = table.remove(stack)
      end

      if next then
        new_right_window(next, find_rightmost())
      end
    end)
  end,
})

return M
