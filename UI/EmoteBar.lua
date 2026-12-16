-- Emote bar: the favorites as a grid of buttons that stays on screen, like an action bar (off by default;
-- Options, /panto bar, the minimap button menu or a key binding show it). Slot N is favorites[N], the same
-- emote as favorite shortcut N, so the bar needs no data of its own beyond its layout (PantomimeDB.bar).
-- Unlocked: a grip to move it, a fold button and "+" places for free slots. Locked: only the emotes.
-- Folded: a small tab where the bar was. Right-click anywhere on it: layout, slot count, lock, fold, hide.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR
local Layout = ns.BarLayout

local EmoteBar = {}
ns.EmoteBar = EmoteBar

local RADIUS = 8
local GLYPH_SIZE = 22
local PLUS_SIZE = 14
local KEYCAP_HEIGHT = 13
local DOT_SIZE = 3

local frame -- created the first time the bar is shown
local slots = {}

local function BarDB()
	return Layout.Normalize(ns.db.bar)
end

-- Position ---------------------------------------------------------------------------------------------

--- Saved as the top-left corner, so changing the layout or folding keeps that corner in place.
local function SavePosition(self)
	local left, top = self:GetLeft(), self:GetTop()
	if not left or not top then
		return
	end
	self:ClearAllPoints()
	self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	ns.db.bar.point = { "TOPLEFT", "BOTTOMLEFT", left, top }
end

local function RestorePosition(self)
	self:ClearAllPoints()
	local saved = ns.db.bar.point
	if type(saved) == "table" and saved[1] then
		self:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
	else
		self:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 220)
	end
end

local function StartMoving()
	if frame and not BarDB().locked then
		GameTooltip:Hide()
		frame:StartMoving()
	end
end

local function StopMoving()
	if frame then
		frame:StopMovingOrSizing()
		SavePosition(frame)
	end
end

-- Menu -------------------------------------------------------------------------------------------------

--- Layout choices for the current slot count, without duplicates: with 10 slots, "12 x 1" is "10 x 1".
local function AddLayoutMenu(root, bar)
	local submenu = root:CreateButton(L.BAR_MENU_LAYOUT)
	local seen = {}
	for _, columns in ipairs(Layout.COLUMNS) do
		local used, rows = Layout.Grid(bar.slots, columns)
		if not seen[used] then
			seen[used] = true
			submenu:CreateRadio(L.BAR_LAYOUT_N:format(used, rows), function()
				return Layout.Grid(bar.slots, bar.columns) == used
			end, function()
				bar.columns = columns
				EmoteBar:Refresh()
			end)
		end
	end
end

local function OpenMenu(owner)
	local bar = BarDB()
	GameTooltip:Hide()
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L.BAR_TITLE)
		AddLayoutMenu(root, bar)
		local slotMenu = root:CreateButton(L.BAR_MENU_SLOTS:format(bar.slots))
		for _, count in ipairs(Layout.SLOT_COUNTS) do
			slotMenu:CreateRadio(tostring(count), function()
				return bar.slots == count
			end, function()
				bar.slots = count
				EmoteBar:Refresh()
			end)
		end
		root:CreateCheckbox(L.BAR_MENU_LOCK, function()
			return bar.locked
		end, function()
			bar.locked = not bar.locked
			EmoteBar:Refresh()
		end)
		root:CreateButton(bar.folded and L.BAR_MENU_UNFOLD or L.BAR_MENU_FOLD, function()
			bar.folded = not bar.folded
			EmoteBar:Refresh()
		end)
		root:CreateDivider()
		root:CreateButton(L.BAR_MENU_OPEN_PANEL, function()
			ns.Panel:Open()
		end)
		root:CreateButton(L.BAR_MENU_HIDE, function()
			EmoteBar:SetEnabled(false)
			ns.Print(L.BAR_HIDDEN)
		end)
	end)
end

-- Slots ------------------------------------------------------------------------------------------------

