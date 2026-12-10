return {
  {
    "stevearc/oil.nvim",
    lazy = false,
    dependencies = { "nvim-tree/nvim-web-devicons" },
    keys = {
      { "-", "<cmd>Oil<cr>", desc = "Open parent directory" },
    },
    opts = {
      default_file_explorer = true,
      view_options = { show_hidden = true },
    },
  },
  {
    "nvim-neo-tree/neo-tree.nvim",
    branch = "v3.x",
    cmd = "Neotree",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "MunifTanjim/nui.nvim",
      "nvim-tree/nvim-web-devicons",
    },
    keys = {
      { "<leader>e", "<cmd>Neotree toggle reveal<cr>", desc = "File tree" },
      { "<leader>be", "<cmd>Neotree toggle buffers<cr>", desc = "Buffer list" },
    },
    opts = function()
      -- `o` is the "Order by" prefix by default (oc, od, on, ...); drop it and use `o` to open
      local o_open = {
        ["o"] = "open",
        ["oc"] = "none",
        ["od"] = "none",
        ["og"] = "none",
        ["om"] = "none",
        ["on"] = "none",
        ["os"] = "none",
        ["ot"] = "none",
      }
      -- Folder under the cursor (or the folder containing the file under the cursor).
      -- Focus goes back to the editor window first so results open there, not in the tree.
      local function node_dir(state)
        local node = state.tree:get_node()
        local dir = node.type == "directory" and node.path or vim.fn.fnamemodify(node.path, ":h")
        vim.cmd("wincmd p")
        return dir
      end
      local fs_mappings = vim.tbl_extend("force", o_open, {
        ["F"] = "find_in_dir",
        ["R"] = "replace_in_dir",
        ["<C-r>"] = "refresh", -- R is taken by replace_in_dir
      })
      return {
        close_if_last_window = true,
        window = { width = 32, mappings = { ["o"] = "open" } },
        filesystem = {
          -- Let oil handle opening directories (nvim .); neo-tree is only a sidebar
          hijack_netrw_behavior = "disabled",
          follow_current_file = { enabled = true },
          use_libuv_file_watcher = true,
          filtered_items = { hide_dotfiles = false, hide_gitignored = false },
          window = { mappings = fs_mappings },
          commands = {
            find_in_dir = function(state)
              local dir = node_dir(state)
              require("fzf-lua").live_grep({ cwd = dir })
            end,
            replace_in_dir = function(state)
              local dir = node_dir(state)
              require("grug-far").open({ prefills = { paths = (dir:gsub(" ", "\\ ")) } })
            end,
          },
        },
        buffers = { window = { mappings = o_open } },
        git_status = { window = { mappings = o_open } },
      }
    end,
  },
  {
    "akinsho/toggleterm.nvim",
    version = "*",
    keys = {
      { [[<C-\>]], desc = "Toggle terminal" },
      { "<leader>tf", "<cmd>ToggleTerm direction=float<cr>", desc = "Floating terminal" },
      { "<leader>th", "<cmd>ToggleTerm direction=horizontal<cr>", desc = "Horizontal terminal" },
      { "<leader>tv", "<cmd>ToggleTerm direction=vertical<cr>", desc = "Vertical terminal" },
      { "<leader>ts", "<cmd>TermSelect<cr>", desc = "Select terminal" },
      {
        "<leader>tk",
        function()
          -- Kill the focused terminal, or the last one that was focused
          local terms = require("toggleterm.terminal")
          local id = terms.get_focused_id()
          local term = id and terms.get(id, true) or terms.get_last_focused()
          if term then
            term:shutdown()
          else
            vim.notify("No terminal to kill", vim.log.levels.WARN)
          end
        end,
        desc = "Kill terminal",
      },
      {
        "<leader>gg",
        function()
          -- Lazygit in a large float at the repo root; `q` in lazygit closes it
          local Terminal = require("toggleterm.terminal").Terminal
          Terminal:new({
            cmd = "lazygit",
            dir = "git_dir",
            direction = "float",
            hidden = true, -- keep it out of <C-\> numbering and TermSelect
            close_on_exit = true,
            float_opts = {
              border = "rounded",
              width = function() return math.floor(vim.o.columns * 0.95) end,
              height = function() return math.floor(vim.o.lines * 0.9) end,
            },
          }):toggle()
        end,
        desc = "Lazygit",
      },
    },
    opts = {
      open_mapping = [[<C-\>]],
      direction = "float",
      size = function(term)
        if term.direction == "horizontal" then
          return 15
        elseif term.direction == "vertical" then
          return math.floor(vim.o.columns * 0.4)
        end
      end,
      float_opts = { border = "rounded" },
      -- Tab bar on top of every terminal (see lua/config/terminals.lua)
      on_open = function(term)
        require("config.terminals").attach_winbar(term)
      end,
      on_create = function(term)
        if term.hidden then
          return -- e.g. lazygit: leave its keys alone
        end
        local mgr = require("config.terminals")
        local map = function(lhs, fn, desc)
          vim.keymap.set({ "t", "n" }, lhs, fn, { buffer = term.bufnr, desc = desc })
        end
        vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]], { buffer = term.bufnr, desc = "Terminal: normal mode" })
        map("<M-n>", mgr.new, "New terminal")
        map("<M-x>", mgr.kill, "Kill terminal")
        map("<M-r>", mgr.rename, "Rename terminal")
        map("<M-l>", function() mgr.cycle(1) end, "Next terminal")
        map("<M-h>", function() mgr.cycle(-1) end, "Previous terminal")
      end,
    },
  },
  {
    "MagicDuck/grug-far.nvim",
    cmd = "GrugFar",
    init = function()
      -- grug-far runs `windowCreationCommand` and then uses the current window,
      -- so this command opens a centered float (modal-like) for it to fill
      vim.api.nvim_create_user_command("GrugFarFloat", function()
        local width = math.floor(vim.o.columns * 0.85)
        local height = math.floor(vim.o.lines * 0.8)
        local scratch = vim.api.nvim_create_buf(false, true)
        vim.bo[scratch].bufhidden = "wipe"
        vim.api.nvim_open_win(scratch, true, {
          relative = "editor",
          width = width,
          height = height,
          row = math.floor((vim.o.lines - height) / 2) - 1,
          col = math.floor((vim.o.columns - width) / 2),
          border = "rounded",
          title = " Search & Replace ",
          title_pos = "center",
        })
      end, {})
    end,
    keys = {
      {
        "<leader>sr",
        function()
          require("grug-far").open({ prefills = { search = vim.fn.expand("<cword>") } })
        end,
        desc = "Search & replace (project)",
      },
      {
        "<leader>sr",
        function()
          require("grug-far").with_visual_selection()
        end,
        mode = "v",
        desc = "Search & replace selection (project)",
      },
      {
        "<leader>sf",
        function()
          require("grug-far").open({
            prefills = { search = vim.fn.expand("<cword>"), paths = vim.fn.expand("%") },
          })
        end,
        desc = "Search & replace (current file)",
      },
    },
    opts = {
      windowCreationCommand = "GrugFarFloat", -- open as a centered float
    },
  },
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(buf)
        local gs = require("gitsigns")
        local map = function(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = buf, desc = desc })
        end
        map("]h", function() gs.nav_hunk("next") end, "Next hunk")
        map("[h", function() gs.nav_hunk("prev") end, "Previous hunk")
        map("<leader>gs", gs.stage_hunk, "Stage hunk")
        map("<leader>gr", gs.reset_hunk, "Reset hunk")
        map("<leader>gp", gs.preview_hunk, "Preview hunk")
        map("<leader>gb", function() gs.blame_line({ full = true }) end, "Blame line")
      end,
    },
  },
}
