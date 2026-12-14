-- Emote bar layout (pure): how many slots the bar shows, its rows and columns, where each slot goes and how
-- big the frame is. The bar shows the favorites in order (slot N = favorites[N] = favorite shortcut N).
-- PURE MODULE: no WoW API calls; UI/EmoteBar.lua passes the saved settings and the favorite count in.
local _, ns = ...

local BarLayout = {}
ns.BarLayout = BarLayout

BarLayout.SLOT = 40 -- slot side
BarLayout.GAP = 4 -- between slots and around the grip and the fold button
BarLayout.PAD = 4 -- inside the frame border
BarLayout.GRIP = 14 -- drag handle on the left (unlocked bar only)
BarLayout.FOLD = 16 -- fold button on the right (unlocked bar only)
BarLayout.TAB_WIDTH = 44 -- folded bar
BarLayout.TAB_HEIGHT = 28

BarLayout.COLUMNS = { 12, 6, 4, 3, 2, 1 } -- 12 x 1, 6 x 2, 4 x 3, 3 x 4, 2 x 6, 1 x 12 (for 12 slots)
BarLayout.SLOT_COUNTS = { 6, 8, 10, 12 }
BarLayout.DEFAULT_COLUMNS = 12
BarLayout.DEFAULT_SLOTS = 10

local function IsOneOf(value, list)
	for _, item in ipairs(list) do
		if item == value then
			return true
		end
	end
	return false
end

--- Puts back the defaults for invalid saved values (PantomimeDB.bar). Returns the same table.
function BarLayout.Normalize(bar)
	if not IsOneOf(bar.columns, BarLayout.COLUMNS) then
		bar.columns = BarLayout.DEFAULT_COLUMNS
	end
	if not IsOneOf(bar.slots, BarLayout.SLOT_COUNTS) then
		bar.slots = BarLayout.DEFAULT_SLOTS
	end
	bar.locked = bar.locked == true
	bar.folded = bar.folded == true
	return bar
end

--- Slots on screen. Unlocked, every slot shows (the free ones as "+" places); locked, only the filled ones,
--- so the bar is as long as the favorites. Always at least one, so a locked bar never vanishes.
function BarLayout.VisibleCount(favoriteCount, slots, locked)
	if not locked then
		return slots
	end
	return math.max(1, math.min(slots, favoriteCount or 0))
end

--- Slot count after a favorite was added: the smallest choice that fits `favoriteCount`, never fewer than
--- `slots`, at most the largest choice. Returns the count and true when the favorites still do not all fit.
function BarLayout.GrowSlots(favoriteCount, slots)
	local largest = BarLayout.SLOT_COUNTS[#BarLayout.SLOT_COUNTS]
	if favoriteCount <= slots then
		return slots, false
	end
	for _, count in ipairs(BarLayout.SLOT_COUNTS) do
		if count >= favoriteCount then
			return count, false
		end
	end
	return largest, true
end

--- Columns and rows actually used: `columns` per row, never more than there are slots.
function BarLayout.Grid(count, columns)
	local used = math.max(1, math.min(count, columns))
	return used, math.ceil(count / used)
end

--- Offset of slot `index` (1-based) from the top-left corner of the slot grid; rows go left to right.
function BarLayout.SlotOffset(index, columns)
	local step = BarLayout.SLOT + BarLayout.GAP
	local column = (index - 1) % columns
	local row = math.floor((index - 1) / columns)
	return column * step, -row * step
end

--- Frame size for `count` slots: the grid plus padding, and the grip and fold button when unlocked.
--- Returns width, height, columns, rows.
function BarLayout.Measure(count, columns, locked)
	local cols, rows = BarLayout.Grid(count, columns)
	local gridWidth = cols * BarLayout.SLOT + (cols - 1) * BarLayout.GAP
	local gridHeight = rows * BarLayout.SLOT + (rows - 1) * BarLayout.GAP
	local width = gridWidth + 2 * BarLayout.PAD
	if not locked then
		width = width + BarLayout.GRIP + BarLayout.FOLD + 2 * BarLayout.GAP
	end
	return width, gridHeight + 2 * BarLayout.PAD, cols, rows
end

local MODIFIERS = { { "SHIFT%-", "S" }, { "CTRL%-", "C" }, { "ALT%-", "A" }, { "META%-", "M" } }

--- Short keycap text for a binding key such as "SHIFT-1" -> "S1" or "NUMPAD3" -> "N3". Returns nil when it
--- is still longer than `maxLength` (default 3), so a slot never shows a clipped keycap.
function BarLayout.ShortKey(key, maxLength)
	if type(key) ~= "string" or key == "" then
		return nil
	end
	local text = key
	for _, pair in ipairs(MODIFIERS) do
		text = text:gsub(pair[1], pair[2])
	end
	text = text:gsub("NUMPAD", "N"):gsub("BUTTON", "M")
	if #text > (maxLength or 3) then
		return nil
	end
	return text
end