local function AddColoredLine(text, color, wrap)
	local r, g, b = color:GetRGB()
	GameTooltip:AddLine(text, r, g, b, wrap)
end

local function IsDimmed(entry)
	if entry.kind == "custom" then
		return ns.Usage.IsHiddenEntry(ns.db, entry)
	end
	local restricted = ns.db.debug.restricted and ns.db.debug.restricted[entry.token]
	return restricted or ns.Usage.IsHiddenEntry(ns.db, entry)
end

local function ShowSlotTooltip(slot)
	GameTooltip:SetOwner(slot, "ANCHOR_TOP")
	local entry = slot.entry
	if not entry then
		GameTooltip_SetTitle(GameTooltip, L.BAR_FREE_SLOT)
		AddColoredLine(L.BAR_FREE_SLOT_TEXT, COLOR.muted, true)
		Theme.AddTooltipHint(GameTooltip, L.BAR_FREE_SLOT_CLICK)
	else
		GameTooltip_SetTitle(GameTooltip, entry.name)
		if entry.animated then
			AddColoredLine(L.FLAG_ANIMATED, COLOR.animated)
		end
		if entry.voice then
			AddColoredLine(L.FLAG_VOICE, COLOR.voice)
		end
		local keyText = ns.Bindings.GetFavoriteKeyText(slot.index)
		if keyText then
			AddColoredLine(L.TOOLTIP_SHORTCUT:format(keyText), COLOR.accent)
		end
		if entry.kind ~= "custom" and ns.db.debug.restricted and ns.db.debug.restricted[entry.token] then
			GameTooltip:AddLine(L.FLAG_RESTRICTED, 1, 0.3, 0.3, true)
		end
		if entry.kind ~= "custom" and ns.Usage.IsUnavailable(entry) then
			AddColoredLine(L.TOOLTIP_NOT_IN_FOREVER, COLOR.warning, true)
		end
		Theme.AddTooltipHint(GameTooltip, L.TOOLTIP_CLICK)
	end
	Theme.AddTooltipHint(GameTooltip, L.BAR_RIGHT_CLICK)
	GameTooltip:Show()
end

--- Colors of a slot for its state: pressed (mint), under the mouse (light glyph), dimmed or normal.
local function Paint(slot)
	local entry = slot.entry
	if not entry then
		Theme.SetColor(slot.Fill, COLOR.surface, 0)
		Theme.SetColor(slot.Border, COLOR.line, 1)
		Theme.SetColor(slot.Plus, COLOR.muted, slot.over and 1 or 0.6)
		return
	end
	Theme.SetColor(slot.Fill, COLOR.surface, 1)
	if slot.down then
		Theme.SetColor(slot.Border, COLOR.accent, 0.7)
		Theme.SetColor(slot.Glyph, COLOR.accent)
	elseif slot.over then
		Theme.SetColor(slot.Border, COLOR.muted, 0.6)
		Theme.SetColor(slot.Glyph, COLOR.text)
	else
		Theme.SetColor(slot.Border, COLOR.line, 1)
		Theme.SetColor(slot.Glyph, COLOR.muted, IsDimmed(entry) and 0.45 or 1)
	end
end

local function OnSlotClick(slot, mouseButton)
	if mouseButton == "RightButton" then
		OpenMenu(slot)
	elseif slot.entry then
		-- A click is a hardware event, so free-text custom emotes can be sent too.
		ns.Runner:Perform(slot.entry, { fromHardwareEvent = true })
	else
		ns.Panel:Open()
		ns.Panel:SelectTab("FAVORITES")
	end
end

local function OnSlotEnter(slot)
	slot.over = true
	Paint(slot)
	ShowSlotTooltip(slot)
end

local function OnSlotLeave(slot)
	slot.over = false
	slot.down = false
	Paint(slot)
	GameTooltip:Hide()
end

local function OnSlotMouseDown(slot, mouseButton)
	if mouseButton == "LeftButton" then
		slot.down = true
		Paint(slot)
	end
end

