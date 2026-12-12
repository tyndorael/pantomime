-- Grid view: one ScrollBox element is a row of tiles (Core/Grid.lua builds the rows). Each tile shows the
-- emote glyph, its name on up to two lines, the 1-9 keycap and the flags as small icons (icon shape plus
-- color, never color alone). Tiles share the data shape and click/tooltip handling of the list rows.
local _, ns = ...
local Theme = ns.Theme
local COLOR = Theme.COLOR

local EmoteTile = {}
ns.EmoteTile = EmoteTile

EmoteTile.HEIGHT = 76

local GLYPH_SIZE = 22
local FLAG_SIZE = 11
local FLAG_GAP = 3
local KEYCAP_SIZE = 16
local RADIUS = 8

local function OnClick(self, mouseButton)
	ns.Panel:OnRowClick(self, mouseButton)
end

local function OnEnter(self)
	if ns.FavoriteDrag:IsActive() then
		return
	end
	ns.EmoteButton.ShowTooltip(self)
	if self.data then
		ns.Preview:ShowEntry(self.data.entry)
	end
end

local function OnLeave()
	GameTooltip:Hide()
	ns.Preview:Hide()
end

local function CreateShape(tile, layer, subLevel, color, alpha, outline)
	local texture = tile:CreateTexture(nil, layer, nil, subLevel)
	Theme.SetRounded(texture, RADIUS, outline)
	Theme.SetColor(texture, color, alpha)
	texture:SetAllPoints()
	return texture
end

--- Fill + border pair with the SetShown/Hide calls of a single region (like the list row selection).
local function CreateSelection(tile)
	local fill = CreateShape(tile, "BACKGROUND", 2, COLOR.accent, 0.10)
	local border = CreateShape(tile, "BACKGROUND", 3, COLOR.accent, 0.55, true)
	local selection = {}
	function selection.SetShown(_, shown)
		fill:SetShown(shown)
		border:SetShown(shown)
	end
	function selection.Hide(self)
		self:SetShown(false)
	end
	selection:Hide()
	return selection
end

local function CreateTile(parent)
	local tile = CreateFrame("Button", nil, parent)
	tile:SetHeight(EmoteTile.HEIGHT)
	tile:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	tile:RegisterForDrag("LeftButton")

	CreateShape(tile, "BACKGROUND", 0, COLOR.ground, 0.45)
	CreateShape(tile, "BACKGROUND", 1, COLOR.line, 0.8, true)
	CreateShape(tile, "HIGHLIGHT", 0, COLOR.text, 0.06)
	tile.Selected = CreateSelection(tile)

	local glyph = Theme.CreateIcon(tile, "GlyphBubble", GLYPH_SIZE, COLOR.muted)
	glyph:SetPoint("TOP", 0, -12)
	tile.Glyph = glyph

	local name = Theme.CreateText(tile, "bold", 12)
	name:SetPoint("TOP", glyph, "BOTTOM", 0, -5)
	name:SetJustifyH("CENTER")
	name:SetJustifyV("TOP")
	name:SetWordWrap(true)
	name:SetMaxLines(2)
	tile.Name = name

	-- Same field names as the list rows, so EmoteButton.SetHotkey works on tiles too.
	local keycap = CreateFrame("Frame", nil, tile)
	keycap:SetSize(KEYCAP_SIZE, KEYCAP_SIZE)
	keycap:SetPoint("TOPLEFT", 5, -5)
	Theme.CreateRounded(keycap, "ARTWORK", 0, 4, COLOR.ground)
	Theme.CreateRounded(keycap, "ARTWORK", 1, 4, COLOR.line, 1, true)
	local hotkey = Theme.CreateText(keycap, "mono", 10, COLOR.muted)
	hotkey:SetPoint("CENTER", 0, 0)
	keycap:Hide()
	tile.Keycap = keycap
	tile.Hotkey = hotkey

	tile.Favorite = Theme.CreateIcon(tile, "Star", FLAG_SIZE, COLOR.accent, "OVERLAY")
	tile.Sequence = Theme.CreateIcon(tile, "Sequence", FLAG_SIZE, COLOR.text, "OVERLAY")
	tile.Voice = Theme.CreateIcon(tile, "Speaker", FLAG_SIZE, COLOR.voice, "OVERLAY")
	tile.Animated = Theme.CreateIcon(tile, "Pulse", FLAG_SIZE, COLOR.animated, "OVERLAY")

	tile:SetScript("OnClick", OnClick)
	tile:SetScript("OnEnter", OnEnter)
	tile:SetScript("OnLeave", OnLeave)
	tile:SetScript("OnDragStart", ns.EmoteButton.OnDragStart)
	tile:SetScript("OnDragStop", ns.EmoteButton.OnDragStop)
	return tile
