-- Manage several toggleterm terminals in the same spot: new / kill / next / previous.
-- Used by the <M-n> <M-x> <M-h> <M-l> <M-r> keymaps set on each terminal buffer.
local M = {}

local function terms()
  return require("toggleterm.terminal")
end

-- The terminal in the current buffer, if any
local function current()
  local id = vim.b.toggle_number
  return id and terms().get(id) or nil
end

-- Hide `from` and show `to` in the same place, then go to insert mode
local function swap(from, to)
  if from and from:is_open() then
    from:close()
  end
  if not to:is_open() then
    to:open()
  else
    to:focus()
  end
  vim.cmd("startinsert")
end

function M.new()
  local cur = current()
  local term = terms().Terminal:new({ direction = cur and cur.direction or "float" })
  swap(cur, term)
end

function M.cycle(step)
  local list = terms().get_all()
  local cur = current()
  if not cur or #list < 2 then
    return
  end
  for i, t in ipairs(list) do
    if t.id == cur.id then
      swap(cur, list[(i - 1 + step) % #list + 1])
      return
    end
  end
end

function M.kill()
  local cur = current()
  if not cur then
    return
  end
  local list = terms().get_all()
  local next_term
  for i, t in ipairs(list) do
    if t.id == cur.id then
      next_term = list[i + 1] or list[i - 1]
      break
    end
  end
  cur:shutdown()
  if next_term then
    swap(nil, next_term)
  end
end

-- Rename the terminal in the current window (shown in the tab bar)
function M.rename()
  local cur = current()
  if not cur then
    return
  end
  vim.ui.input({ prompt = "Rename terminal", default = cur.display_name or "" }, function(name)
    if name then
      cur.display_name = vim.trim(name) ~= "" and vim.trim(name) or nil
      vim.cmd("redrawstatus!")
    end
  end)
end

-- Show terminal `id` in place of the one in the current window (tab click)
function M.select(id)
  local target = terms().get(id)
  local cur = current()
  if target and (not cur or cur.id ~= target.id) then
    swap(cur, target)
  end
end

-- Tab bar ------------------------------------------------------------------

local function color(group, attr)
  local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
  return hl[attr]
end

-- Colors are taken from the current theme, so they follow :colorscheme
function M.set_highlights()
  local fill = color("NormalFloat", "bg") or color("Normal", "bg")
  local accent = color("Function", "fg") or color("Directory", "fg")
  local muted_bg = color("CursorLine", "bg") or fill
  local muted_fg = color("Comment", "fg")
  local set = vim.api.nvim_set_hl
  set(0, "TermTabFill", { bg = fill })
  set(0, "TermTabActive", { fg = fill, bg = accent, bold = true })
  set(0, "TermTabActiveSep", { fg = accent, bg = fill })
  set(0, "TermTabInactive", { fg = muted_fg, bg = muted_bg })
  set(0, "TermTabInactiveSep", { fg = muted_bg, bg = fill })
  set(0, "TermTabHint", { fg = muted_fg, bg = fill, italic = true })
end

local function tab_label(t)
  local name = t.display_name
  if not name or name == "" then
    name = vim.fn.fnamemodify(t:_display_name(), ":t")
  end
  return string.format(" %d %s ", t.id, name)
end

-- Rendered through 'winbar' of each terminal window; `id` is the terminal shown there
function M.winbar(id)
  local parts = { "%#TermTabFill# " }
  for _, t in ipairs(terms().get_all()) do
    local kind = t.id == id and "Active" or "Inactive"
    table.insert(parts, table.concat({
      ("%%%d@v:lua.require'config.terminals'.click@"):format(t.id),
      "%#TermTab" .. kind .. "Sep#\u{e0ba}",
      "%#TermTab" .. kind .. "# \u{f489}" .. tab_label(t),
      "%#TermTab" .. kind .. "Sep#\u{e0bc}",
      "%X%#TermTabFill# ",
    }))
  end
  table.insert(parts, "%=%#TermTabHint#M-n new  M-h/l switch  M-r rename  M-x kill ")
  return table.concat(parts)
end

-- Click handler for the tab bar: (minwid = terminal id, clicks, button, mods)
function M.click(id, _, button)
  if button == "l" then
    vim.schedule(function()
      M.select(id)
    end)
  end
end

-- Attach the tab bar to a terminal window (toggleterm skips floats itself)
function M.attach_winbar(term)
  if term.hidden or not (term.window and vim.api.nvim_win_is_valid(term.window)) then
    return
  end
  if not M._hl_ready then
    M._hl_ready = true
    M.set_highlights()
    vim.api.nvim_create_autocmd("ColorScheme", { callback = M.set_highlights })
  end
  vim.wo[term.window].winbar = ("%%{%%v:lua.require'config.terminals'.winbar(%d)%%}"):format(term.id)
end

return M