local function OnSlotMouseUp(slot)
	slot.down = false
	Paint(slot)
end

local function CreateSlot(parent, index)
	local slot = CreateFrame("Button", nil, parent)
	slot:SetSize(Layout.SLOT, Layout.SLOT)
	slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	slot.index = index

	slot.Fill = Theme.CreateRounded(slot, "BACKGROUND", 0, RADIUS, COLOR.surface)
	slot.Border = Theme.CreateRounded(slot, "BACKGROUND", 1, RADIUS, COLOR.line, 1, true)
	Theme.CreateRounded(slot, "HIGHLIGHT", 0, RADIUS, COLOR.text, 0.06)

	local glyph = Theme.CreateIcon(slot, "GlyphBubble", GLYPH_SIZE, COLOR.muted)
	glyph:SetPoint("CENTER")
	slot.Glyph = glyph
	local plus = Theme.CreateIcon(slot, "Plus", PLUS_SIZE, COLOR.muted)
	plus:SetPoint("CENTER")
	slot.Plus = plus

	-- Key of favorite shortcut N, only when one is bound and short enough to fit.
	local keycap = CreateFrame("Frame", nil, slot)
	keycap:SetHeight(KEYCAP_HEIGHT)
	keycap:SetPoint("TOPLEFT", 3, -3)
	Theme.CreateRounded(keycap, "ARTWORK", 0, 4, COLOR.ground)
	Theme.CreateRounded(keycap, "ARTWORK", 1, 4, COLOR.line, 1, true)
	local hotkey = Theme.CreateText(keycap, "mono", 9, COLOR.muted)
	hotkey:SetPoint("CENTER", 0, 0)
	keycap.Text = hotkey
	keycap:Hide()
	slot.Keycap = keycap

	local play = Theme.CreateIcon(slot, "Play", 9, COLOR.text, "OVERLAY")
	play:SetPoint("TOPRIGHT", -4, -4)
	play:Hide()
	slot.Play = play

	slot:SetScript("OnClick", OnSlotClick)
	slot:SetScript("OnEnter", OnSlotEnter)
	slot:SetScript("OnLeave", OnSlotLeave)
	slot:SetScript("OnMouseDown", OnSlotMouseDown)
	slot:SetScript("OnMouseUp", OnSlotMouseUp)
	return slot
end

local function SetKeycap(slot)
	local key = slot.entry and GetBindingKey("PANTOMIME_FAVORITE" .. slot.index)
	local text = key and Layout.ShortKey(key)
	if text then
		slot.Keycap.Text:SetText(text)
		slot.Keycap:SetWidth(math.max(KEYCAP_HEIGHT, slot.Keycap.Text:GetUnboundedStringWidth() + 6))
	end
	slot.Keycap:SetShown(text ~= nil)
end

local function InitSlot(slot, key)
	local entry = key and ns.Runner:Get(key)
	slot.entry = entry
	slot.Glyph:SetShown(entry ~= nil)
	slot.Plus:SetShown(entry == nil)
	if entry then
		slot.Glyph:SetTexture(Theme.TexturePath("Glyph" .. ns.Runner:IconFor(entry)))
	end
	slot.Play:SetShown(entry ~= nil and ns.Runner:IsPlaying(entry.key))
	SetKeycap(slot)
	Paint(slot)
end

-- Frame ------------------------------------------------------------------------------------------------

local function ShowTooltip(owner, hint)
	GameTooltip:SetOwner(owner, "ANCHOR_TOP")
	GameTooltip_SetTitle(GameTooltip, L.BAR_TITLE)
	if hint then
		Theme.AddTooltipHint(GameTooltip, hint)
	end
	if not BarDB().locked then
		Theme.AddTooltipHint(GameTooltip, L.FLOATING_BUTTON_DRAG)
	end
	Theme.AddTooltipHint(GameTooltip, L.BAR_RIGHT_CLICK)
	GameTooltip:Show()
end

local function HideTooltip()
	GameTooltip:Hide()
end

