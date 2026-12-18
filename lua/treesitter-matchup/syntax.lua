local api = vim.api
local vts = vim.treesitter
local hl_info = require'treesitter-matchup.third-party.hl-info'
local internal = require'treesitter-matchup.internal'
local unpack = unpack or table.unpack

local M = {}

---@param bufnr integer?
---@return boolean
function M.is_active(bufnr)
  bufnr = bufnr or api.nvim_get_current_buf()
  return (hl_info.active()
    and vim.bo[bufnr].syntax == '')
end

--- Get all nodes that are marked as skip
---@param bufnr integer
function M.get_skips(bufnr)
  local matches = internal.get_matches(bufnr)

  local skips = {} ---@type table<string, true>
  for _, match in ipairs(matches) do
    if match.type == 'skip' then
      local id = ('range_%d_%d_%d_%d'):format(unpack(match.range))
      skips[id] = true
    end
  end

  return skips
end

--- Whether the matchup query for lang can mark nodes as skip
---@param lang string
---@return boolean
local function lang_has_skips(lang)
  local query = vts.query.get(lang, 'matchup')
  if not query then
    return false
  end

  for _, name in ipairs(query.captures) do
    if name == 'skip' or name:match('^skip%.') then
      return true
    end
  end

  return false
end

--- Whether any language get_matches may use at the cursor has skips
---@param bufnr integer
---@return boolean
local function may_skip(bufnr)
  local ok, lang_tree = pcall(vts.get_parser, bufnr)
  if not ok or not lang_tree then
    return false
  end

  local cursor = api.nvim_win_get_cursor(0)
  local row, col = cursor[1] - 1, cursor[2]
  lang_tree:parse({ row, row + 1 })

  local tree = lang_tree:language_for_range({ row, col, row, col })
  while tree ~= nil do
    if lang_has_skips(tree:lang()) then
      return true
    end
    tree = tree:parent()
  end

  return false
end

---@param lnum integer
---@param col integer
---@return boolean
function M.lang_skip(lnum, col)
  local bufnr = api.nvim_get_current_buf()
  if not may_skip(bufnr) then
    return false
  end

  local skips = M.get_skips(bufnr)

  if vim.tbl_isempty(skips) then
    return false
  end

  local success, node = pcall(vts.get_node, {pos = {lnum - 1, col - 1}})
  if not success or not node then
    return false
  end
  local id = ('range_%d_%d_%d_%d'):format(node:range())
  if skips[id] then
    return true
  end

  return false
end

---@param lnum integer
---@param col integer
---@param transparent 1|0
function M.synID(lnum, col, transparent)
  if not M.is_active() then
    return vim.fn.synID(lnum, col, transparent)
  end

  local cursor = { lnum, col - 1 }
  local matches = hl_info.get_treesitter_hl(cursor)
  if #matches < 1 then
    return 0
  end

  -- heuristically get the last group with any hl definitions
  for i = 1, #matches do
    local group = matches[#matches + 1 - i]
    group = group[#group]

    local id = vim.fn.hlID(group)
    local trans_id = vim.fn.synIDtrans(id)
    if vim.fn.synIDattr(trans_id, 'fg') ~= ''
        or vim.fn.synIDattr(trans_id, 'fg') ~= '' then
      return id
    end
  end

  return 0
end

return M
