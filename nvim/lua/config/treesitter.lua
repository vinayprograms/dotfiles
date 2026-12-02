local parsers = {
  'go', 'gomod', 'gosum', 'gowork', 'bash', 'yaml', 'python', 'ruby', 'lua',
  'vim', 'vimdoc', 'markdown', 'markdown_inline', 'json', 'c', 'query',
}

local ok, ts = pcall(require, 'nvim-treesitter')
if ok and vim.fn.executable('tree-sitter') == 1 then
  local installed = ts.get_installed and ts.get_installed() or {}
  local have = {}
  for _, lang in ipairs(installed) do
    have[lang] = true
  end
  local missing = vim.tbl_filter(function(lang) return not have[lang] end, parsers)
  if #missing > 0 then
    ts.install(missing)
  end
end

vim.api.nvim_create_autocmd('FileType', {
  group = vim.api.nvim_create_augroup('user_treesitter', { clear = true }),
  callback = function(ev)
    pcall(vim.treesitter.start, ev.buf)
    -- karya.vim layers regex :syntax rules on markdown, which TS disables.
    if ev.match == 'markdown' and vim.fn.exists('g:loaded_karya') == 1 then
      vim.bo[ev.buf].syntax = 'ON'
    end
  end,
})