--- Plain button with the bar's drag and right-click menu; `onClick` runs on a left click, `hint` (optional)
--- is its tooltip line.
local function CreateControl(parent, onClick, hint)
	local control = CreateFrame("Button", nil, parent)
	control:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	control:RegisterForDrag("LeftButton")
	control:SetScript("OnClick", function(self, mouseButton)
		if mouseButton == "RightButton" then
			OpenMenu(self)
		elseif onClick then
			onClick()
		end
	end)
	control:SetScript("OnDragStart", StartMoving)
	control:SetScript("OnDragStop", StopMoving)
	control:SetScript("OnEnter", function(self)
		ShowTooltip(self, hint)
	end)
	control:SetScript("OnLeave", HideTooltip)
	return control
end

--- Two columns of three dots.
local function CreateGrip(f)
	local grip = CreateControl(f, nil, nil)
	grip:SetWidth(Layout.GRIP)
	for row = 0, 2 do
		for column = 0, 1 do
			local dot = Theme.CreateCircle(grip, DOT_SIZE, "ARTWORK", 0, COLOR.muted, 0.6)
			dot:ClearAllPoints()
			dot:SetPoint("CENTER", grip, "CENTER", (column - 0.5) * 6, (1 - row) * 6)
		end
	end
	return grip
end

local function Fold(folded)
	ns.db.bar.folded = folded
	EmoteBar:Refresh()
end

local function Create()
	local f = CreateFrame("Frame", nil, UIParent)
	f:SetFrameStrata("MEDIUM")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetDontSavePosition(true)
	Theme.CreateBox(f, RADIUS, COLOR.ground, COLOR.line, 0.88, 1)
	-- The empty part of the frame (a short last row, the padding) opens the menu too, so a locked bar can be
	-- unlocked from anywhere on it.
	f:EnableMouse(true)
	f:SetScript("OnMouseUp", function(self, mouseButton)
		if mouseButton == "RightButton" and self:IsMouseOver() then
			OpenMenu(self)
		end
	end)

	f.Grip = CreateGrip(f)

	local foldButton = CreateControl(f, function()
		Fold(true)
	end, L.BAR_FOLD_HINT)
	foldButton:SetWidth(Layout.FOLD)
	local chevron = Theme.CreateIcon(foldButton, "Chevron", 11, COLOR.muted)
	chevron:SetPoint("CENTER")
	chevron:SetRotation(-math.pi / 2)
	f.FoldButton = foldButton

	-- Folded: the whole frame becomes this tab (logo + upward chevron).
	local tab = CreateControl(f, function()
		Fold(false)
	end, L.BAR_UNFOLD_HINT)
	tab:SetAllPoints()
	local logo = Theme.CreateIcon(tab, "Logo", 16, COLOR.accent)
	logo:SetPoint("LEFT", 9, 0)
	local up = Theme.CreateIcon(tab, "Chevron", 10, COLOR.muted)
	up:SetPoint("LEFT", logo, "RIGHT", 3, 0)
	up:SetRotation(math.pi / 2)
	tab:Hide()
	f.Tab = tab

	f:SetScript("OnHide", HideTooltip)
	RestorePosition(f)
	return f
end

local function ShowFolded()
	for _, slot in ipairs(slots) do
		slot:Hide()
	end
	frame.Grip:Hide()
	frame.FoldButton:Hide()
	frame:SetSize(Layout.TAB_WIDTH, Layout.TAB_HEIGHT)
	frame.Tab:Show()
end

