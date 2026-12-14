-- Button on the minimap edge (on by default; Options or /panto minimap toggles it).
-- Left-click: panel. Right-click: wheels and options. Drag: slide it around the minimap.
--
-- Pantomime bundles no library, but most players run another addon that loaded LibStub, LibDataBroker-1.1
-- (ElvUI ships it) and LibDBIcon-1.0 (BigWigs, Atlas, LuckyoneUI... ship it). At PANTOMIME_READY:
--   1. With LibDataBroker, we register a "launcher" data object (broker bars list it).
--   2. With LibDBIcon too, LibDBIcon draws the minimap button from that object. This is what minimap
--      button collectors look for (LuckyoneUI, NaowhForever, WindTools... only gather LibDBIcon buttons).
--   3. Otherwise we draw our own button: a NAMED child of Minimap with its icon in `.icon` / <name>Icon,
--      which collectors that sweep Minimap children can still gather.
-- Both use PantomimeDB.minimap as LibDBIcon's db: `minimapPos` (degrees, 0 = right, counter-clockwise)
-- and `hide`, which mirrors settings.minimapButton.
local addonName, ns = ...
local L = ns.L
local Theme = ns.Theme
local COLOR = Theme.COLOR
local MinimapMath = ns.MinimapMath

local MinimapButton = {}
ns.MinimapButton = MinimapButton

local BUTTON_NAME = "PantomimeMinimapButton"
local BUTTON_SIZE = 31
local ICON_SIZE = 18

local button -- our own button (fallback when LibDBIcon is not loaded)
local dbIcon -- LibDBIcon-1.0, when Pantomime registered with it
local dataObject -- our LibDataBroker launcher
local ready = false

--- A library another addon loaded through LibStub, or nil. Never errors when LibStub or the library is missing.
local function GetLibrary(major)
	if type(LibStub) ~= "table" then
		return nil
	end
	return LibStub(major, true)
end

--- GetMinimapShape is not Blizzard's: minimap addons define it (ElvUI returns "SQUARE"). Default: round.
local function GetShape()
	if type(GetMinimapShape) == "function" then
		return GetMinimapShape() or "ROUND"
	end
	return "ROUND"
end

--- The minimap button that is in use (ours or LibDBIcon's), or nil.
local function GetMinimapFrame()
	if dbIcon then
		return dbIcon:GetMinimapButton(addonName)
	end
	return button
end

--- True when `frame` is the minimap button and still sits on the minimap (no collector took it).
local function IsOnMinimap(frame)
	return frame ~= nil and frame == GetMinimapFrame() and frame:GetParent() == Minimap
end

--- Right-click menu, shared by the minimap button and broker displays. "Hide this button" only shows
--- on the minimap button itself (also once a collector gathered it).
local function OpenMenu(owner)
	local onMinimapButton = owner ~= nil and owner == GetMinimapFrame()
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
		root:CreateCheckbox(L.MENU_EMOTE_BAR, function()
			return ns.EmoteBar:IsEnabled()
		end, function()
			ns.EmoteBar:Toggle()
		end)
		root:CreateDivider()
		root:CreateButton(L.MENU_OPTIONS, function()
			ns.Settings:Open()
		end)
		if onMinimapButton then
			root:CreateButton(L.MENU_HIDE_MINIMAP_BUTTON, function()
				ns.db.settings.minimapButton = false
				MinimapButton:Update()
				ns.Print(L.MINIMAP_BUTTON_HIDDEN)
			end)
		end
	end)
end

local function OnClick(frame, mouseButton)
	if mouseButton == "RightButton" then
		OpenMenu(frame)
	else
		ns.Panel:Toggle()
	end
end

local function AddTooltipLines(tooltip, canDrag)
	GameTooltip_SetTitle(tooltip, L.ADDON_TITLE)
	Theme.AddTooltipHint(tooltip, L.CHAT_BUTTON_LEFT)
	Theme.AddTooltipHint(tooltip, L.MINIMAP_BUTTON_RIGHT)
	if canDrag then
		Theme.AddTooltipHint(tooltip, L.MINIMAP_BUTTON_DRAG)
	end
end

-- Own button ----------------------------------------------------------------------------------------

local function UpdatePosition(self)
	local x, y = MinimapMath.Offset(ns.db.minimap.minimapPos, Minimap:GetWidth(), Minimap:GetHeight(), GetShape())
	self:ClearAllPoints()
	self:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

--- Opens the tooltip towards the middle of the screen (collectors may move the button anywhere).
local function OnEnter(self)
	local x = self:GetCenter()
	local onRightHalf = x and x * self:GetEffectiveScale() > UIParent:GetWidth() * UIParent:GetEffectiveScale() / 2
	GameTooltip:SetOwner(self, onRightHalf and "ANCHOR_LEFT" or "ANCHOR_RIGHT")
	AddTooltipLines(GameTooltip, IsOnMinimap(self))
	GameTooltip:Show()
