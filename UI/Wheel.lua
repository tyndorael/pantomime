-- Radial emote wheel, drawn with masked textures (no libraries).
-- Hold mode: holding the binding shows the wheel at the cursor; aim at a slot and release to perform.
-- Click mode ("click to confirm" setting, /panto wheel, chat button): left-click performs, right-click/ESC cancel.
-- The frame is not secure, so it can show in combat. OnUpdate runs only while the wheel is shown.
local _, ns = ...
local L = ns.L

local Wheel = {}
ns.Wheel = Wheel

local FRAME_NAME = "PantomimeWheelFrame"
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask" -- used the same way by Blizzard's UI
local RADIUS = 122
local SLOT_SIZE = 68
local CENTER_SIZE = 112
local DEADZONE = 42
local FRAME_SIZE = (RADIUS + SLOT_SIZE / 2) * 2 + 12

local COLORS = {
	ring = { 0.45, 0.38, 0.22, 0.9 },
	ringHighlight = { 1, 0.82, 0, 1 },
	fill = { 0, 0, 0, 0.78 },
	fillHighlight = { 0.22, 0.17, 0.02, 0.92 },
	fillEmpty = { 0, 0, 0, 0.35 },
	backdrop = { 0, 0, 0, 0.3 },
	center = { 0.04, 0.04, 0.04, 0.9 },
}

local frame
local state = {
	index = nil, -- wheel number being shown
	mode = nil, -- "hold" or "click"
	size = ns.Wheels.DEFAULT_SIZE,
	highlighted = nil, -- slot under the cursor
}

local function SetColor(texture, color)
	texture:SetColorTexture(color[1], color[2], color[3], color[4])
end

local function CreateCircle(parent, size, layer, subLevel, color)
	local texture = parent:CreateTexture(nil, layer, nil, subLevel)
	texture:SetSize(size, size)
	texture:SetPoint("CENTER")
	SetColor(texture, color)
	local mask = parent:CreateMaskTexture()
	mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	mask:SetAllPoints(texture)
	texture:AddMaskTexture(mask)
	return texture
end

local function CreateSlot(parent)
	local slot = CreateFrame("Frame", nil, parent)
	slot:SetSize(SLOT_SIZE, SLOT_SIZE)
	slot.Ring = CreateCircle(slot, SLOT_SIZE, "BACKGROUND", 0, COLORS.ring)
	slot.Fill = CreateCircle(slot, SLOT_SIZE - 6, "BACKGROUND", 1, COLORS.fill)
	local label = slot:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	label:SetPoint("CENTER")
	label:SetWidth(SLOT_SIZE - 10)
	label:SetJustifyH("CENTER")
	slot.Label = label
	return slot
end

local function UpdateHighlight()
	for index = 1, state.size do
		local slot = frame.slots[index]
		local isHighlighted = index == state.highlighted
		SetColor(slot.Ring, isHighlighted and COLORS.ringHighlight or COLORS.ring)
		if slot.token then
			SetColor(slot.Fill, isHighlighted and COLORS.fillHighlight or COLORS.fill)
		else
			SetColor(slot.Fill, COLORS.fillEmpty)
		end
	end
	local slot = state.highlighted and frame.slots[state.highlighted]
	frame.EmoteName:SetText(slot and slot.entry and slot.entry.name or "")
end

local function UpdateTarget()
	if UnitExists("target") then
		frame.Target:SetFontObject("GameFontHighlightSmall")
		frame.Target:SetText(UnitName("target"))
	else
		frame.Target:SetFontObject("GameFontDisableSmall")
		frame.Target:SetText(L.NO_TARGET)
	end
end

--- Places `size` slots around the center and fills their labels from the wheel data.
local function Layout(wheelData)
	local slots = wheelData and wheelData.slots or {}
	local filled = 0
	for index = 1, ns.Wheels.MAX_SIZE do
		local slot = frame.slots[index]
		if index <= state.size then
			if not slot then
				slot = CreateSlot(frame)
				frame.slots[index] = slot
			end
			local angle = math.rad(ns.Wheels.SlotAngle(index, state.size))
			slot:ClearAllPoints()
			slot:SetPoint("CENTER", frame, "CENTER", math.cos(angle) * RADIUS, math.sin(angle) * RADIUS)

			local token = slots[index]
			local entry = token and ns.catalog and ns.catalog.byToken[token]
			slot.token = entry and token or nil
			slot.entry = entry
			slot.Label:SetFontObject(entry and "GameFontHighlightSmall" or "GameFontDisableSmall")
			slot.Label:SetText(entry and entry.name or "")
			if entry then
				filled = filled + 1
			end
			slot:Show()
		elseif slot then
			slot:Hide()
		end
	end
	return filled