--- Lays the bar out again from the favorites and PantomimeDB.bar (cheap: at most 12 slots).
function EmoteBar:Refresh()
	if not frame or not frame:IsShown() then
		return
	end
	local bar = BarDB()
	if bar.folded then
		ShowFolded()
		return
	end
	frame.Tab:Hide()
	local favorites = ns.db.favorites
	local count = Layout.VisibleCount(#favorites, bar.slots, bar.locked)
	local width, height, columns = Layout.Measure(count, bar.columns, bar.locked)
	frame:SetSize(width, height)

	local inner = height - 2 * Layout.PAD
	local gridLeft = Layout.PAD
	frame.Grip:SetShown(not bar.locked)
	frame.FoldButton:SetShown(not bar.locked)
	if not bar.locked then
		frame.Grip:SetHeight(inner)
		frame.Grip:ClearAllPoints()
		frame.Grip:SetPoint("TOPLEFT", Layout.PAD, -Layout.PAD)
		frame.FoldButton:SetHeight(inner)
		frame.FoldButton:ClearAllPoints()
		frame.FoldButton:SetPoint("TOPRIGHT", -Layout.PAD, -Layout.PAD)
		gridLeft = gridLeft + Layout.GRIP + Layout.GAP
	end

	for index = 1, count do
		local slot = slots[index]
		if not slot then
			slot = CreateSlot(frame, index)
			slots[index] = slot
		end
		local x, y = Layout.SlotOffset(index, columns)
		slot:ClearAllPoints()
		slot:SetPoint("TOPLEFT", gridLeft + x, y - Layout.PAD)
		InitSlot(slot, favorites[index])
		slot:Show()
	end
	for index = count + 1, #slots do
		slots[index].entry = nil
		slots[index]:Hide()
	end
end

--- Shows or hides the bar according to the setting (creating it the first time it is needed).
function EmoteBar:Update()
	local enabled = ns.db.settings.emoteBar
	if enabled and not frame then
		frame = Create()
	end
	if frame then
		frame:SetShown(enabled)
		self:Refresh()
	end
	ns.Panel:UpdateBarButton()
end

function EmoteBar:IsEnabled()
	return ns.db.settings.emoteBar == true
end

function EmoteBar:SetEnabled(enabled)
	ns.db.settings.emoteBar = enabled
	if enabled then
		ns.db.bar.folded = false
	end
	self:Update()
end

--- /panto bar, the key binding and the minimap button menu.
function EmoteBar:Toggle()
	self:SetEnabled(not self:IsEnabled())
	ns.Print(self:IsEnabled() and L.BAR_SHOWN or L.BAR_HIDDEN)
end

--- Puts the bar back in its default place (used by "reset all data").
function EmoteBar:ResetPosition()
	if frame then
		RestorePosition(frame)
	end
end

local function RefreshBar()
	EmoteBar:Refresh()
end

-- Favorites the bar has seen, so it can tell an added favorite from a reorder or a removal.
local knownFavoriteCount

--- New favorites go to the end of the list: when one lands past the last slot, the bar takes the next slot
--- count that fits it (at most 12, then a chat line says only the first 12 show). It never shrinks by itself.
local function OnFavoritesChanged()
	local count = #ns.db.favorites
	local added = knownFavoriteCount ~= nil and count > knownFavoriteCount
	knownFavoriteCount = count
	if added and EmoteBar:IsEnabled() then
		local bar = BarDB()
		local slotCount, overflow = Layout.GrowSlots(count, bar.slots)
		bar.slots = slotCount
		if overflow then
			ns.Print(L.BAR_FULL:format(slotCount))
		end
	end
	EmoteBar:Refresh()
end

--- Imports and deleted custom emotes change the favorites too: only take the new count, never grow.
local function OnCustomChanged()
	knownFavoriteCount = #ns.db.favorites
	EmoteBar:Refresh()
end

ns.Events:On("PANTOMIME_READY", function()
	knownFavoriteCount = #ns.db.favorites
	EmoteBar:Update()
end)
ns.Events:On("PANTOMIME_FAVORITES_CHANGED", OnFavoritesChanged)
ns.Events:On("PANTOMIME_CUSTOM_CHANGED", OnCustomChanged)
ns.Events:On("PANTOMIME_RESTRICTED_CHANGED", RefreshBar)
ns.Events:On("PANTOMIME_SEQUENCE_CHANGED", RefreshBar)
ns.Events:On("UPDATE_BINDINGS", RefreshBar)
