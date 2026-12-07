-- Grid view layout (pure): turns the panel's flat element list into rows of tiles, and moves the keyboard
-- selection between them. Category headers stay full-width rows, so the "All" tab keeps its sections.
-- PURE MODULE: no WoW API calls; UI/Panel.lua passes widths and element lists in.
local _, ns = ...

local Grid = {}
ns.Grid = Grid

Grid.MIN_TILE_WIDTH = 96
Grid.GAP = 6
Grid.MAX_STRIDE = 8

--- Tiles per row that fit in `width` without going under MIN_TILE_WIDTH (at least 1).
function Grid.Stride(width, minTileWidth, gap)
	minTileWidth = minTileWidth or Grid.MIN_TILE_WIDTH
	gap = gap or Grid.GAP
	local stride = math.floor(((tonumber(width) or 0) + gap) / (minTileWidth + gap))
	return math.max(1, math.min(Grid.MAX_STRIDE, stride))
end

--- Width of each tile when `stride` tiles and their gaps fill `width`.
function Grid.TileWidth(width, stride, gap)
	gap = gap or Grid.GAP
	return math.max(1, math.floor(((tonumber(width) or 0) - (stride - 1) * gap) / stride))
end

--- Groups consecutive emote elements into { kind = "tiles", cells, first, last, stride } rows of at most
--- `stride` cells; any other element (a header) is kept as is and starts a new row after it.
--- Emote elements must already carry their rowIndex (their position in keyboard order).
function Grid.Chunk(elements, stride)
	local rows = {}
	local current
	for _, element in ipairs(elements) do
		if element.kind == "emote" then
			if not current or #current.cells >= stride then
				current = { kind = "tiles", cells = {}, stride = stride }
				rows[#rows + 1] = current
			end
			current.cells[#current.cells + 1] = element
			current.first = current.first or element.rowIndex
			current.last = element.rowIndex
		else
			current = nil
			rows[#rows + 1] = element
		end
	end
	return rows
end

--- Selection after pressing Up (direction -1) or Down (+1): the cell in the same column of the previous
--- or next tile row, or that row's last cell when it is shorter. Stays put at the first/last row.
function Grid.MoveVertical(rows, selected, direction)
	local tileRows = {}
	local here
	for _, row in ipairs(rows) do
		if row.kind == "tiles" then
			tileRows[#tileRows + 1] = row
			if selected >= row.first and selected <= row.last then
				here = #tileRows
			end
		end
	end
	if not here then
		return selected
	end
	local target = tileRows[here + direction]
	if not target then
		return selected
	end
	local column = selected - tileRows[here].first
	return math.min(target.first + column, target.last)
end

--- The tile row that holds rowIndex `selected`, or nil.
function Grid.RowFor(rows, selected)
	for _, row in ipairs(rows) do
		if row.kind == "tiles" and selected >= row.first and selected <= row.last then
			return row
		end
	end
	return nil
end