end

--- Places the visible flag icons from the top-right corner leftwards.
local function LayoutFlags(tile)
	local previous
	for _, flag in ipairs({ tile.Favorite, tile.Sequence, tile.Voice, tile.Animated }) do
		if flag:IsShown() then
			flag:ClearAllPoints()
			if previous then
				flag:SetPoint("RIGHT", previous, "LEFT", -FLAG_GAP, 0)
			else
				flag:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -6, -6)
			end
			previous = flag
		end
	end
end

local function InitTile(tile, cell)
	local entry = cell.entry
	local isCustom = entry.kind == "custom"
	-- Dimmed: refused by the game last time, hidden or missing in Forever (shown by search or "show hidden").
	local restricted = not isCustom and ns.db.debug.restricted and ns.db.debug.restricted[entry.token]
	restricted = restricted or ns.Usage.IsHiddenEntry(ns.db, entry)
	tile.data = cell

	tile.Glyph:SetTexture(Theme.TexturePath("Glyph" .. ns.Runner:IconFor(entry)))
	Theme.SetColor(tile.Glyph, COLOR.muted, restricted and 0.5 or 1)
	tile.Name:SetText(entry.name)
	Theme.SetTextColor(tile.Name, restricted and COLOR.muted or COLOR.text, restricted and 0.6 or 1)

	ns.EmoteButton.SetHotkey(tile, nil)
	tile.Selected:SetShown(ns.Panel:IsSelected(cell))
	tile.Favorite:SetShown(ns.Usage.IsFavorite(ns.db, entry.key))
	tile.Voice:SetShown(entry.voice == true)
	tile.Animated:SetShown(entry.animated == true)
	local isSequence = isCustom and entry.sequence == true
	tile.Sequence:SetShown(isSequence)
	if isSequence then
		tile.Sequence:SetTexture(Theme.TexturePath(ns.Runner:IsPlaying(entry.key) and "Play" or "Sequence"))
	end
	LayoutFlags(tile)
end

--- Sizes and places the tiles of a row from the row's current width (also called while resizing).
function EmoteTile.LayoutRow(row)
	local data = row.data
	if not data or not row.tiles then
		return
	end
	local width = ns.Grid.TileWidth(row:GetWidth(), data.stride)
	for index = 1, #data.cells do
		local tile = row.tiles[index]
		tile:ClearAllPoints()
		tile:SetPoint("TOPLEFT", (index - 1) * (width + ns.Grid.GAP), 0)
		tile:SetWidth(width)
		tile.Name:SetWidth(width - 12)
	end
end

--- ScrollBox initializer for a { kind = "tiles" } element.
function EmoteTile.InitRow(row, data)
	row.tiles = row.tiles or {}
	row.data = data
	for index, cell in ipairs(data.cells) do
		local tile = row.tiles[index]
		if not tile then
			tile = CreateTile(row)
			row.tiles[index] = tile
		end
		InitTile(tile, cell)
		tile:Show()
	end
	for index = #data.cells + 1, #row.tiles do
		row.tiles[index].data = nil
		row.tiles[index]:Hide()
	end
	EmoteTile.LayoutRow(row)
end

--- Calls func(tile) for every shown tile of a row frame.
function EmoteTile.ForEachTile(row, func)
	for _, tile in ipairs(row.tiles or {}) do
		if tile:IsShown() and tile.data then
			func(tile)
		end
	end
end
