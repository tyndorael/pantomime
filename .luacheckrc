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
	-- Key bindings (Bindings.xml, Phase 2)
	"BINDING_HEADER_PANTOMIME",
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
	-- Client info
	"GetBuildInfo",
	"GetLocale",
	"WOW_PROJECT_ID",
	"C_AddOns",
	-- Frames / UI
	"CreateFrame",
	"UIParent",
	"UISpecialFrames",
	"GetCursorPosition",
	"ButtonFrameTemplate_HideButtonBar",
	"GameTooltip",
	"GameTooltip_SetTitle",
	"GameTooltip_AddInstructionLine",
	"DEFAULT_CHAT_FRAME",
	"CreateColor",
	"PlaySound",
	"SOUNDKIT",
	-- Emotes / chat (Phase 1)
	"MAXEMOTEINDEX",
	"C_ChatInfo",
}

files["tests/**/*_spec.lua"] = { std = "+busted" }
files["tests/helpers/*.lua"] = { std = "+busted" }
files["Tools/**/*.lua"] = { read_globals = { "arg" } }
