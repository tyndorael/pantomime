-- One row of the panel list: either an emote or a collapsible category header.
-- Rows are recycled by the ScrollBox; Init() is called every time a row shows new data.
local _, ns = ...
local L = ns.L

local EmoteButton = {}
ns.EmoteButton = EmoteButton

EmoteButton.ROW_HEIGHT = 24

local FLAG_SIZE = 14
-- Flags use an icon in addition to color (accessibility). Atlases were found in the forever UI source.
local ATLAS_FAVORITE = "friendslist-favorite" -- TODO(verify) renders in Forever
local ATLAS_VOICE = "voicechat-icon-speaker" -- TODO(verify) renders in Forever
-- TODO(verify): placeholder until Phase 4 picks the final icon set.
local TEXTURE_ANIMATED = "Interface\\Icons\\Ability_Rogue_Sprint"

local FACTION_LABEL_KEYS = { Alliance = "FACTION_ALLIANCE", Horde = "FACTION_HORDE" }

local function OnClick(self, mouseButton)
	ns.Panel:OnRowClick(self, mouseButton)
end

local function OnEnter(self)
	EmoteButton.ShowTooltip(self)
end

local function OnLeave()
	GameTooltip:Hide()
end

local function Setup(button)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	local highlight = button:CreateTexture(nil, "HIGHLIGHT")
	highlight:SetAllPoints()
	highlight:SetColorTexture(1, 1, 1, 0.08)

	local selected = button:CreateTexture(nil, "BACKGROUND")
	selected:SetAllPoints()
	selected:SetColorTexture(1, 0.82, 0, 0.15)
	selected:Hide()
	button.Selected = selected

	local hotkey = button:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	hotkey:SetPoint("LEFT", 2, 0)
	hotkey:SetWidth(14)
	hotkey:SetJustifyH("CENTER")
	button.Hotkey = hotkey

	local favorite = button:CreateTexture(nil, "ARTWORK")
	favorite:SetSize(FLAG_SIZE, FLAG_SIZE)
	favorite:SetPoint("RIGHT", -4, 0)
	favorite:SetAtlas(ATLAS_FAVORITE)
	button.Favorite = favorite

	local voice = button:CreateTexture(nil, "ARTWORK")
	voice:SetSize(FLAG_SIZE, FLAG_SIZE)
	voice:SetPoint("RIGHT", favorite, "LEFT", -3, 0)
	voice:SetAtlas(ATLAS_VOICE)
	button.Voice = voice

	local animated = button:CreateTexture(nil, "ARTWORK")
	animated:SetSize(FLAG_SIZE, FLAG_SIZE)
	animated:SetPoint("RIGHT", voice, "LEFT", -3, 0)
	animated:SetTexture(TEXTURE_ANIMATED)
	animated:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.Animated = animated

	local name = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	name:SetPoint("LEFT", 20, 0)
	name:SetJustifyH("LEFT")
	name:SetWordWrap(false)
	button.Name = name

	local alias = button:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
	alias:SetPoint("LEFT", name, "RIGHT", 8, 0)
	alias:SetPoint("RIGHT", animated, "LEFT", -6, 0)
	alias:SetJustifyH("LEFT")
	alias:SetWordWrap(false)
	button.Alias = alias

	button:SetScript("OnClick", OnClick)
	button:SetScript("OnEnter", OnEnter)
	button:SetScript("OnLeave", OnLeave)
end

local function InitHeader(button, data)
	button.Name:SetFontObject("GameFontNormal")
	local sign = data.collapsed and "+" or "-"
	button.Name:SetText(("%s  %s (%d)"):format(sign, L["CATEGORY_" .. data.category], data.count))
	button.Alias:SetText("")
	button.Hotkey:SetText("")
	button.Selected:Hide()
	button.Favorite:Hide()
	button.Voice:Hide()
	button.Animated:Hide()
end

local function InitEmote(button, data)
	local entry = data.entry
	local restricted = ns.db.debug.restricted and ns.db.debug.restricted[entry.token]
	button.Name:SetFontObject(restricted and "GameFontDisable" or "GameFontHighlight")
	button.Name:SetText(entry.name)
	button.Alias:SetText(entry.aliases[1] or "")
	button.Hotkey:SetText("")
	button.Selected:SetShown(ns.Panel:IsSelected(data))
	button.Favorite:SetShown(ns.Usage.IsFavorite(ns.db, entry.token))
	button.Voice:SetShown(entry.voice)
	button.Animated:SetShown(entry.animated)
end

function EmoteButton.Init(button, data)
	if not button.Name then
		Setup(button)
	end
	button.data = data
	if data.kind == "header" then
		InitHeader(button, data)
	else
		InitEmote(button, data)
	end
end

function EmoteButton.ShowTooltip(button)
	local data = button.data
	if not data or data.kind ~= "emote" then
		return
	end
	local entry = data.entry
	GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
	GameTooltip_SetTitle(GameTooltip, entry.name)
	GameTooltip:AddLine(entry.command, 1, 1, 1)
	if #entry.aliases > 0 then
		GameTooltip:AddLine(L.TOOLTIP_ALIASES:format(table.concat(entry.aliases, ", ")), 0.7, 0.7, 0.7, true)
	end
	if entry.animated then
		GameTooltip:AddLine(L.FLAG_ANIMATED, 0.4, 0.8, 1)
	end
	if entry.voice then
		GameTooltip:AddLine(L.FLAG_VOICE, 0.4, 0.8, 1)
	end
	if entry.faction then
		GameTooltip:AddLine(L.FLAG_FACTION_ONLY:format(L[FACTION_LABEL_KEYS[entry.faction]]), 1, 0.82, 0)
	end
	local position = ns.Usage.GetFavoritePosition(ns.db, entry.token)
	local keyText = ns.Bindings.GetFavoriteKeyText(position)
	if keyText then
		GameTooltip:AddLine(L.TOOLTIP_SHORTCUT:format(keyText), 1, 0.82, 0)
	end
	local inWheels = {}
	for index = 1, ns.Wheels.COUNT do
		local wheel = ns.Wheels.Get(ns.db, index)
		if wheel and ns.Wheels.Find(wheel, entry.token) then
			inWheels[#inWheels + 1] = index
		end
	end
	if #inWheels > 0 then
		GameTooltip:AddLine(L.TOOLTIP_IN_WHEELS:format(table.concat(inWheels, ", ")), 1, 0.82, 0)
	end
	if ns.db.debug.restricted and ns.db.debug.restricted[entry.token] then
		GameTooltip:AddLine(L.FLAG_RESTRICTED, 1, 0.3, 0.3, true)
	end
	GameTooltip_AddInstructionLine(GameTooltip, L.TOOLTIP_CLICK)
	GameTooltip_AddInstructionLine(GameTooltip, L.TOOLTIP_SHIFT_CLICK)
	GameTooltip_AddInstructionLine(GameTooltip, L.TOOLTIP_RIGHT_CLICK)
	GameTooltip:Show()
end
