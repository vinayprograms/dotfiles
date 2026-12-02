vim.opt.statusline = table.concat({
  '%m%r%h%w',
  ' %l,%c',
  ' (%p%%)',
  '%=',
  '%f    ',
  ' C:%{wordcount().chars}',
  ' W:%{wordcount().words}',
})

local by_mode = {
  n = 'Normal',
  i = 'Insert',
  v = 'Visual',
  V = 'Visual',
  ['\22'] = 'Visual',
  R = 'Replace',
}

local function update()
  local suffix = by_mode[vim.fn.mode()]
  if not suffix then
    return
  end
  vim.api.nvim_set_hl(0, 'StatusLine', { link = 'StatusLine' .. suffix })
  vim.api.nvim_set_hl(0, 'CursorLine', { link = 'CursorLine' .. suffix })
end

vim.api.nvim_create_autocmd({ 'ModeChanged', 'VimEnter', 'BufEnter', 'WinEnter', 'ColorScheme' }, {
  group = vim.api.nvim_create_augroup('user_mode_colors', { clear = true }),
  callback = update,
})
