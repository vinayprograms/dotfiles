local M = {}

local function hi(name, val)
  vim.api.nvim_set_hl(0, name, val)
end

local red = { bg = '#303030', fg = '#cc241d', ctermbg = 236, ctermfg = 'darkred' }
local err = { bg = '#1c1c1c', fg = '#cc241d', ctermbg = 234, ctermfg = 'darkred' }
local gray = { fg = '#928374', ctermfg = 'darkgray' }
local black = { fg = '#282828', ctermfg = 'black' }

function M.apply()
  hi('StatusLineNC', gray)
  vim.cmd('highlight Normal guibg=NONE ctermbg=NONE')
  hi('Special', { fg = '#8ec07c', ctermfg = 'cyan' })
  hi('Comment', { fg = '#578e57', ctermfg = 'cyan' })
  hi('LineNr', { fg = '#a89984', ctermfg = 'gray' })
  hi('SpecialKey', gray)
  hi('ModeMsg', gray)
  hi('MoreMsg', black)
  hi('NonText', black)
  hi('vimGlobal', black)
  hi('ColorColumn', { bg = '#303030', ctermbg = 236 })
  hi('ErrorMsg', err)
  hi('Error', err)
  hi('Search', red)
  hi('CurSearch', red)
  hi('IncSearch', red)
  hi('Todo', red)
  hi('vimTodo', red)
  hi('MatchParen', red)
  hi('goComment', gray)

  hi('SpellBad', { undercurl = true, sp = 'red' })
  hi('SpellCap', { undercurl = true, sp = 'yellow' })
  hi('SpellRare', { undercurl = true, sp = 'blue' })
  hi('SpellLocal', { undercurl = true, sp = 'orange' })

  hi('ExtraWhitespace', { bg = 'red', ctermbg = 'red' })

  -- Markdown (legacy syntax groups and their treesitter equivalents).
  local headings = {
    { fg = '#fabd2f', bold = true, underdouble = true, sp = '#fabd2f', ctermfg = 'yellow' },
    { fg = '#fe8019', bold = true, underline = true, sp = '#fe8019', ctermfg = 'red' },
    { fg = '#8ec07c', bold = true, ctermfg = 'cyan' },
    { fg = '#83a598', bold = true, ctermfg = 'blue' },
    { fg = '#d3869b', italic = true, ctermfg = 'magenta' },
    { fg = '#a89984', italic = true, ctermfg = 'gray' },
  }
  hi('Title', headings[1])
  hi('Operator', headings[1])
  for level, style in ipairs(headings) do
    hi('@markup.heading.' .. level .. '.markdown', style)
    hi('markdownH' .. level, style)
  end
  hi('htmlBold', { fg = '#e4e4e4', bold = true, ctermfg = 254 })
  hi('@markup.strong', { fg = '#e4e4e4', bold = true, ctermfg = 254 })
  hi('markdownCode', { fg = '#458588', ctermfg = 'darkblue' })
  hi('@markup.raw', { fg = '#458588', ctermfg = 'darkblue' })
  hi('@markup.strikethrough', { fg = '#a89984', strikethrough = true, ctermfg = 'lightgray' })
  hi('@markup.strikethrough.markdown_inline', { link = '@markup.strikethrough' })
  hi('markdownStrike', { link = '@markup.strikethrough' })
  hi('mkdStrike', { link = '@markup.strikethrough' })
  hi('mkdCheckedItem', { fg = '#928374', strikethrough = true, ctermfg = 'darkgray' })

  vim.cmd('highlight yamlBlockMappingKey guifg=NONE ctermfg=NONE')

  -- Mode-dependent statusline and cursorline (see statusline.lua).
  hi('StatusLineNormal', { fg = '#928374', bg = '#282828', ctermfg = 'darkgray', ctermbg = 'black' })
  hi('StatusLineInsert', { fg = '#282828', bg = '#fb4934', ctermfg = 'black', ctermbg = 'red' })
  hi('StatusLineVisual', { fg = '#282828', bg = '#8ec07c', ctermfg = 'black', ctermbg = 'cyan' })
  hi('StatusLineReplace', { fg = '#282828', bg = '#fabd2f', ctermfg = 'black', ctermbg = 'yellow' })
  hi('CursorLineNormal', { underline = true, sp = '#a89984' })
  hi('CursorLineInsert', { underline = true, sp = '#ffffff' })
  hi('NormalCursor', { fg = '#282828', bg = '#a89984', ctermfg = 'black', ctermbg = 246 })
  hi('InsertCursor', { fg = '#282828', bg = '#ffffff', ctermfg = 'black', ctermbg = 15 })
  hi('VisualCursor', { fg = '#282828', bg = '#8ec07c', ctermfg = 'black', ctermbg = 108 })
  hi('CursorLineVisual', { underline = true, sp = '#8ec07c' })
  hi('CursorLineReplace', { undercurl = true, sp = '#fabd2f' })
  hi('StatusLine', { link = 'StatusLineNormal' })
  hi('CursorLine', { link = 'CursorLineNormal' })
end

M.apply()

vim.api.nvim_create_autocmd('ColorScheme', {
  group = vim.api.nvim_create_augroup('user_highlights', { clear = true }),
  callback = M.apply,
})

return M
