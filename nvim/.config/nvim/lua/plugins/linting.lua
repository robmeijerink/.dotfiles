-- =========================================================
-- Plugin: nvim-lint (Diagnostics) - Rob Meijerink
-- =========================================================

-- The pun binary for the current buffer: the project's vendor/bin, the installer's ~/.pun/bin, or the PATH.
local function pun_bin()
    local candidates = { vim.fn.expand("~/.pun/bin/pun") }
    local vendor = vim.fs.root(vim.api.nvim_buf_get_name(0), "vendor")
    if vendor then
        table.insert(candidates, 1, vendor .. "/vendor/bin/pun")
    end
    for _, path in ipairs(candidates) do
        if vim.fn.executable(path) == 1 then
            return path
        end
    end
    return "pun"
end

-- `pun analyse --format=json` writes PHPStan's JSON: each file's errors under `files`.
local function parse_pun(output)
    local ok, report = pcall(vim.json.decode, output)
    if not ok or type(report) ~= "table" or type(report.files) ~= "table" then
        return {}
    end
    local diagnostics = {}
    for _, file in pairs(report.files) do
        for _, message in ipairs(file.messages or {}) do
            table.insert(diagnostics, {
                lnum = math.max((tonumber(message.line) or 1) - 1, 0),
                col = 0,
                severity = vim.diagnostic.severity.ERROR,
                message = message.message,
                source = "pun",
                code = message.identifier,
            })
        end
    end
    return diagnostics
end

-- Composer 1 wrote vendor/composer/installed.json as a bare list, without the install paths Pun reads the packages by.
local function composer1_vendor(root)
    local file = io.open(root .. "/vendor/composer/installed.json", "r")
    if not file then
        return false
    end
    local start = file:read(64) or ""
    file:close()
    return start:match("^%s*%[") ~= nil
end

-- PHP, the first that applies, and the folder it runs in:
-- 1. Pun with the project's pun.toml.
-- 2. PHPStan, in a project with a PHPStan config (its level, often Larastan).
-- 3. PHPStan, when there is no pun binary or Composer 1 installed the vendor: Pun wouldn't see the packages.
-- 4. Pun with ~/.dotfiles/codestyle/php/pun.toml (PHPStan's level 0, as PHPStan without a config).
local function php_linter(bufnr)
    local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
    local has_pun = vim.fn.executable(pun_bin()) == 1
    local pun_root = vim.fs.root(dir, "pun.toml")
    if has_pun and pun_root then
        return "pun", pun_root
    end
    local phpstan_root = vim.fs.root(dir, { "phpstan.neon", "phpstan.neon.dist", "phpstan.dist.neon" })
    if phpstan_root then
        return "phpstan", phpstan_root
    end
    local root = vim.fs.root(dir, "composer.json") or dir
    if not has_pun or composer1_vendor(root) then
        return "phpstan", root
    end
    return "pun_default", root
end

return {
    "mfussenegger/nvim-lint",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
        local lint = require("lint")

        lint.linters_by_ft = {
            javascript = { "eslint_d" },
            typescript = { "eslint_d" },
            vue = { "eslint_d" },
            python = { "ruff" },
        }

        lint.linters.pun = {
            cmd = pun_bin,
            args = { "analyse", "--format=json" },
            ignore_exitcode = true,
            parser = parse_pun,
        }
        -- Through env, so Pun keeps the rest of the environment (nvim-lint's `env` replaces it all but PATH): most of
        -- these projects allow PHP below 8.3, which Pun refuses without PUN_IGNORE_PHP_CONSTRAINT (documented, but
        -- unsupported).
        lint.linters.pun_default = {
            cmd = "/usr/bin/env",
            args = {
                "PUN_IGNORE_PHP_CONSTRAINT=1", pun_bin, "analyse", "--format=json",
                "--config", vim.fn.expand("~/.dotfiles/codestyle/php/pun.toml"),
            },
            ignore_exitcode = true,
            parser = parse_pun,
        }

        local lint_augroup = vim.api.nvim_create_augroup("lint", { clear = true })

        -- Performance optimization: lint on enter and save, never on InsertLeave. PHP only on open and save, as
        -- entering a buffer again doesn't change its file.
        vim.api.nvim_create_autocmd({ "BufReadPost", "BufEnter", "BufWritePost" }, {
            group = lint_augroup,
            callback = function(args)
                if vim.bo[args.buf].filetype ~= "php" then
                    if args.event ~= "BufReadPost" then
                        lint.try_lint()
                    end
                    return
                end
                if args.event ~= "BufEnter" then
                    local linter, cwd = php_linter(args.buf)
                    lint.try_lint(linter, { cwd = cwd })
                end
            end,
        })
    end,
}