end

-- OnUpdate runs only between OnDragStart and OnDragStop.
local function OnDragUpdate(self)
	local centerX, centerY = Minimap:GetCenter()
	if not centerX then
		return
	end
	local cursorX, cursorY = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	ns.db.minimap.minimapPos = MinimapMath.AngleTo(centerX, centerY, cursorX / scale, cursorY / scale)
	UpdatePosition(self)
end

local function OnDragStart(self)
	-- A button collector that took the button over (new parent) decides where it goes.
	if self:GetParent() ~= Minimap then
		return
	end
	GameTooltip:Hide()
	self:SetScript("OnUpdate", OnDragUpdate)
end

local function OnDragStop(self)
	self:SetScript("OnUpdate", nil)
end

local function CreateOwnButton()
	local b = CreateFrame("Button", BUTTON_NAME, Minimap)
	b:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")

	b.background = Theme.CreateCircle(b, BUTTON_SIZE, "BACKGROUND", 0, COLOR.accent)
	b.fill = Theme.CreateCircle(b, BUTTON_SIZE - 4, "BACKGROUND", 1, COLOR.surface)
	local highlight = Theme.CreateCircle(b, BUTTON_SIZE - 4, "HIGHLIGHT", 0, COLOR.accent, 0.15)
	highlight:SetBlendMode("ADD")

	-- Named and stored as .icon: collectors that reskin buttons look for either.
	local icon = b:CreateTexture(BUTTON_NAME .. "Icon", "ARTWORK")
	icon:SetTexture(Theme.TexturePath("Logo"))
	icon:SetSize(ICON_SIZE, ICON_SIZE)
	icon:SetPoint("CENTER")
	Theme.SetColor(icon, COLOR.accent)
	b.icon = icon

	b:SetScript("OnClick", OnClick)
	b:SetScript("OnEnter", OnEnter)
	b:SetScript("OnLeave", function()
		GameTooltip:Hide()
	end)
	b:SetScript("OnDragStart", OnDragStart)
	b:SetScript("OnDragStop", OnDragStop)
	b:SetScript("OnHide", OnDragStop)
	UpdatePosition(b)
	return b
end

-- LibDataBroker / LibDBIcon -------------------------------------------------------------------------

--- Registers our launcher when another addon has loaded LibDataBroker-1.1. Returns the data object or nil.
local function RegisterBroker()
	local broker = GetLibrary("LibDataBroker-1.1")
	if not broker then
		return nil
	end
	return broker:NewDataObject(addonName, {
		type = "launcher",
		label = L.ADDON_TITLE,
		icon = ns.ICON, -- LogoIcon.tga is already colored, no tint needed
		OnClick = OnClick,
		OnTooltipShow = function(tooltip)
			AddTooltipLines(tooltip, tooltip.GetOwner ~= nil and IsOnMinimap(tooltip:GetOwner()))
		end,
	})
end

--- Hands the minimap button to LibDBIcon when another addon has loaded it. Returns true on success.
local function RegisterDBIcon()
	local lib = GetLibrary("LibDBIcon-1.0")
	if not (lib and dataObject) then
		return false
	end
	if not lib:IsRegistered(addonName) then
		ns.db.minimap.hide = not ns.db.settings.minimapButton
		lib:Register(addonName, dataObject, ns.db.minimap)
	end
	dbIcon = lib
	return true
end

-- Public --------------------------------------------------------------------------------------------

--- Shows or hides the button according to the setting (creating our own the first time it is needed).
--- With LibDBIcon, Refresh also hands it the current db table (it changes after "reset all data").
function MinimapButton:Update()
	if not ready then
		return
	end
	local enabled = ns.db.settings.minimapButton
	if dbIcon then
		ns.db.minimap.hide = not enabled
		dbIcon:Refresh(addonName, ns.db.minimap)
		return
	end
	if enabled and not button and Minimap then
		button = CreateOwnButton()
	end
	if button then
		button:SetShown(enabled)
	end
end

--- Puts the button back at the default angle (used by "reset all data", after the DB was refilled).
--- Our own button is left alone while a collector owns it.
function MinimapButton:ResetPosition()
	if dbIcon then
		self:Update()
	elseif button and button:GetParent() == Minimap then
		UpdatePosition(button)
	end
end

--- "libdbicon", "own" or "none" (button off and never created). For /panto debug.
function MinimapButton:GetMode()
	if dbIcon then
		return "libdbicon"
	end
	return button and "own" or "none"
end

ns.Events:On("PANTOMIME_READY", function()
	ready = true
	dataObject = dataObject or RegisterBroker()
	RegisterDBIcon()
	MinimapButton:Update()
end)
