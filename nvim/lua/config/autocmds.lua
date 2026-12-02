local group = vim.api.nvim_create_augroup('user_autocmds', { clear = true })
local autocmd = function(event, opts)
  opts.group = group
  vim.api.nvim_create_autocmd(event, opts)
end

-- Open every file argument in its own tab.
autocmd('VimEnter', {
  nested = true,
  callback = function()
    if vim.fn.argc() > 1 then
      vim.cmd('tab all')
    end
  end,
})

-- Pick a file with fzf when nvim is started on a directory.
autocmd('VimEnter', {
  callback = function()
    if vim.fn.isdirectory(vim.fn.expand('%')) == 1 and vim.fn.exists('*fzf#run') == 1 then
      vim.fn['fzf#run'](vim.fn['fzf#wrap']({ source = 'find . -type f', sink = 'e' }))
    end
  end,
})

-- Restore cursor to the last edit position.
autocmd('BufReadPost', {
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    local lines = vim.api.nvim_buf_line_count(ev.buf)
    if mark[1] > 1 and mark[1] <= lines then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Autosave all modified buffers after 'updatetime' of inactivity.
-- Buffers whose file changed on disk are left for the conflict diff.
autocmd({ 'CursorHold', 'CursorHoldI' }, {
  callback = function()
    local filewatch = require('config.filewatch')
    filewatch.check()
    local saved = false
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      if vim.bo[buf].buflisted and vim.bo[buf].modified and vim.bo[buf].buftype == ''
        and vim.api.nvim_buf_get_name(buf) ~= '' and not filewatch.is_conflict(buf) then
        vim.api.nvim_buf_call(buf, function()
          vim.cmd('silent! update')
        end)
        saved = true
      end
    end
    if saved then
      vim.api.nvim_echo({ { 'Buffers autosaved' } }, false, {})
    end
  end,
})

-- Highlight trailing whitespace in every window.
autocmd({ 'VimEnter', 'WinNew', 'BufWinEnter' }, {
  callback = function()
    if vim.w.extra_ws_match then
      return
    end
    vim.w.extra_ws_match = vim.fn.matchadd('ExtraWhitespace', [[\s\+$]])
  end,
})

-- 'formatoptions' is reset by ftplugins, so re-apply it per buffer.
autocmd('FileType', {
  callback = function()
    vim.cmd('setlocal fo-=t fo-=r fo-=o fo-=w fo-=a fo-=2 fo-=B fo+=q fo+=j fo+=l fo+=m fo+=M fo+=1')
  end,
})

autocmd('FileType', {
  pattern = { 'yaml', 'bash', 'sh' },
  callback = function()
    vim.bo.shiftwidth = 2
  end,
})

autocmd('FileType', {
  pattern = 'c',
  callback = function()
    vim.bo.shiftwidth = 8
  end,
})

autocmd({ 'BufRead', 'BufNewFile' }, {
  pattern = '.crushrc',
  callback = function()
    vim.bo.syntax = 'off'
  end,
})

-- Restore the terminal's bar cursor on exit.
autocmd('VimLeave', {
  callback = function()
    vim.opt.guicursor = 'a:ver25'
  end,
})
