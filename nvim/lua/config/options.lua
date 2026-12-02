local opt = vim.opt

opt.autowrite = true
opt.showmode = true
opt.expandtab = true
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.number = true
opt.ruler = true
opt.relativenumber = true
opt.smartindent = true
opt.showcmd = true
opt.showtabline = 2
opt.textwidth = 75
opt.cursorline = true
opt.cursorlineopt = 'line'
opt.title = false

opt.breakindent = true
opt.linebreak = true
opt.breakindentopt = 'min:40'

opt.spell = true
opt.spelllang = 'en_us'
-- Share the custom dictionary with vim.
local spelldir = vim.fn.expand('~/.vim/spell')
vim.fn.mkdir(spelldir, 'p')
opt.spellfile = spelldir .. '/en.utf-8.add'

opt.shada = "'20,<1000,s1000"

opt.ignorecase = true
opt.smartcase = true

opt.updatetime = 5000

opt.foldenable = true
opt.foldmethod = 'indent'
opt.foldlevel = 99

opt.termguicolors = true
-- Block in normal, blinking bar in insert, blinking underline in replace.
opt.guicursor = 'n-v-c-sm:block,i-ci-ve:ver25-blinkon500-blinkoff500,r-cr-o:hor20-blinkon500-blinkoff500'

for _, dir in ipairs({
  '/opt/homebrew/opt/fzf',
  '/usr/local/opt/fzf',
  '/usr/share/doc/fzf/examples',
  '/usr/share/fzf',
  vim.fn.expand('~/.fzf'),
}) do
  if vim.fn.filereadable(dir .. '/plugin/fzf.vim') == 1 then
    opt.rtp:append(dir)
    break
  end
end
vim.g.fzf_layout = { down = '~40%' }
