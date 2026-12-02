-- VSCode-style handling of files changed outside nvim:
--   * clean buffers reload automatically (cursor and undo history kept)
--   * buffers with unsaved edits open a diff tab: disk version | your version
--     resolve with :w (keep the merged buffer), :ConflictKeepMine or
--     :ConflictUseDisk
local M = {}

local api = vim.api
local group = api.nvim_create_augroup('user_filewatch', { clear = true })
local watchers = {}
local pending = {}
local conflicts = {}

local function notify(msg, level)
  vim.schedule(function()
    vim.notify(msg, level or vim.log.levels.INFO)
  end)
end

local function display_name(buf)
  return vim.fn.fnamemodify(api.nvim_buf_get_name(buf), ':~:.')
end

local function can_check()
  local mode = api.nvim_get_mode().mode
  return vim.fn.getcmdwintype() == '' and not mode:match('^[cr]')
end

function M.check(buf)
  if not can_check() then
    return
  end
  if buf == nil then
    vim.cmd('silent! checktime')
  elseif api.nvim_buf_is_loaded(buf) then
    vim.cmd('silent! checktime ' .. buf)
  end
end

local flagged = {}

function M.is_conflict(buf)
  return conflicts[buf] ~= nil or flagged[buf] ~= nil
end

local function unwatch(buf)
  local handle = watchers[buf]
  watchers[buf] = nil
  if handle and not handle:is_closing() then
    handle:stop()
    handle:close()
  end
end

local watch

local function on_fs_event(buf)
  if pending[buf] then
    return
  end
  pending[buf] = true
  -- Debounce bursts of events and give atomic saves time to finish renaming.
  vim.defer_fn(function()
    pending[buf] = nil
    if api.nvim_buf_is_valid(buf) then
      watch(buf)
      M.check(buf)
    end
  end, 150)
end

watch = function(buf)
  unwatch(buf)
  if not api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= '' then
    return
  end
  local path = api.nvim_buf_get_name(buf)
  if path == '' or vim.fn.filereadable(path) == 0 then
    return
  end
  local handle = vim.uv.new_fs_event()
  if not handle then
    return
  end
  local ok = handle:start(path, {}, function()
    vim.schedule(function()
      if watchers[buf] == handle then
        on_fs_event(buf)
      end
    end)
  end)
  if not ok then
    handle:close()
    return
  end
  watchers[buf] = handle
end

