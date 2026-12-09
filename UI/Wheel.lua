-- Radial emote wheel, drawn with the theme textures (no libraries).
-- Hold mode: holding the binding shows the wheel at the cursor; aim at a slot and release to perform.
-- Click mode ("click to confirm" setting, /panto wheel, chat button): left-click performs, right-click/ESC cancel.
-- The frame is not secure, so it can show in combat. OnUpdate runs only while the wheel is shown.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local Wheel = {}
ns.Wheel = Wheel

local FRAME_NAME = "PantomimeWheelFrame"
local RADIUS = 122
local SLOT_SIZE = 68
local CENTER_SIZE = 112
local DEADZONE = 42
local FRAME_SIZE = (RADIUS + SLOT_SIZE / 2) * 2 + 12

local SLOT_RADIUS = 16 -- rounded square corners

local frame
local state = {
	index = nil, -- wheel number being shown
	mode = nil, -- "hold" or "click"
	size = ns.Wheels.DEFAULT_SIZE,
	highlighted = nil, -- slot under the cursor
	aim = nil, -- player under the mouse when the key opened the wheel (Runner:MouseoverPlayer), else nil
}

local function CreateSlot(parent)
	local slot = CreateFrame("Frame", nil, parent)
	slot:SetSize(SLOT_SIZE, SLOT_SIZE)
	slot.Fill = Theme.CreateRounded(slot, "BACKGROUND", 0, SLOT_RADIUS, COLOR.surface)
	slot.Border = Theme.CreateRounded(slot, "BACKGROUND", 1, SLOT_RADIUS, COLOR.line, 1, true)
	-- Glyph above the name; the name may wrap to a second line below it.
	local glyph = Theme.CreateIcon(slot, "GlyphBubble", 18, COLOR.muted)
	glyph:SetPoint("CENTER", 0, 12)
	glyph:Hide()
	slot.Glyph = glyph
	local label = Theme.CreateText(slot, "bold", 12)
	label:SetPoint("TOP", glyph, "BOTTOM", 0, -3)
	label:SetWidth(SLOT_SIZE - 10)
	label:SetJustifyH("CENTER")
	slot.Label = label
	return slot
end

--- Highlighted slot: solid mint with dark text. Filled: slate. Empty: faint outline only.
local function PaintSlot(slot, isHighlighted)
	if slot.key and isHighlighted then
		Theme.SetColor(slot.Fill, COLOR.accent)
		Theme.SetColor(slot.Border, COLOR.accent)
		Theme.SetTextColor(slot.Label, COLOR.ground)
		Theme.SetColor(slot.Glyph, COLOR.ground)
	elseif slot.key then
		Theme.SetColor(slot.Fill, COLOR.surface, 0.95)
		Theme.SetColor(slot.Border, COLOR.line)
		Theme.SetTextColor(slot.Label, COLOR.text)
		Theme.SetColor(slot.Glyph, COLOR.muted)
	else
		Theme.SetColor(slot.Fill, COLOR.ground, 0.35)
		Theme.SetColor(slot.Border, isHighlighted and COLOR.muted or COLOR.line, 0.6)
		Theme.SetTextColor(slot.Label, COLOR.muted)
	end
end

local function UpdateHighlight()
	for index = 1, state.size do
		PaintSlot(frame.slots[index], index == state.highlighted)
	end
	local slot = state.highlighted and frame.slots[state.highlighted]
	frame.EmoteName:SetText(slot and slot.entry and slot.entry.name or "")
end

--- Center line: who gets the emote. The aimed player (mint) wins over the current target.
local function UpdateTarget()
	if state.aim then
		Theme.SetTextColor(frame.Target, COLOR.accent)
		frame.Target:SetText(state.aim.name)
	elseif UnitExists("target") then
		Theme.SetTextColor(frame.Target, COLOR.text)
		frame.Target:SetText(UnitName("target"))
	else
		Theme.SetTextColor(frame.Target, COLOR.muted)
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

			local key = slots[index]
			local entry = key and ns.Runner:Get(key)
			slot.key = entry and key or nil
			slot.entry = entry
			slot.Label:SetText(entry and entry.name or "")
			if entry then
				slot.Glyph:SetTexture(Theme.TexturePath("Glyph" .. ns.Runner:IconFor(entry)))
			end
			slot.Glyph:SetShown(entry ~= nil)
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

	-- Translucent backdrop disc; the opaque center gets a 1 px ring (a line-colored disc 2 px wider).
	Theme.CreateCircle(f, FRAME_SIZE - 8, "BACKGROUND", -8, COLOR.surface, 0.72)
	Theme.CreateCircle(f, CENTER_SIZE + 2, "BORDER", 0, COLOR.line)
	Theme.CreateCircle(f, CENTER_SIZE, "BORDER", 1, COLOR.ground)

	local title = Theme.CreateText(f, "mono", 10, COLOR.muted)
	title:SetPoint("CENTER", 0, 30)
	f.Title = title

	local emoteName = Theme.CreateText(f, "display", 18, COLOR.accent)
	emoteName:SetPoint("CENTER", 0, 6)
	emoteName:SetWidth(CENTER_SIZE - 12)
	emoteName:SetWordWrap(false)
	f.EmoteName = emoteName

	local target = Theme.CreateText(f, "body", 11, COLOR.muted)
	target:SetPoint("CENTER", 0, -22)
	target:SetWidth(CENTER_SIZE - 16)
	target:SetWordWrap(false)
	f.Target = target

	local hint = Theme.CreateText(f, "body", 12, COLOR.text)
	hint:SetShadowOffset(1, -1)
	hint:SetShadowColor(0, 0, 0, 1)
	hint:SetPoint("TOP", f, "BOTTOM", 0, 2)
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

-- Opened from a menu, the panel or a slash command the cursor sits on that UI, often at a screen edge:
-- show the wheel in the middle of the screen instead.
local function MoveToScreenCenter()
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
end

function Wheel:IsOpen(index)
	return frame ~= nil and frame:IsShown() and (index == nil or state.index == index)
end

--- Shows wheel `index`. mode: "hold" (release performs) or "click".
-- atCursor: centered on the cursor (key bindings); otherwise centered on the screen.
function Wheel:Open(index, mode, atCursor)
	if not ns.db or not ns.catalog then
		return
	end
	frame = frame or Create()
	local wheelData = ns.Wheels.Get(ns.db, index)
	state.index = index
	state.mode = mode
	state.size = wheelData and wheelData.size or ns.Wheels.DEFAULT_SIZE
	state.highlighted = nil
	-- Read before the wheel shows: aiming at a slot moves the mouse off that player.
	state.aim = atCursor and ns.Runner:MouseoverPlayer() or nil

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
	if atCursor then
		MoveToCursor()
	else
		MoveToScreenCenter()
	end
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
	local aim = state.aim
	self:Close()
	if entry then
		ns.Runner:Perform(entry, { fromHardwareEvent = true, aim = aim })
	end
end

function Wheel:OnKeyDown(index)
	if ns.db.settings.wheelClickToConfirm then
		if self:IsOpen(index) then
			self:Close()
		else
			self:Open(index, "click", true)
		end
		return
	end
	if self:IsOpen(index) and state.mode == "hold" then
		return -- key repeat while held
	end
	self:Open(index, "hold", true)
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
