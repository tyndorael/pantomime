-- Wheel editor: a drawer docked beside the panel to fill the four wheels without hunting through menus.
-- Pick a wheel and a slot, then click emotes in the panel list: each one lands in the selected slot and the
-- selection moves to the next empty slot. Shift-click in the list still performs. Built on first open.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local WheelEditor = {}
ns.WheelEditor = WheelEditor

local WIDTH, HEIGHT = 300, 560
local GAP = 8 -- between the panel and the drawer
local PAD = 14
local PREVIEW_SIZE = 260
local RADIUS = 98
local SLOT_SIZE = 46
local CENTER_SIZE = 92

local frame
local state = {
	index = 1, -- wheel being edited
	slot = 1, -- slot that receives the next emote
}

local function GetWheel(create)
	return ns.Wheels.Get(ns.db, state.index, create)
end

local function GetSize()
	local wheel = GetWheel()
	return wheel and wheel.size or ns.Wheels.DEFAULT_SIZE
end

local function EntryFor(token)
	return token and ns.catalog and ns.catalog.byToken[token]
end

-- Painting ----------------------------------------------------------------------------------------------

local function PaintSlot(button, token, selected)
	local entry = EntryFor(token)
	if selected then
		Theme.SetColor(button.Fill, COLOR.accent, entry and 1 or 0.18)
		Theme.SetColor(button.Border, COLOR.accent)
		Theme.SetTextColor(button.Label, entry and COLOR.ground or COLOR.accent)
	elseif entry then
		Theme.SetColor(button.Fill, COLOR.surface)
		Theme.SetColor(button.Border, COLOR.line)
		Theme.SetTextColor(button.Label, COLOR.text)
	else
		Theme.SetColor(button.Fill, COLOR.ground, 0.5)
		Theme.SetColor(button.Border, COLOR.line, 0.7)
		Theme.SetTextColor(button.Label, COLOR.muted)
	end
	-- Empty slots show their number so "slot 3" in the help and tooltips can be found.
	button.Label:SetText(entry and entry.name or button.slotIndex)
end

local function Refresh()
	if not frame or not ns.db then
		return
	end
	local wheel = GetWheel()
	local size = GetSize()
	local slots = wheel and wheel.slots or {}
	state.slot = math.min(state.slot, size)

	frame.WheelTabs:SetSelected(state.index)
	for sizeIndex, value in ipairs(ns.Wheels.SIZES) do
		if value == size then
			frame.SizeTabs:SetSelected(sizeIndex)
		end
	end

	local keyText = ns.Bindings.GetWheelKeyText(state.index)
	frame.KeyText:SetText(keyText and L.WHEEL_EDITOR_KEY:format(keyText) or L.WHEEL_EDITOR_NO_KEY)

	for index = 1, ns.Wheels.MAX_SIZE do
		local button = frame.slots[index]
		if index <= size then
			local angle = math.rad(ns.Wheels.SlotAngle(index, size))
			button:ClearAllPoints()
			button:SetPoint("CENTER", frame.Preview, "CENTER", math.cos(angle) * RADIUS, math.sin(angle) * RADIUS)
			PaintSlot(button, slots[index], index == state.slot)
			button:Show()
		else
			button:Hide()
		end
	end

	local selected = EntryFor(slots[state.slot])
	frame.CenterSlot:SetText(L.WHEEL_EDITOR_SLOT_N:format(state.slot))
	frame.CenterName:SetText(selected and selected.name or L.WHEEL_EDITOR_EMPTY_SLOT)
	Theme.SetTextColor(frame.CenterName, selected and COLOR.accent or COLOR.muted)
end

-- Slot buttons ------------------------------------------------------------------------------------------

local function OnSlotClick(button, mouseButton)
	if mouseButton == "RightButton" then
		local wheel = GetWheel()
		if wheel then
			ns.Wheels.ClearSlot(wheel, button.slotIndex)
		end
	end
	state.slot = button.slotIndex
	Refresh()
end

local function OnSlotEnter(button)
	local wheel = GetWheel()
	local entry = EntryFor(wheel and wheel.slots[button.slotIndex])
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip_SetTitle(GameTooltip, entry and entry.name or L.WHEEL_EDITOR_EMPTY_SLOT)
	GameTooltip_AddInstructionLine(GameTooltip, L.WHEEL_EDITOR_SLOT_CLICK)
	if entry then
		GameTooltip_AddInstructionLine(GameTooltip, L.WHEEL_EDITOR_SLOT_RIGHT_CLICK)
	end
	GameTooltip:Show()
