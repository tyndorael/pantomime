-- Small round button next to the chat frame (on by default, /panto chatbutton toggles it).
-- It sits right above Blizzard's chat menu button, in the same faded button column.
local _, ns = ...
local L = ns.L

local ChatButton = {}
ns.ChatButton = ChatButton

local BUTTON_SIZE = 26
local ICON_SIZE = 20
local CIRCLE_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"

local button

local function OpenMenu(owner)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L.ADDON_TITLE)
		for index = 1, ns.Wheels.COUNT do
			root:CreateButton(L.MENU_OPEN_WHEEL:format(index), function()
				ns.Wheel:Open(index, "click")
			end)
		end
		root:CreateDivider()
		root:CreateButton(L.MENU_HIDE_CHAT_BUTTON, function()
			ns.db.settings.chatButton = false
			ChatButton:Update()
			ns.Print(L.CHAT_BUTTON_HIDDEN)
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
	GameTooltip:Show()
end

local function OnLeave()
	GameTooltip:Hide()
end

local function Create()
	local anchor = ChatFrameMenuButton
	local parent = anchor and anchor:GetParent() or UIParent
	local b = CreateFrame("Button", "PantomimeChatButton", parent)
	b:SetSize(BUTTON_SIZE, BUTTON_SIZE)
	b:SetFrameStrata("MEDIUM")
	if anchor then
		b:SetPoint("BOTTOM", anchor, "TOP", 0, 2)
	else
		b:SetPoint("BOTTOMRIGHT", ChatFrame1, "BOTTOMLEFT", -6, 0)
	end
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	local mask = b:CreateMaskTexture()
	mask:SetTexture(CIRCLE_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")

	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetSize(ICON_SIZE, ICON_SIZE)
	icon:SetPoint("CENTER")
	icon:SetTexture(ns.ICON)
	mask:SetAllPoints(icon)
	icon:AddMaskTexture(mask)
	b.Icon = icon

	local highlight = b:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints(icon)
	highlight:SetColorTexture(1, 1, 1, 0.25)
	highlight:AddMaskTexture(mask)

	b:SetScript("OnClick", OnClick)
	b:SetScript("OnEnter", OnEnter)
	b:SetScript("OnLeave", OnLeave)
	b:SetScript("OnMouseDown", function()
		icon:SetPoint("CENTER", 1, -1)
	end)
	b:SetScript("OnMouseUp", function()
		icon:SetPoint("CENTER", 0, 0)
	end)
	return b
end

--- Shows or hides the button according to the setting (creating it the first time it is needed).
function ChatButton:Update()
	local enabled = ns.db.settings.chatButton
	if enabled and not button then
		button = Create()
	end
	if button then
		button:SetShown(enabled)
	end
end

ns.Events:On("PANTOMIME_READY", function()
	ChatButton:Update()
end)
