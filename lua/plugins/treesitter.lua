local parsers = {
  "lua", "vim", "vimdoc", "query", "bash",
  "python",
  "javascript", "typescript", "tsx", "html", "css",
  "go", "gomod", "gosum",
  "c", "cpp", "rust", "toml",
  "json", "yaml", "markdown", "markdown_inline",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").install(parsers)

      vim.api.nvim_create_autocmd("FileType", {
        callback = function(args)
          if pcall(vim.treesitter.start, args.buf) then
            vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          end
        end,
      })
    end,
  },
  {
    -- Sticky header: keep the enclosing function/class/if line at the top while scrolling
    "nvim-treesitter/nvim-treesitter-context",
    event = { "BufReadPost", "BufNewFile" },
    keys = {
      { "<leader>cc", "<cmd>TSContext toggle<cr>", desc = "Toggle sticky context" },
      {
        "[x",
        function()
          require("treesitter-context").go_to_context(vim.v.count1)
        end,
        desc = "Jump to context (start of enclosing block)",
      },
    },
    opts = {
      max_lines = 3, -- at most 3 sticky lines
      multiline_threshold = 1, -- show only the first line of a multi-line signature
      trim_scope = "outer", -- when over max_lines, drop the outermost scopes first
    },
  },
}