end

local function OnSlotLeave()
	GameTooltip:Hide()
end

local function CreateSlot(parent, index)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(SLOT_SIZE, SLOT_SIZE)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button.slotIndex = index
	button.Fill = Theme.CreateRounded(button, "BACKGROUND", 0, 8, COLOR.surface)
	button.Border = Theme.CreateRounded(button, "BACKGROUND", 1, 8, COLOR.line, 1, true)
	local highlight = button:CreateTexture(nil, "HIGHLIGHT")
	Theme.SetRounded(highlight, 8)
	Theme.SetColor(highlight, COLOR.text, 0.08)
	highlight:SetAllPoints()
	local label = Theme.CreateText(button, "bold", 10)
	label:SetPoint("LEFT", 3, 0)
	label:SetPoint("RIGHT", -3, 0)
	label:SetJustifyH("CENTER")
	label:SetWordWrap(false)
	button.Label = label
	button:SetScript("OnClick", OnSlotClick)
	button:SetScript("OnEnter", OnSlotEnter)
	button:SetScript("OnLeave", OnSlotLeave)
	return button
end

-- Frame -------------------------------------------------------------------------------------------------

local function CreateHeader(f)
	local title = Theme.CreateText(f, "display", 16)
	title:SetPoint("TOPLEFT", PAD, -18)
	title:SetText(L.WHEEL_EDITOR_TITLE)

	local close = Theme.CreateIconButton(f, "Close", 26, 14)
	close:SetPoint("TOPRIGHT", -12, -12)
	close:SetScript("OnClick", function()
		WheelEditor:Close()
	end)

	local divider = f:CreateTexture(nil, "ARTWORK")
	divider:SetHeight(1)
	divider:SetPoint("TOPLEFT", 1, -50)
	divider:SetPoint("TOPRIGHT", -1, -50)
	divider:SetColorTexture(COLOR.line:GetRGBA())
end

local function CreateWheelTabs(f)
	local labels = {}
	for index = 1, ns.Wheels.COUNT do
		labels[index] = tostring(index)
	end
	local tabs = Theme.CreateSegmented(f, labels, function(index)
		state.index = index
		state.slot = 1
		Refresh()
	end)
	tabs:SetPoint("TOPLEFT", PAD, -62)
	tabs:SetPoint("TOPRIGHT", -PAD, -62)
	f.WheelTabs = tabs

	local keyText = Theme.CreateText(f, "body", 11, COLOR.muted)
	keyText:SetPoint("TOP", tabs, "BOTTOM", 0, -8)
	f.KeyText = keyText
end

local function CreatePreview(f)
	local preview = CreateFrame("Frame", nil, f)
	preview:SetSize(PREVIEW_SIZE, PREVIEW_SIZE)
	preview:SetPoint("TOP", 0, -118)
	Theme.CreateCircle(preview, PREVIEW_SIZE - 4, "BACKGROUND", -8, COLOR.ground, 0.6)
	Theme.CreateCircle(preview, CENTER_SIZE + 2, "BORDER", 0, COLOR.line)
	Theme.CreateCircle(preview, CENTER_SIZE, "BORDER", 1, COLOR.ground)
	f.Preview = preview

	local slotText = Theme.CreateText(preview, "mono", 10, COLOR.muted)
	slotText:SetPoint("CENTER", 0, 12)
	f.CenterSlot = slotText

	local name = Theme.CreateText(preview, "display", 14, COLOR.accent)
	name:SetPoint("CENTER", 0, -6)
	name:SetWidth(CENTER_SIZE - 10)
	name:SetWordWrap(false)
	f.CenterName = name

	f.slots = {}
	for index = 1, ns.Wheels.MAX_SIZE do
		f.slots[index] = CreateSlot(preview, index)
	end
end

