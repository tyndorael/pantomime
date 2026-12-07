-- Optional round button that floats anywhere on screen (off by default; Options or /panto button).
-- Left-click: panel. Right-click: wheels menu. Drag to move; the position is saved in PantomimeDB.
local _, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR

local FloatingButton = {}
ns.FloatingButton = FloatingButton

local BUTTON_SIZE = 36
local ICON_SIZE = 22

local button

local function SavePosition(self)
	local point, _, relativePoint, x, y = self:GetPoint(1)
	if point then
		ns.db.floating.point = { point, relativePoint, x, y }
	end
end

local function RestorePosition(self)
	self:ClearAllPoints()
	local saved = ns.db.floating.point
	if saved then
		self:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
	else
		self:SetPoint("CENTER", UIParent, "CENTER", 0, -200)
	end
end

local function OpenMenu(owner)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L.ADDON_TITLE)
		for index = 1, ns.Wheels.COUNT do
			root:CreateButton(L.MENU_OPEN_WHEEL:format(index), function()
				ns.Wheel:Open(index, "click")
			end)
		end
		root:CreateButton(L.MENU_EDIT_WHEELS, function()
			ns.WheelEditor:Open()
		end)
		root:CreateDivider()
		root:CreateButton(L.MENU_HIDE_FLOATING_BUTTON, function()
			ns.db.settings.floatingButton = false
			FloatingButton:Update()
			ns.Print(L.FLOATING_BUTTON_HIDDEN)
		end)
	end)
end

local function OnClick(self, mouseButton)
	if mouseButton == "RightButton" then
		OpenMenu(self)
	else
		ns.Panel:Toggle()
	end
end

local function OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip_SetTitle(GameTooltip, L.ADDON_TITLE)
	GameTooltip_AddInstructionLine(GameTooltip, L.CHAT_BUTTON_LEFT)
	GameTooltip_AddInstructionLine(GameTooltip, L.CHAT_BUTTON_RIGHT)
	GameTooltip_AddInstructionLine(GameTooltip, L.FLOATING_BUTTON_DRAG)
	GameTooltip:Show()
end

local function Create()
	local b = CreateFrame("Button", nil, UIParent)
	b:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	b:SetFrameStrata("MEDIUM")
	b:SetClampedToScreen(true)
	b:SetMovable(true)
	b:SetDontSavePosition(true)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")

	Theme.CreateCircle(b, BUTTON_SIZE, "BACKGROUND", 0, COLOR.accent)
	Theme.CreateCircle(b, BUTTON_SIZE - 4, "BACKGROUND", 1, COLOR.surface)
	local highlight = Theme.CreateCircle(b, BUTTON_SIZE - 4, "HIGHLIGHT", 0, COLOR.accent, 0.15)
	highlight:SetBlendMode("ADD")
	local icon = Theme.CreateIcon(b, "Logo", ICON_SIZE, COLOR.accent)
	icon:SetPoint("CENTER")

	b:SetScript("OnClick", OnClick)
	b:SetScript("OnEnter", OnEnter)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	b:SetScript("OnDragStart", function(self)
		GameTooltip:Hide()
		self:StartMoving()
	end)
	b:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SavePosition(self)
	end)
	RestorePosition(b)
	return b
end

--- Shows or hides the button according to the setting (creating it the first time it is needed).
function FloatingButton:Update()
	local enabled = ns.db.settings.floatingButton
	if enabled and not button then
		button = Create()
	end
	if button then
		button:SetShown(enabled)
	end
end

--- Puts the button back in its default place (used by "reset all data").
function FloatingButton:ResetPosition()
	if button then
		RestorePosition(button)
	end
end

ns.Events:On("PANTOMIME_READY", function()
	FloatingButton:Update()
end)
