-- Plugin globals must be set before the plugins load.
vim.g.copilot_enabled = false

-- vim-go: native LSP owns gopls (definition, hover, completion, format).
-- vim-go stays for :GoDebug*, :GoTest, :GoRun, etc.
vim.g.go_gopls_enabled = 0
vim.g.go_code_completion_enabled = 0
vim.g.go_def_mapping_enabled = 0
vim.g.go_doc_keywordprg_enabled = 0
vim.g.go_fmt_autosave = 0
vim.g.go_imports_autosave = 0
vim.g.go_mod_fmt_autosave = 0
vim.g.go_auto_type_info = 0
vim.g.go_debug_windows = {
  vars = 'rightbelow 50vnew',
  out = 'botright 5new',
}
vim.g.go_debug_config = {
  variables = { exclude_categories = { 'Registers' } },
}
vim.g.go_debug_mappings = {
  ['(go-debug-continue)'] = { key = 'c', arguments = '<nowait>' },
  ['(go-debug-next)'] = { key = 'n', arguments = '<nowait>' },
  ['(go-debug-step)'] = { key = 's' },
  ['(go-debug-print)'] = { key = 'p' },
}
vim.g.go_debug_log_output = ''

-- Rebuild treesitter parsers whenever nvim-treesitter is installed/updated.
vim.api.nvim_create_autocmd('PackChanged', {
  group = vim.api.nvim_create_augroup('user_pack_hooks', { clear = true }),
  callback = function(ev)
    local data = ev.data
    if data.spec.name == 'nvim-treesitter' and data.kind ~= 'delete' then
      if not data.active then
        vim.cmd.packadd('nvim-treesitter')
      end
      if vim.fn.executable('tree-sitter') == 1 then
        pcall(vim.cmd, 'TSUpdate')
      end
    end
  end,
})

vim.pack.add({
  'https://github.com/github/copilot.vim',
  'https://github.com/bullets-vim/bullets.vim',
  'https://github.com/fatih/vim-go',
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter', version = 'main' },
  'https://github.com/MeanderingProgrammer/render-markdown.nvim',
  'https://github.com/ellisonleao/gruvbox.nvim',
}, { confirm = false })

vim.o.background = 'dark'
require('gruvbox').setup({ transparent_mode = true })
vim.cmd.colorscheme('gruvbox')

require('render-markdown').setup({
  render_modes = true,
  anti_conceal = { enabled = false },
  heading = {
    position = 'inline',
    icons = { '' },
    sign = false,
    setext = false,
    backgrounds = {},
    width = 'block',
  },
  pipe_table = {
    cell = 'padded',
    wrap = true,
    border_enabled = false,
    border = { '|', '|', '|', '|', '|', '|', '|', '|', '|', '|', '-' },
    alignment_indicator = ':',
    head = 'Delimiter',
    row = 'Delimiter',
  },
  code = { enabled = false },
  bullet = { enabled = false },
  checkbox = { enabled = false },
  quote = { enabled = false },
  dash = { enabled = false },
  link = { enabled = false },
  latex = { enabled = false },
  html = { enabled = false },
  paragraph = { enabled = false },
  inline_highlight = { enabled = false },
  sign = { enabled = false },
  win_options = {
    conceallevel = { rendered = 3 },
    concealcursor = { rendered = '' },
  },
})

-- Local plugins under development.
for _, dir in ipairs({ '~/projects/kavi/plugin/kavi.vim', '~/projects/karya/editors/vim' }) do
  local path = vim.fn.expand(dir)
  if vim.fn.isdirectory(path) == 1 then
    vim.opt.rtp:append(path)
  end
end
