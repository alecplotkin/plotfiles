return {
    {
        'williamboman/mason.nvim',
        dependencies = {
            'williamboman/mason-lspconfig.nvim',
            'hrsh7th/nvim-cmp',
            'hrsh7th/cmp-nvim-lsp',
            'hrsh7th/cmp-path',
        },
        config = function()
            -- Servers to install and enable; R only on machines that have R
            local servers = { 'basedpyright', 'ruff', 'lua_ls' }
            if vim.fn.executable('Rscript') == 1 then
                table.insert(servers, 'r_language_server')
            end

            -- Mason: manages server binary installation
            require('mason').setup()
            require('mason-lspconfig').setup({
                ensure_installed = servers,
                -- We enable servers explicitly below; otherwise every installed
                -- server (e.g. leftover pylsp/jedi) is auto-enabled too.
                automatic_enable = false,
            })

            -- Capabilities: advertise nvim-cmp completion to all servers
            local capabilities = vim.tbl_deep_extend(
                'force',
                vim.lsp.protocol.make_client_capabilities(),
                require('cmp_nvim_lsp').default_capabilities()
            )

            -- Global defaults (applies to every server)
            vim.lsp.config('*', { capabilities = capabilities })

            vim.lsp.config('lua_ls', {
                cmd = { 'lua-language-server' },
                filetypes = { 'lua' },
                root_markers = { '.luarc.json', '.luarc.jsonc', 'stylua.toml', '.git' },
                settings = {
                    Lua = {
                        runtime = { version = 'LuaJIT' },
                        workspace = { checkThirdParty = false },
                        diagnostics = { globals = { 'vim' } },
                        telemetry = { enable = false },
                    }
                }
            })

            vim.lsp.config('basedpyright', {
                cmd = { 'basedpyright-langserver', '--stdio' },
                filetypes = { 'python' },
                root_markers = { 'pyproject.toml', 'setup.py', 'setup.cfg', 'pyrightconfig.json', '.git' },
                settings = {
                    basedpyright = {
                        -- ruff handles linting/import sorting
                        disableOrganizeImports = true,
                        analysis = {
                            typeCheckingMode = 'standard',
                            autoImportCompletions = true,
                            autoSearchPaths = true,
                            useLibraryCodeForTypes = true,
                            diagnosticMode = 'openFilesOnly',
                        },
                    },
                },
            })

            -- Ruff: lint only; leave hover to basedpyright
            vim.lsp.config('ruff', {
                cmd = { 'ruff', 'server' },
                filetypes = { 'python' },
                root_markers = { 'pyproject.toml', 'ruff.toml', '.ruff.toml', '.git' },
                on_attach = function(client, bufnr)
                    client.server_capabilities.hoverProvider = false

                    -- Sort/organize imports via ruff's source action
                    local function organize_imports()
                        vim.lsp.buf.code_action({
                            context = { only = { 'source.organizeImports.ruff' }, diagnostics = {} },
                            apply = true,
                        })
                    end
                    vim.api.nvim_buf_create_user_command(bufnr, 'RuffOrganizeImports', organize_imports,
                        { desc = 'Ruff: organize imports' })
                    vim.keymap.set('n', '<localleader>oi', organize_imports,
                        { buffer = bufnr, remap = false, desc = 'Ruff: organize imports' })
                end,
            })

            vim.lsp.config('r_language_server', {
                filetypes = { 'r', 'rmd' },
                root_markers = { 'DESCRIPTION', '.Rproj', '.git' },
            })

            -- Activate servers (start when a matching filetype is opened)
            vim.lsp.enable(servers)

            -- Keymaps on attach
            vim.api.nvim_create_autocmd('LspAttach', {
                callback = function(ev)
                    local opts = { buffer = ev.buf, remap = false }
                    vim.keymap.set("n", "<leader>gd",  vim.lsp.buf.definition, opts)
                    vim.keymap.set("n", "K",           vim.lsp.buf.hover, opts)
                    vim.keymap.set("n", "<leader>vws", vim.lsp.buf.workspace_symbol, opts)
                    vim.keymap.set("n", "<leader>vd",  vim.diagnostic.open_float, opts)
                    vim.keymap.set("n", "[d",          vim.diagnostic.goto_next, opts)
                    vim.keymap.set("n", "]d",          vim.diagnostic.goto_prev, opts)
                    vim.keymap.set("n", "<leader>vca", vim.lsp.buf.code_action, opts)
                    vim.keymap.set("n", "<leader>vrr", vim.lsp.buf.references, opts)
                    vim.keymap.set("n", "<leader>vrn", vim.lsp.buf.rename, opts)
                    vim.keymap.set("n", "<C-h>",       vim.lsp.buf.signature_help, opts)
                end
            })

            -- Disable sign column icons
            vim.diagnostic.config({ signs = false })

            -- nvim-cmp completion setup
            local cmp = require('cmp')
            local cmp_select = { behavior = cmp.SelectBehavior.Select }
            cmp.setup({
                snippet = {
                    expand = function(args) require('luasnip').lsp_expand(args.body) end,
                },
                mapping = cmp.mapping.preset.insert({
                    ['<C-p>']     = cmp.mapping.select_prev_item(cmp_select),
                    ['<C-n>']     = cmp.mapping.select_next_item(cmp_select),
                    ['<C-y>']     = cmp.mapping.confirm({ select = true }),
                    ['<C-Space>'] = cmp.mapping.complete(),
                }),
                sources = cmp.config.sources({
                    { name = 'nvim_lsp' },
                    { name = 'luasnip' },
                    { name = 'path' },
                }),
            })
        end,
    },
}
