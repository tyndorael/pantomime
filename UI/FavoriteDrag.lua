-- Drag and drop to reorder the Favorites tab, in the list and in the grid. While a drag is on, a small card
-- with the emote follows the cursor and a mint bar marks where it will land; releasing the button drops it.
-- Dragging near the top or bottom edge of the list scrolls it.
-- The OnUpdate lives on the card, so it only runs while a drag is on (the card is hidden otherwise).
local _, ns = ...
local Theme = ns.Theme
local COLOR = Theme.COLOR

local FavoriteDrag = {}
ns.FavoriteDrag = FavoriteDrag

local CARD_HEIGHT = 28
local CARD_MAX_WIDTH = 200
local BAR_THICKNESS = 3
local SCROLL_EDGE = 24 -- band at the top and bottom of the list that scrolls it while dragging
local SCROLL_INTERVAL = 0.08

local card, bar
local drag -- { key, targetKey, after, elapsed }

local function CursorIn(region)
	local x, y = GetCursorPosition()
	local scale = region:GetEffectiveScale()
	return x / scale, y / scale
end

local function HideBar()
	bar:Hide()
	drag.targetKey = nil
end

--- Puts the bar on the near edge of `cell`: above/below it in the list, left/right of it in the grid.
--- Runs from OnUpdate, so it only re-anchors when the spot changes.
local function ShowBar(cell, after, isGrid)
	if bar:IsShown() and bar.cell == cell and bar.after == after and bar.isGrid == isGrid then
		return
	end
	bar.cell, bar.after, bar.isGrid = cell, after, isGrid
	bar:ClearAllPoints()
	if isGrid then
		local offset = after and ns.Grid.GAP / 2 or -ns.Grid.GAP / 2
		bar:SetPoint("TOP", cell, after and "TOPRIGHT" or "TOPLEFT", offset, -4)
		bar:SetPoint("BOTTOM", cell, after and "BOTTOMRIGHT" or "BOTTOMLEFT", offset, 4)
		bar:SetWidth(BAR_THICKNESS)
	else
		bar:SetPoint("LEFT", cell, after and "BOTTOMLEFT" or "TOPLEFT", 4, 0)
		bar:SetPoint("RIGHT", cell, after and "BOTTOMRIGHT" or "TOPRIGHT", -4, 0)
		bar:SetHeight(BAR_THICKNESS)
	end
	bar:Show()
end

local hovered -- set by FindHovered; a module-level callback, so OnUpdate creates no closure per frame

local function FindHovered(cell)
	if cell:IsMouseOver() then
		hovered = cell
	end
end

--- Finds the emote under the cursor and whether the drop goes before or after it.
local function UpdateTarget(box)
	if not box:IsMouseOver() then
		HideBar()
		return
	end
	local isGrid = ns.Panel:IsGridView()
	hovered = nil
	ns.Panel:ForEachVisibleCell(FindHovered)
	local found = hovered
	if not found or found.data.entry.key == drag.key then
		HideBar()
		return
	end
	local x, y = CursorIn(found)
	local centerX, centerY = found:GetCenter()
	local after
	if isGrid then
		after = x > centerX
	else
		after = y < centerY
	end
	drag.targetKey = found.data.entry.key
	drag.after = after
	ShowBar(found, after, isGrid)
end

--- Scrolls the list while the cursor rests on (or just past) its top or bottom edge.
local function AutoScroll(box, elapsed)
	drag.elapsed = drag.elapsed + elapsed
	if drag.elapsed < SCROLL_INTERVAL then
		return
	end
	drag.elapsed = 0
	local x, y = CursorIn(box)
	local left, right, top, bottom = box:GetLeft(), box:GetRight(), box:GetTop(), box:GetBottom()
	if not left or x < left or x > right then
		return
	end
	if y > top - SCROLL_EDGE and y < top + SCROLL_EDGE then
		box:ScrollDecrease()
	elseif y < bottom + SCROLL_EDGE and y > bottom - SCROLL_EDGE then
		box:ScrollIncrease()
	end
end

local function OnUpdate(self, elapsed)
	if not drag then
		self:Hide()
		return
	end
	-- The source row can be recycled by the ScrollBox while scrolling and miss its OnDragStop:
	-- a released button ends the drag here too.
	if not IsMouseButtonDown("LeftButton") then
		FavoriteDrag:Finish()
		return
	end
	local x, y = CursorIn(self)
	self:ClearAllPoints()
	self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x + 14, y)
	local box = ns.Panel:GetScrollBox()
	AutoScroll(box, elapsed)
	UpdateTarget(box)
end

local function Create(panel)
	card = CreateFrame("Frame", nil, panel)
	card:SetFrameStrata("FULLSCREEN_DIALOG")
	card:SetHeight(CARD_HEIGHT)
	Theme.CreateBox(card, 8, COLOR.raised, COLOR.accent, 0.95, 0.8)
	local glyph = Theme.CreateIcon(card, "GlyphBubble", 14, COLOR.muted)
	glyph:SetPoint("LEFT", 9, 0)
	card.Glyph = glyph
	local name = Theme.CreateText(card, "bold", 12)
	name:SetPoint("LEFT", glyph, "RIGHT", 7, 0)
	name:SetPoint("RIGHT", -9, 0)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	card.Name = name
	card:Hide()
	card:SetScript("OnUpdate", OnUpdate)

	-- Above the rows (they live inside the ScrollBox, several frame levels up), below the card.
	bar = CreateFrame("Frame", nil, panel)
	bar:SetFrameStrata("HIGH")
	local fill = bar:CreateTexture(nil, "OVERLAY")
	fill:SetAllPoints()
	fill:SetColorTexture(1, 1, 1, 1)
	Theme.SetColor(fill, COLOR.accent)
	bar:Hide()
end

function FavoriteDrag:IsActive()
	return drag ~= nil
end

--- Starts dragging the favorite shown by `cell` (a list row or a grid tile) of `panel`.
function FavoriteDrag:Start(panel, cell)
	if not card then
		Create(panel)
	end
	local entry = cell.data.entry
	drag = { key = entry.key, elapsed = 0 }
	card.Glyph:SetTexture(Theme.TexturePath("Glyph" .. ns.Runner:IconFor(entry)))
	card.Name:SetText(entry.name)
	card:SetWidth(math.min(CARD_MAX_WIDTH, card.Name:GetUnboundedStringWidth() + 48))
	card:Show()
	OnUpdate(card, 0)
end

--- Ends the drag and drops the favorite where the bar was. Safe to call more than once.
function FavoriteDrag:Finish()
	if not drag then
		return
	end
	local key, targetKey, after = drag.key, drag.targetKey, drag.after
	self:Cancel()
	if targetKey then
		ns.Panel:DropFavorite(key, targetKey, after)
	end
end

--- Ends the drag without moving anything (the panel closed or changed tab).
function FavoriteDrag:Cancel()
	drag = nil
	if card then
		card:Hide()
		bar:Hide()
	end
end
