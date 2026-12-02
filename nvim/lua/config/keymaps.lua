local map = vim.keymap.set

map('n', '<Esc><Esc>', '<cmd>nohlsearch<CR>', { silent = true })

-- Tabs
vim.api.nvim_create_user_command('T', 'tabedit <args>', { nargs = 1, complete = 'file' })
vim.api.nvim_create_user_command('E', 'tabedit <args>', { nargs = 1, complete = 'file' })
vim.cmd([[
  cnoreabbrev <expr> t (getcmdtype() == ':' && getcmdline() ==# 't') ? 'T' : 't'
  cnoreabbrev <expr> e (getcmdtype() == ':' && getcmdline() ==# 'e') ? 'E' : 'e'
]])
map('n', 'tn', '<cmd>tabnext<CR>', { silent = true })
map('n', 'tp', '<cmd>tabprevious<CR>', { silent = true })
map('n', 'tt', '<cmd>tabnew<CR>', { silent = true })
map('n', 'tc', '<cmd>tabclose<CR>', { silent = true })

-- Navigation
map({ 'n', 'v' }, 'H', '^')
map({ 'n', 'v' }, 'L', '$')
map('', '<C-n>', '<C-d>')
map('', '<C-p>', '<C-b>')
map('n', 'gh', '<C-o>')
map('n', 'gl', '<C-i>')

map('n', '<Space>h', '<C-w>h')
map('n', '<Space>j', '<C-w>j')
map('n', '<Space>k', '<C-w>k')
map('n', '<Space>l', '<C-w>l')

-- Run current line through bash and replace it with the output
map('n', '<Space>x', ':<C-u>.!bash<CR>')
map('n', '<Space>X', ':.!!<CR>')

local function cfile_relative()
  return vim.fn.fnamemodify(vim.fn.expand('%:p:h') .. '/' .. vim.fn.expand('<cfile>'), ':p')
end
map('n', '<Space>o', function()
  vim.ui.open(cfile_relative())
end, { desc = 'Open file under cursor with system handler' })
map('n', '<Space>e', function()
  vim.cmd.edit(vim.fn.fnameescape(cfile_relative()))
end, { desc = 'Edit file under cursor' })

-- System clipboard
map('x', 'gy', '"+y')
map({ 'n', 'x' }, 'gp', '"+p')
map({ 'n', 'x' }, 'gP', '"+P')

map('n', 'gx', function()
  vim.ui.open(vim.fn.expand('<cfile>'))
end, { desc = 'Open URL under cursor' })

-- ctags
map('n', ',t', ':tag <C-R><C-W><CR>')
map('n', ',b', '<cmd>pop<CR>')
map('n', ',n', '<cmd>tnext<CR>')
map('n', ',p', '<cmd>tprev<CR>')

local function goto_tag_if_only_one()
  local word = vim.fn.expand('<cword>')
  local tags = vim.fn.taglist('^' .. vim.fn.escape(word, '\\^$.*[]~') .. '$')
  if #tags == 1 then
    vim.cmd.tag(word)
  else
    vim.cmd.tjump(word)
  end
end
map('n', 'gd', goto_tag_if_only_one, { silent = true, desc = 'Go to tag' })

-- Delete without yanking in normal mode; visual d/x still cut.
map('n', 'd', '"_d')
map('n', 'x', '"_x')

-- Folding
map('n', '<Tab>', 'za')

-- vim-go debugger
map('', 'gds', '<cmd>GoDebugStop<CR>')
map('', 'gdb', '<cmd>GoDebugBreakpoint<CR>')