local function CreateControls(f)
	local sizeLabel = Theme.CreateText(f, "body", 12, COLOR.muted)
	sizeLabel:SetPoint("TOPLEFT", PAD, -400)
	sizeLabel:SetText(L.WHEEL_EDITOR_SLOTS)

	local labels = {}
	for index, size in ipairs(ns.Wheels.SIZES) do
		labels[index] = tostring(size)
	end
	local sizeTabs = Theme.CreateSegmented(f, labels, function(index)
		ns.Wheels.SetSize(GetWheel(true), ns.Wheels.SIZES[index])
		Refresh()
	end)
	sizeTabs:SetPoint("TOPLEFT", PAD + 56, -392)
	sizeTabs:SetPoint("TOPRIGHT", -PAD, -392)
	f.SizeTabs = sizeTabs

	local try = Theme.CreateButton(f, L.WHEEL_EDITOR_TRY, true)
	try:SetPoint("TOPLEFT", PAD, -436)
	try:SetPoint("TOPRIGHT", f, "TOP", -4, -436)
	try:SetScript("OnClick", function()
		ns.Wheel:Open(state.index, "click")
	end)

	local empty = Theme.CreateButton(f, L.WHEEL_EDITOR_EMPTY, false)
	empty:SetPoint("TOPLEFT", f, "TOP", 4, -436)
	empty:SetPoint("TOPRIGHT", -PAD, -436)
	empty:SetScript("OnClick", function()
		local wheel = GetWheel()
		if wheel then
			ns.Wheels.Clear(wheel)
			state.slot = 1
			Refresh()
		end
	end)

	local help = Theme.CreateText(f, "body", 11, COLOR.muted)
	help:SetPoint("TOPLEFT", PAD, -482)
	help:SetPoint("TOPRIGHT", -PAD, -482)
	help:SetJustifyH("LEFT")
	help:SetSpacing(3)
	help:SetText(L.WHEEL_EDITOR_HELP)
end

--- Docks to the panel's right side, or to its left when the right side would run off the screen.
local function Dock()
	local panel = frame:GetParent()
	frame:ClearAllPoints()
	local panelRight = (panel:GetRight() or 0) * panel:GetEffectiveScale()
	local needed = (WIDTH + GAP) * frame:GetEffectiveScale()
	local screenRight = UIParent:GetRight() * UIParent:GetEffectiveScale()
	if panelRight + needed <= screenRight then
		frame:SetPoint("TOPLEFT", panel, "TOPRIGHT", GAP, 0)
	else
		frame:SetPoint("TOPRIGHT", panel, "TOPLEFT", -GAP, 0)
	end
end

local function Create()
	local panel = ns.Panel:GetFrame()
	local f = CreateFrame("Frame", nil, panel)
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	f:EnableMouse(true)
	Theme.CreateShadow(f)
	Theme.CreateBox(f, 16, COLOR.surface, COLOR.line)

	CreateHeader(f)
	CreateWheelTabs(f)
	CreatePreview(f)
	CreateControls(f)

	f:SetScript("OnShow", function()
		Dock()
		Refresh()
		ns.Panel:UpdateWheelsButton()
	end)
	f:SetScript("OnHide", function()
		ns.Panel:UpdateWheelsButton()
	end)
	return f
end

-- Public API -------------------------------------------------------------------------------------------

function WheelEditor:IsShown()
	return frame ~= nil and frame:IsShown()
end

--- Opens the editor (and the panel it docks to), optionally on wheel `index`.
function WheelEditor:Open(index)
	if not ns.db then
		return
	end
	if index then
		state.index = index
		state.slot = 1
	end
	if not ns.Panel:IsShown() then
		ns.Panel:Open()
	end
	frame = frame or Create()
	frame:Show()
	Refresh()
end

function WheelEditor:Close()
	if frame then
		frame:Hide()
	end
end

function WheelEditor:Toggle()
	if self:IsShown() then
		self:Close()
	else
		self:Open()
	end
end

--- Wheel and slot the next assigned emote goes to.
function WheelEditor:GetTarget()
	return state.index, state.slot
end

--- Puts `entry` in the selected slot and moves the selection to the next empty slot.
function WheelEditor:Assign(entry)
	local wheel = GetWheel(true)
	ns.Wheels.SetSlot(wheel, state.slot, entry.token)
	state.slot = ns.Wheels.NextEmptySlot(wheel, state.slot) or (state.slot % wheel.size + 1)
	Refresh()
	-- The row tooltip names the target slot, which just moved: redraw it for the row under the mouse.
	local owner = GameTooltip:IsShown() and GameTooltip:GetOwner()
	if owner and owner.data then
		ns.EmoteButton.ShowTooltip(owner)
	end
end

ns.Events:On("PANTOMIME_READY", Refresh)
