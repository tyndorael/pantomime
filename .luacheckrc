-- luacheck configuration for Pantomime (WoW: Forever addon, Lua 5.1)
std = "lua51"
max_line_length = 120
codes = true

exclude_files = {
	"ref/",
	".release/",
	".luarocks/",
	"lua_modules/",
}

ignore = {
	"212/self", -- unused argument "self" in methods
}

-- Globals Pantomime is allowed to WRITE. Keep this list minimal (see CLAUDE.md "Zero globals").
globals = {
	-- SavedVariables
	"PantomimeDB",
	"PantomimeCharDB",
	-- Slash commands
	"SLASH_PANTOMIME1",
	"SLASH_PANTOMIME2",
	"SlashCmdList",
	-- Addon Compartment callbacks (named in Pantomime.toc)
	"Pantomime_OnAddonCompartmentClick",
	"Pantomime_OnAddonCompartmentEnter",
	"Pantomime_OnAddonCompartmentLeave",
	-- Key bindings (Bindings.xml). BINDING_NAME_PANTOMIME_* labels are written through _G in UI/Bindings.lua.
	"BINDING_HEADER_PANTOMIME",
	"Pantomime_OnBinding",
}

-- WoW API / FrameXML globals Pantomime READS. Add entries only after verifying them in ref/wow-ui-source.
read_globals = {
	-- Lua extensions provided by the WoW client
	"strtrim",
	"strsplit",
	"strlower",
	"strupper",
	"tinsert",
	"tremove",
	"wipe",
	"format",
	"date",
	-- Client info
	"GetBuildInfo",
	"GetLocale",
	"GetTime",
	"WOW_PROJECT_ID",
	"C_AddOns",
	"C_Timer",
	"IsInInstance",
	"InCombatLockdown",
	"C_RestrictedActions", -- IsAddOnRestrictionActive (RestrictedActionsDocumentation.lua)
	"Enum", -- Enum.AddOnRestrictionType (RestrictedActionsConstantsDocumentation.lua)
	"issecretvalue",
	"IsShiftKeyDown",
	-- Units
	"UnitName",
	"UnitGUID",
	"UnitExists",
	"UnitIsPlayer",
	"UnitIsUnit",
	"UnitFactionGroup",
	"Ambiguate",
	-- Frames / UI
	"CreateFrame",
	"UIParent",
	"Minimap",
	-- Defined by other addons, never by Blizzard: both may be nil (UI/MinimapButton.lua checks).
	"GetMinimapShape", -- minimap addons (ElvUI, SexyMap...) report a square or partly square minimap
	"LibStub", -- looked up for LibDataBroker-1.1 / LibDBIcon-1.0 loaded by other addons; Pantomime bundles none
	"UISpecialFrames",
	"GetCursorPosition",
	"IsMouseButtonDown",
	"ButtonFrameTemplate_HideButtonBar",
	"ButtonFrameTemplate_HidePortrait",
	"GameTooltip",
	"GameTooltip_SetTitle",
	"GameTooltip_AddColoredLine", -- through Theme.AddTooltipHint; never GameTooltip_AddInstructionLine (fixed green)
	"hooksecurefunc",
	"DEFAULT_CHAT_FRAME",
	"CreateColor",
	"GameFontHighlight",
	"PlaySound",
	"SOUNDKIT",
	"MenuUtil",
	"CreateDataProvider",
	"CreateScrollBoxListLinearView",
	"ScrollUtil",
	"ScrollBoxListMixin",
	"ScrollBoxConstants",
	"ChatFrameMenuButton",
	"ChatFrame1",
	-- Options (Blizzard_Settings_Shared: Blizzard_Settings.lua, Blizzard_SettingControls.lua)
	"Settings",
	"CreateSettingsListSectionHeaderInitializer",
	"CreateSettingsButtonInitializer",
	"MinimalSliderWithSteppersMixin",
	-- Key bindings
	"GetBindingKey",
	"GetBindingText",
	-- Emotes / chat
	"MAXEMOTEINDEX",
	"EmoteList",
	"TextEmoteSpeechList",
	"hash_EmoteTokenList",
	"DoEmote", -- only checked for existence by /panto debug; removed in 12.0.0, never call it
	"C_ChatInfo",
	"ChatFrameUtil",
}

files["tests/**/*_spec.lua"] = { std = "+busted" }
files["tests/helpers/*.lua"] = { std = "+busted" }
-- The locale spec fakes the client's GetLocale() while it loads each locale file.
files["tests/locale_spec.lua"] = { std = "+busted", globals = { "GetLocale" } }
files["Tools/**/*.lua"] = { read_globals = { "arg" } }
