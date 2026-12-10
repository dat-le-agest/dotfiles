-- Small floating replacement for vim.ui.input (LSP rename, terminal rename, ...).
-- <CR> confirms, <Esc> cancels; the box opens next to the cursor.
local M = {}

function M.input(opts, on_confirm)
  opts = opts or {}
  local prompt = vim.trim((opts.prompt or "Input"):gsub("[:%s]+$", ""))
  local default = opts.default or ""
  local prev_win = vim.api.nvim_get_current_win()
  local was_terminal = vim.api.nvim_get_mode().mode == "t"

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.b[buf].completion = false -- no blink.cmp popup in this box
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { default })

  local width = math.min(math.max(40, #default + 10, #prompt + 6), vim.o.columns - 4)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "cursor",
    row = 1,
    col = 0,
    width = width,
    height = 1,
    style = "minimal",
    border = "rounded",
    title = " " .. prompt .. " ",
    title_pos = "left",
    noautocmd = true,
  })
  vim.wo[win].winhighlight = "NormalFloat:Normal,FloatBorder:FloatBorder,FloatTitle:Title"
  vim.cmd("startinsert!")

  local done = false
  local function finish(value)
    if done then
      return
    end
    done = true
    vim.cmd("stopinsert")
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    if vim.api.nvim_win_is_valid(prev_win) then
      vim.api.nvim_set_current_win(prev_win)
    end
    vim.schedule(function()
      if on_confirm then
        on_confirm(value)
      end
      if was_terminal and vim.bo.buftype == "terminal" then
        vim.cmd("startinsert")
      end
    end)
  end

  local map = function(modes, lhs, fn)
    vim.keymap.set(modes, lhs, fn, { buffer = buf, nowait = true })
  end
  map({ "i", "n" }, "<CR>", function()
    finish(vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1])
  end)
  map({ "i", "n" }, "<Esc>", function() finish(nil) end)
  map("n", "q", function() finish(nil) end)
  vim.api.nvim_create_autocmd("WinLeave", {
    buffer = buf,
    once = true,
    callback = function() finish(nil) end,
  })
end

return M