end

local function OnUpdate(self)
	local centerX, centerY = self:GetCenter()
	if not centerX then
		return
	end
	local cursorX, cursorY = GetCursorPosition()
	local scale = self:GetEffectiveScale()
	local slot = ns.Wheels.SlotAt(cursorX / scale - centerX, cursorY / scale - centerY, state.size, DEADZONE)
	if slot ~= state.highlighted then
		state.highlighted = slot
		UpdateHighlight()
	end
end

local function OnHide(self)
	self:SetScript("OnUpdate", nil)
	state.index = nil
	state.mode = nil
	state.highlighted = nil
end

local function OnMouseUp(_, mouseButton)
	if state.mode ~= "click" then
		return
	end
	if mouseButton == "RightButton" then
		Wheel:Close()
	else
		Wheel:PerformHighlighted()
	end
end

local function Create()
	local f = CreateFrame("Frame", FRAME_NAME, UIParent)
	f:Hide()
	f:SetSize(FRAME_SIZE, FRAME_SIZE)
	f:SetFrameStrata("DIALOG")
	f:SetClampedToScreen(true)

	f.Backdrop = CreateCircle(f, FRAME_SIZE - 8, "BACKGROUND", -8, COLORS.backdrop)
	f.Center = CreateCircle(f, CENTER_SIZE, "BORDER", 0, COLORS.center)

	local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	title:SetPoint("CENTER", 0, 32)
	f.Title = title

	local emoteName = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	emoteName:SetPoint("CENTER", 0, 6)
	emoteName:SetWidth(CENTER_SIZE - 12)
	emoteName:SetWordWrap(false)
	f.EmoteName = emoteName

	local target = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	target:SetPoint("CENTER", 0, -24)
	target:SetWidth(CENTER_SIZE - 16)
	target:SetWordWrap(false)
	f.Target = target

	local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	hint:SetPoint("TOP", f, "BOTTOM", 0, 4)
	hint:SetWidth(FRAME_SIZE)
	f.Hint = hint

	f.slots = {}
	f:SetScript("OnHide", OnHide)
	f:SetScript("OnMouseUp", OnMouseUp)

	-- ESC closes the wheel in either mode.
	tinsert(UISpecialFrames, FRAME_NAME)
	return f
end

local function MoveToCursor()
	local x, y = GetCursorPosition()
	local scale = frame:GetEffectiveScale()
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

function Wheel:IsOpen(index)
	return frame ~= nil and frame:IsShown() and (index == nil or state.index == index)
end

--- Shows wheel `index` centered on the cursor. mode: "hold" (release performs) or "click".
function Wheel:Open(index, mode)
	if not ns.db or not ns.catalog then
		return
	end
	frame = frame or Create()
	local wheelData = ns.Wheels.Get(ns.db, index)
	state.index = index
	state.mode = mode
	state.size = wheelData and wheelData.size or ns.Wheels.DEFAULT_SIZE
	state.highlighted = nil

	local filled = Layout(wheelData)
	frame.Title:SetText(L.WHEEL_TITLE:format(index))
	if filled == 0 then
		frame.Hint:SetText(L.WHEEL_EMPTY)
	else
		frame.Hint:SetText(mode == "click" and L.WHEEL_HINT_CLICK or L.WHEEL_HINT_HOLD)
	end
	UpdateTarget()
	-- In hold mode the mouse stays free for the world; in click mode the wheel takes the clicks.
	frame:EnableMouse(mode == "click")
	MoveToCursor()
	frame:Show()
	UpdateHighlight()
	frame:SetScript("OnUpdate", OnUpdate)
end

function Wheel:Close()
	if frame then
		frame:Hide()
	end
end

--- Performs the highlighted slot (if any) and closes. Called from a key release or a click.
function Wheel:PerformHighlighted()
	local slot = state.highlighted and frame.slots[state.highlighted]
	local entry = slot and slot.entry
	self:Close()
	if entry then
		ns.Performer:EmoteWithFeedback(entry, { fromHardwareEvent = true })
	end
end

function Wheel:OnKeyDown(index)
	if ns.db.settings.wheelClickToConfirm then
		if self:IsOpen(index) then
			self:Close()
		else
			self:Open(index, "click")
		end
		return
	end
	if self:IsOpen(index) and state.mode == "hold" then
		return -- key repeat while held
	end
	self:Open(index, "hold")
end

function Wheel:OnKeyUp(index)
	if self:IsOpen(index) and state.mode == "hold" then
		self:PerformHighlighted()
	end
end

ns.Events:On("PLAYER_TARGET_CHANGED", function()
	if Wheel:IsOpen() then
		UpdateTarget()
	end
end)
