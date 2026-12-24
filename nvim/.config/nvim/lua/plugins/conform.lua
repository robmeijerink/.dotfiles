-- =========================================================
-- Plugin: Conform (Auto-formatting) - Rob Meijerink
-- =========================================================

-- The pun binary: the project's vendor/bin, the installer's ~/.pun/bin, or the PATH. Without one, conform skips Pun.
local function pun_command(self, ctx)
    return require("conform.util").find_executable({ "vendor/bin/pun", "~/.pun/bin/pun" }, "pun")(self, ctx)
end

-- Without a formatter, fall back to the LSP, except in PHP: the language server would format in its own style.
local function lsp_format(bufnr)
    return vim.bo[bufnr].filetype == "php" and "never" or "fallback"
end

return {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    keys = {
        {
            "<leader>cf",
            function()
                require("conform").format({ async = true, lsp_format = lsp_format(0) })
            end,
            mode = "",
            desc = "Format buffer",
        },
    },
    opts = {
        formatters_by_ft = {
            lua = { "stylua" },
            php = { "pun", "pint", "pun_default", stop_after_first = true },
            javascript = { "prettierd", "prettier", stop_after_first = true },
            typescript = { "prettierd", "prettier", stop_after_first = true },
            vue = { "prettierd", "prettier", stop_after_first = true },
            css = { "prettierd", "prettier", stop_after_first = true },
            html = { "prettierd", "prettier", stop_after_first = true },
            json = { "prettierd", "prettier", stop_after_first = true },
            blade = { "blade-formatter" },
            go = { "gofmt", "goimports" },
            rust = { "rustfmt" },
            python = { "ruff_organize_imports", "ruff_format" },
        },
        formatters = {
            -- PHP, the first that applies:
            -- 1. Pun with the project's pun.toml, run from that folder (Pun doesn't search upward). `check --fix`
            --    applies the format and lint fixes, as Pint does (`format` alone keeps unused imports).
            -- 2. Pint, in a project that has it: Pun doesn't read pint.json, and the project's Pint version decides.
            -- 3. Pun with ~/.dotfiles/codestyle/php/pun.toml (Pint's default, the laravel preset), unless there is a
            --    pint.json.
            pun = {
                command = pun_command,
                args = { "check", "--fix", "--stdin-filename", "$FILENAME", "-" },
                stdin = true,
                cwd = function(_, ctx)
                    return vim.fs.root(ctx.dirname, "pun.toml")
                end,
                require_cwd = true,
            },
            pint = {
                condition = function(self, ctx)
                    return require("conform.util").find_executable({ "vendor/bin/pint" })(self, ctx) ~= nil
                end,
            },
            pun_default = {
                command = pun_command,
                args = {
                    "check", "--fix", "--config", vim.fn.expand("~/.dotfiles/codestyle/php/pun.toml"),
                    "--stdin-filename", "$FILENAME", "-",
                },
                stdin = true,
                -- Pun refuses a project whose composer.json allows PHP below 8.3 (most of these); this lets it format
                -- them anyway (documented, but unsupported).
                env = { PUN_IGNORE_PHP_CONSTRAINT = "1" },
                condition = function(_, ctx)
                    return vim.fs.root(ctx.dirname, "pint.json") == nil
                end,
            },
            prettierd = {
                env = {
                    PRETTIERD_DEFAULT_CONFIG = vim.fn.expand("~/.dotfiles/codestyle/js/prettier.config.cjs"),
                },
                prepend_args = {
                    "--html-whitespace-sensitivity", "strict",
                },
            },
        },
        format_after_save = function(bufnr)
            return { lsp_format = lsp_format(bufnr) }
        end,
        default_format_opts = {
            timeout_ms = 500,
        },
    },
}
