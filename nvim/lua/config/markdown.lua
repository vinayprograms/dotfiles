local map = vim.keymap.set

local function wrap_word(mark)
  vim.cmd('normal! viw')
  vim.cmd('normal! c' .. mark .. '\18"' .. mark)
end

local function wrap_line(mark)
  local line = vim.api.nvim_get_current_line()
  vim.api.nvim_set_current_line(mark .. line .. mark)
end

local function wrap_selection(mark)
  local srow, scol = unpack(vim.api.nvim_buf_get_mark(0, '<'))
  local erow, ecol = unpack(vim.api.nvim_buf_get_mark(0, '>'))
  local last = vim.api.nvim_buf_get_lines(0, erow - 1, erow, false)[1] or ''
  ecol = math.min(ecol + 1, #last)
  if vim.fn.visualmode() == 'V' then
    scol, ecol = 0, #last
  end
  vim.api.nvim_buf_set_text(0, erow - 1, ecol, erow - 1, ecol, { mark })
  vim.api.nvim_buf_set_text(0, srow - 1, scol, srow - 1, scol, { mark })
end

local function toggle_checkbox()
  local line = vim.api.nvim_get_current_line()
  local new, count = line:gsub('^(%s*)%- %[ %]', '%1- [x]', 1)
  if count == 0 then
    new = line:gsub('^(%s*)%- %[[xX]%]', '%1- [ ]', 1)
  end
  vim.api.nvim_set_current_line(new)
end

for key, mark in pairs({ b = '**', i = '*', s = '~~' }) do
  map('n', '<Space>m' .. key, function() wrap_word(mark) end)
  map('x', '<Space>m' .. key, function()
    vim.cmd('normal! \27')
    wrap_selection(mark)
  end)
  map('n', '<Space>mg' .. key, function() wrap_line(mark) end)
end

map('n', '<Space>mx', toggle_checkbox, { desc = 'Toggle markdown checkbox' })
map('n', '<Space>ml', 'ciw[<C-r>"]()<Esc>i', { desc = 'Make word a markdown link' })
map('x', '<Space>ml', 'c[<C-r>"]()<Esc>i', { desc = 'Make selection a markdown link' })

local group = vim.api.nvim_create_augroup('user_markdown', { clear = true })

vim.api.nvim_create_autocmd('FileType', {
  group = group,
  pattern = { 'markdown', 'pandoc' },
  callback = function()
    vim.bo.textwidth = 0
    vim.bo.shiftwidth = 2
    vim.bo.softtabstop = 2
  end,
})

-- Strike through checked task items. Window-local, so add per window.
vim.api.nvim_create_autocmd({ 'FileType', 'BufWinEnter', 'WinNew' }, {
  group = group,
  callback = function()
    local is_md = vim.bo.filetype == 'markdown'
    if is_md and not vim.w.checked_item_match then
      vim.w.checked_item_match = vim.fn.matchadd('mkdCheckedItem', [[^\s*- \[[xX]\].*]], 5)
    elseif not is_md and vim.w.checked_item_match then
      pcall(vim.fn.matchdelete, vim.w.checked_item_match)
      vim.w.checked_item_match = nil
    end
  end,
})
