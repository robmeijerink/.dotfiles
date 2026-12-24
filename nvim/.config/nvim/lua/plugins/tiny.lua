-- =========================================================
-- Plugin: Tiny Utilities (Rob Meijerink)
-- =========================================================
return {
    -- Tim Pope Essentials
    -- Auto-detect indent (spaces / tabs), except in PHP and Blade: their formatters always write 4 spaces.
    {
        "tpope/vim-sleuth",
        event = "VeryLazy",
        init = function()
            vim.g.sleuth_php_heuristics = 0
            vim.g.sleuth_blade_heuristics = 0
        end,
    },
    { "tpope/vim-repeat",                       event = "VeryLazy" },
    { "tpope/vim-eunuch",                       cmd = { "Rename", "SudoWrite", "Delete", "Chmod" } },

    -- Navigation & Editing
    { "nelstrom/vim-visual-star-search",        event = "VeryLazy" },
    { "jessarcher/vim-heritage",                event = "VeryLazy" },
    { "TamaMcGlinn/quickfixdd",                 event = "VeryLazy" },

    -- Syntax & Language Helpers
    { "othree/javascript-libraries-syntax.vim", ft = { "javascript", "typescript", "vue" } },

    -- HTML/XML attributes text object
    {
        'whatyouhide/vim-textobj-xmlattr',
        dependencies = { 'kana/vim-textobj-user' },
        event = "VeryLazy",
    },
}
