-- Base locale. Every player-visible string lives here; other locale files only override keys.
local _, ns = ...

-- Missing keys fall back to the key itself so an untranslated string is visible instead of an error.
local L = setmetatable({}, {
	__index = function(_, key)
		return key
	end,
})
ns.L = L

L.ADDON_TITLE = "Pantomime"

-- Panel
L.PANEL_EMPTY = "Your emotes will appear here."

-- Addon Compartment
L.COMPARTMENT_LEFT_CLICK = "Click to open or close the emote panel."

-- Slash commands
L.SLASH_HELP_HEADER = "Commands:"
L.SLASH_HELP_TOGGLE = "/panto - open or close the emote panel"
L.SLASH_HELP_RESET = "/panto reset - reset the panel position and scale"
L.SLASH_HELP_HELP = "/panto help - show this list"
L.SLASH_UNKNOWN = 'Unknown command "%s". Type /panto help.'
L.PANEL_RESET_DONE = "Panel position and scale reset."