local function read_disk(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  return ok and lines or {}
end

local function set_disk_lines(state)
  local disk = state.disk
  vim.bo[disk].modifiable = true
  api.nvim_buf_set_lines(disk, 0, -1, false, read_disk(state.path))
  vim.bo[disk].modifiable = false
  vim.bo[disk].modified = false
end

local function finish(buf)
  local state = conflicts[buf]
  if not state then
    return
  end
  conflicts[buf] = nil
  flagged[buf] = nil
  pcall(api.nvim_del_autocmd, state.write_au)
  if api.nvim_buf_is_valid(state.disk) then
    api.nvim_buf_delete(state.disk, { force = true })
  end
  if api.nvim_tabpage_is_valid(state.tab) then
    for _, win in ipairs(api.nvim_tabpage_list_wins(state.tab)) do
      api.nvim_win_call(win, function()
        vim.cmd('diffoff')
      end)
    end
    if #api.nvim_list_tabpages() > 1 then
      vim.cmd('tabclose ' .. api.nvim_tabpage_get_number(state.tab))
    end
  end
end

local function in_buf_window(buf, fn)
  local win = vim.fn.win_findbuf(buf)[1]
  if win then
    api.nvim_win_call(win, fn)
  else
    api.nvim_buf_call(buf, fn)
  end
end

local function source_buf()
  local buf = api.nvim_get_current_buf()
  return vim.b[buf].conflict_source or buf
end

local add_write_au

function M.keep_mine(buf)
  buf = buf or source_buf()
  local state = conflicts[buf]
  if not state then
    return notify('No file conflict for this buffer', vim.log.levels.WARN)
  end
  pcall(api.nvim_del_autocmd, state.write_au)
  local ok, err = pcall(in_buf_window, buf, function()
    vim.cmd('write!')
  end)
  if not ok then
    add_write_au(buf)
    return notify(err, vim.log.levels.ERROR)
  end
  finish(buf)
  watch(buf)
  notify('Saved your version of ' .. display_name(buf) .. ' over the disk changes')
end

function M.use_disk(buf)
  buf = buf or source_buf()
  if not conflicts[buf] then
    return notify('No file conflict for this buffer', vim.log.levels.WARN)
  end
  in_buf_window(buf, function()
    vim.cmd('edit!')
  end)
  finish(buf)
  watch(buf)
  notify('Reloaded ' .. display_name(buf) .. ' from disk (u to get your edits back)')
end

-- While in conflict, :w means "keep my (possibly merged) buffer".
add_write_au = function(buf)
  local state = conflicts[buf]
  state.write_au = api.nvim_create_autocmd('BufWriteCmd', {
    group = group,
    buffer = buf,
    nested = true,
    callback = function(ev)
      local function canon(path)
        return vim.fn.resolve(vim.fn.fnamemodify(path, ':p'))
      end
      local target = vim.fn.fnamemodify(ev.match, ':p')
      if canon(target) == canon(state.path) then
        M.keep_mine(buf)
      else
        pcall(api.nvim_del_autocmd, state.write_au)
        vim.cmd('write ' .. vim.fn.fnameescape(target))
        add_write_au(buf)
      end
    end,
  })
end

local function show_conflict(buf)
  if not api.nvim_buf_is_valid(buf) then
    flagged[buf] = nil
    return
  end
  if api.nvim_get_mode().mode:match('^[iR]') then
    api.nvim_create_autocmd('InsertLeave', {
      group = group,
      once = true,
      callback = function()
        vim.schedule(function()
          show_conflict(buf)
        end)
      end,
    })
    return
  end
  local name = display_name(buf)
  local existing = conflicts[buf]
  if existing and api.nvim_buf_is_valid(existing.disk) then
    set_disk_lines(existing)
    if api.nvim_tabpage_is_valid(existing.tab) then
      for _, win in ipairs(api.nvim_tabpage_list_wins(existing.tab)) do
        api.nvim_win_call(win, function()
          vim.cmd('diffupdate')
        end)
      end
    end
    return notify(name .. ' changed on disk again; diff updated', vim.log.levels.WARN)
  end

  local state = { path = api.nvim_buf_get_name(buf) }
  state.disk = api.nvim_create_buf(false, true)
  vim.bo[state.disk].bufhidden = 'wipe'
  vim.b[state.disk].conflict_source = buf
  pcall(api.nvim_buf_set_name, state.disk, 'ondisk://' .. state.path)
  set_disk_lines(state)
  vim.bo[state.disk].filetype = vim.bo[buf].filetype
  conflicts[buf] = state

  local switchbuf = vim.o.switchbuf
  vim.o.switchbuf = ''
  vim.cmd('tab sbuffer ' .. buf)
  vim.o.switchbuf = switchbuf
  state.tab = api.nvim_get_current_tabpage()
  local mine = api.nvim_get_current_win()
  vim.cmd('leftabove vsplit')
  local theirs = api.nvim_get_current_win()
  api.nvim_win_set_buf(theirs, state.disk)

  vim.wo[theirs].winbar = '%#DiffDelete# ON DISK (read-only) %* ' .. name
  vim.wo[mine].winbar = '%#DiffAdd# YOURS (unsaved) %* '
    .. ':w keep yours | :ConflictUseDisk take disk | do pull hunk from disk'
  for _, win in ipairs({ theirs, mine }) do
    api.nvim_win_call(win, function()
      vim.cmd('diffthis')
    end)
  end
  api.nvim_set_current_win(mine)
  add_write_au(buf)
  notify(name .. ' changed on disk while you had unsaved edits', vim.log.levels.WARN)
end

api.nvim_create_autocmd('FileChangedShell', {
  group = group,
  callback = function(ev)
    local buf = ev.buf
    local reason = vim.v.fcs_reason
    local modified = vim.bo[buf].modified

    if reason == 'deleted' then
      vim.v.fcs_choice = ''
      notify(display_name(buf) .. ' was deleted on disk (buffer kept)', vim.log.levels.WARN)
    elseif reason == 'time' then
      vim.v.fcs_choice = ''
    elseif not modified then
      vim.v.fcs_choice = 'reload'
      if conflicts[buf] then
        vim.schedule(function()
          finish(buf)
        end)
      end
    else
      vim.v.fcs_choice = ''
      flagged[buf] = true
      vim.schedule(function()
        show_conflict(buf)
      end)
    end
  end,
})

api.nvim_create_autocmd('FileChangedShellPost', {
  group = group,
  callback = function(ev)
    if vim.v.fcs_choice == 'reload' then
      api.nvim_echo({ { 'Reloaded ' .. display_name(ev.buf) .. ' (changed on disk)' } }, false, {})
    end
  end,
})

api.nvim_create_autocmd({ 'BufReadPost', 'BufWritePost', 'BufFilePost' }, {
  group = group,
  callback = function(ev)
    watch(ev.buf)
  end,
})

api.nvim_create_autocmd({ 'BufUnload', 'BufDelete' }, {
  group = group,
  callback = function(ev)
    unwatch(ev.buf)
    if conflicts[ev.buf] then
      vim.schedule(function()
        finish(ev.buf)
      end)
    end
  end,
})

-- Fallback for changes the watcher misses (network drives, inode swaps).
api.nvim_create_autocmd({ 'FocusGained', 'BufEnter', 'CursorHold', 'TermLeave' }, {
  group = group,
  callback = function()
    M.check()
  end,
})

api.nvim_create_user_command('ConflictKeepMine', function()
  M.keep_mine()
end, { desc = 'Overwrite the file on disk with this buffer' })
api.nvim_create_user_command('ConflictUseDisk', function()
  M.use_disk()
end, { desc = 'Discard unsaved edits and load the file from disk' })

vim.o.autoread = true

return M
