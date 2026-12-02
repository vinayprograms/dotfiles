local servers = {
  bashls = {
    cmd = { 'bash-language-server', 'start' },
    filetypes = { 'sh', 'bash' },
    root_markers = { '.git' },
  },
  yamlls = {
    cmd = { 'yaml-language-server', '--stdio' },
    filetypes = { 'yaml' },
    root_markers = { '.git' },
  },
  pylsp = {
    cmd = { 'pylsp' },
    filetypes = { 'python' },
    root_markers = { 'pyproject.toml', 'setup.py', 'setup.cfg', 'requirements.txt', '.git' },
  },
  gopls = {
    cmd = { 'gopls' },
    filetypes = { 'go', 'gomod', 'gowork' },
    root_markers = { 'go.work', 'go.mod', '.git' },
  },
}

local enabled = {}
for name, config in pairs(servers) do
  if vim.fn.executable(config.cmd[1]) == 1 then
    vim.lsp.config(name, config)
    table.insert(enabled, name)
  end
end
vim.lsp.enable(enabled)

vim.diagnostic.config({ severity_sort = true })

local group = vim.api.nvim_create_augroup('user_lsp', { clear = true })

vim.api.nvim_create_autocmd('LspAttach', {
  group = group,
  callback = function(ev)
    local function map(lhs, rhs, desc)
      vim.keymap.set('n', lhs, rhs, { buffer = ev.buf, desc = desc })
    end
    map('gd', vim.lsp.buf.definition, 'LSP definition')
    map('gs', vim.lsp.buf.document_symbol, 'LSP document symbols')
    map('gS', vim.lsp.buf.workspace_symbol, 'LSP workspace symbols')
    map('gr', vim.lsp.buf.references, 'LSP references')
    map('gi', vim.lsp.buf.implementation, 'LSP implementation')
    map('gt', vim.lsp.buf.type_definition, 'LSP type definition')
    map('grn', vim.lsp.buf.rename, 'LSP rename')
    map('[g', function() vim.diagnostic.jump({ count = -1, float = true }) end, 'Previous diagnostic')
    map(']g', function() vim.diagnostic.jump({ count = 1, float = true }) end, 'Next diagnostic')
    map('K', vim.lsp.buf.hover, 'LSP hover')
  end,
})

vim.api.nvim_create_autocmd('BufWritePre', {
  group = group,
  pattern = { '*.go', '*.rs' },
  callback = function(ev)
    if #vim.lsp.get_clients({ bufnr = ev.buf, method = 'textDocument/formatting' }) > 0 then
      vim.lsp.buf.format({ bufnr = ev.buf, timeout_ms = 1000 })
    end
  end,
})
