-- Options > AddOns > Pantomime, built with the native Settings API (vertical layout, proxy settings).
-- Proxy settings read and write ns.db.settings through accessors, so "reset all data" (which refills the
-- same table) never leaves the Settings panel pointing at a stale table.
local _, ns = ...
local L = ns.L
local Custom = ns.Custom

local SettingsPanel = {}
ns.Settings = SettingsPanel

local category

local function Get(key)
	return function()
		return ns.db.settings[key]
	end
end

local function Set(key, onChange)
	return function(value)
		ns.db.settings[key] = value
		if onChange then
			onChange(value)
		end
	end
end

local function AddCheckbox(key, label, tooltip, default, onChange)
	local setting = Settings.RegisterProxySetting(
		category,
		"PANTOMIME_" .. key:upper(),
		Settings.VarType.Boolean,
		label,
		default,
		Get(key),
		Set(key, onChange)
	)
	Settings.CreateCheckbox(category, setting, tooltip)
end

local function AddSlider(key, label, tooltip, default, minValue, maxValue, step, formatter, onChange)
	local setting = Settings.RegisterProxySetting(
		category,
		"PANTOMIME_" .. key:upper(),
		Settings.VarType.Number,
		label,
		default,
		Get(key),
		Set(key, onChange)
	)
	local options = Settings.CreateSliderOptions(minValue, maxValue, step)
	options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, formatter)
	Settings.CreateSlider(category, setting, options, tooltip)
end

local function AddDropdown(key, label, tooltip, default, choices, onChange)
	local setting = Settings.RegisterProxySetting(
		category,
		"PANTOMIME_" .. key:upper(),
		Settings.VarType.String,
		label,
		default,
		Get(key),
		Set(key, onChange)
	)
	local function GetOptions()
		local container = Settings.CreateControlTextContainer()
		for _, choice in ipairs(choices) do
			container:Add(choice[1], choice[2])
		end
		return container:GetData()
	end
	Settings.CreateDropdown(category, setting, GetOptions, tooltip)
end

local function AddHeader(text)
	SettingsPanel.layout:AddInitializer(CreateSettingsListSectionHeaderInitializer(text))
end

local function AddButton(label, buttonText, tooltip, onClick)
	SettingsPanel.layout:AddInitializer(CreateSettingsButtonInitializer(label, buttonText, onClick, tooltip, true))
end

local function RefreshPanel()
	if ns.Panel:IsShown() then
		ns.Panel:Refresh(true)
	end
end

local function FormatPercent(value)
	return ("%d%%"):format(math.floor(value * 100 + 0.5))
end

local function FormatSeconds(value)
	return L.SETTINGS_SECONDS:format(value)
end

--- Erases favorites, wheels, custom emotes, settings and this character's recents, then rebuilds.
local function ResetAllData()
	ns.Runner:Stop()
	ns.ResetDB(ns.db, false)
	ns.ResetDB(ns.charDB, true)
	ns.Runner:RebuildCustom()
	ns.Panel:ResetLayout()
	ns.Panel:ApplyScale()
	ns.ChatButton:Update()
	ns.FloatingButton:Update()
	ns.FloatingButton:ResetPosition()
	ns.MinimapButton:Update()
	ns.MinimapButton:ResetPosition()
	ns.EmoteBar:Update()
	ns.EmoteBar:ResetPosition()
	RefreshPanel()
end

--- Asks for a second click in a menu before erasing everything (no popup, like deleting a custom emote).
local function ConfirmReset(owner)
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle(L.SETTINGS_RESET_DATA_CONFIRM_TITLE)
		root:CreateButton(L.SETTINGS_RESET_DATA_CONFIRM, function()
			ResetAllData()
			ns.Print(L.SETTINGS_RESET_DATA_DONE)
		end)
		root:CreateButton(L.SETTINGS_CANCEL, function() end)
	end)
end

local function Register()
	local layout
	category, layout = Settings.RegisterVerticalLayoutCategory(L.ADDON_TITLE)
	SettingsPanel.layout = layout
	local defaults = ns.DB_DEFAULTS.settings

	AddHeader(L.SETTINGS_SECTION_PANEL)
	AddCheckbox("openAtCursor", L.SETTINGS_OPEN_AT_CURSOR, L.SETTINGS_OPEN_AT_CURSOR_TOOLTIP, defaults.openAtCursor)
	AddCheckbox("closeAfterPerform", L.SETTINGS_CLOSE_AFTER, L.SETTINGS_CLOSE_AFTER_TOOLTIP, defaults.closeAfterPerform)
	AddDropdown("viewMode", L.SETTINGS_VIEW, L.SETTINGS_VIEW_TOOLTIP, defaults.viewMode, {
		{ "list", L.SETTINGS_VIEW_LIST },
		{ "grid", L.SETTINGS_VIEW_GRID },
	}, function(value)
		ns.Panel:SetViewMode(value)
	end)
	AddDropdown("sortMode", L.SETTINGS_SORT, L.SETTINGS_SORT_TOOLTIP, defaults.sortMode, {
		{ "alpha", L.SETTINGS_SORT_ALPHA },
		{ "usage", L.SETTINGS_SORT_USAGE },
	}, RefreshPanel)
	AddSlider(
		"scale",
		L.SETTINGS_SCALE,
		L.SETTINGS_SCALE_TOOLTIP,
		defaults.scale,
		ns.SCALE_MIN,
		ns.SCALE_MAX,
		0.05,
		FormatPercent,
		function()
			ns.Panel:ApplyScale()
		end
	)
	AddCheckbox("showPreview", L.SETTINGS_PREVIEW, L.SETTINGS_PREVIEW_TOOLTIP, defaults.showPreview, function(value)
		if not value then
			ns.Preview:Release()
		end
	end)
	AddCheckbox("showHidden", L.SETTINGS_SHOW_HIDDEN, L.SETTINGS_SHOW_HIDDEN_TOOLTIP, defaults.showHidden, RefreshPanel)
	AddButton(L.SETTINGS_UNHIDE_ALL, L.SETTINGS_UNHIDE_ALL_BUTTON, L.SETTINGS_UNHIDE_ALL_TOOLTIP, function()
		ns.Print(L.UNHIDE_ALL_DONE:format(ns.Usage.UnhideAll(ns.db)))
		RefreshPanel()
		ns.Events:Fire("PANTOMIME_FAVORITES_CHANGED") -- the emote bar dims hidden favorites
	end)
	AddButton(L.SETTINGS_RESET_POSITION, L.SETTINGS_RESET_BUTTON, L.SETTINGS_RESET_POSITION_TOOLTIP, function()
		ns.Panel:ResetLayout()
		ns.Print(L.PANEL_RESET_DONE)
	end)

	AddHeader(L.SETTINGS_SECTION_WHEELS)
	AddCheckbox(
		"wheelClickToConfirm",
		L.SETTINGS_WHEEL_CLICK,
		L.SETTINGS_WHEEL_CLICK_TOOLTIP,
		defaults.wheelClickToConfirm
	)
	AddCheckbox("mouseoverTarget", L.SETTINGS_MOUSEOVER, L.SETTINGS_MOUSEOVER_TOOLTIP, defaults.mouseoverTarget)

	AddHeader(L.SETTINGS_SECTION_SEQUENCES)
	AddSlider(
		"chainDelay",
		L.SETTINGS_CHAIN_DELAY,
		L.SETTINGS_CHAIN_DELAY_TOOLTIP,
		defaults.chainDelay,
		Custom.MIN_DELAY,
		Custom.MAX_DELAY,
		1,
		FormatSeconds
	)

	AddHeader(L.SETTINGS_SECTION_BUTTONS)
	AddCheckbox("emoteBar", L.SETTINGS_EMOTE_BAR, L.SETTINGS_EMOTE_BAR_TOOLTIP, defaults.emoteBar, function()
		ns.EmoteBar:Update()
	end)
	AddCheckbox(
		"minimapButton",
		L.SETTINGS_MINIMAP_BUTTON,
		L.SETTINGS_MINIMAP_BUTTON_TOOLTIP,
		defaults.minimapButton,
		function()
			ns.MinimapButton:Update()
		end
	)
	AddCheckbox("chatButton", L.SETTINGS_CHAT_BUTTON, L.SETTINGS_CHAT_BUTTON_TOOLTIP, defaults.chatButton, function()
		ns.ChatButton:Update()
	end)
	AddCheckbox(
		"floatingButton",
		L.SETTINGS_FLOATING_BUTTON,
		L.SETTINGS_FLOATING_BUTTON_TOOLTIP,
		defaults.floatingButton,
		function()
			ns.FloatingButton:Update()
		end
	)

	AddHeader(L.SETTINGS_SECTION_DATA)
	AddButton(L.SETTINGS_RESET_DATA, L.SETTINGS_RESET_DATA_BUTTON, L.SETTINGS_RESET_DATA_TOOLTIP, ConfirmReset)

	Settings.RegisterAddOnCategory(category)
end

--- Opens Options > AddOns > Pantomime.
function SettingsPanel:Open()
	if category then
		Settings.OpenToCategory(category:GetID())
	end
end

ns.Events:On("PANTOMIME_READY", function()
	if not category then
		Register()
	end
end)
