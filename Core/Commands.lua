-- Slash commands and Addon Compartment entry points (the only intentional global functions).
local _, ns = ...
local L = ns.L

local function PrintHelp()
	ns.Print(L.SLASH_HELP_HEADER)
	ns.Print(L.SLASH_HELP_TOGGLE)
	ns.Print(L.SLASH_HELP_RESET)
	ns.Print(L.SLASH_HELP_HELP)
end

-- Subcommand -> handler(rest). Later phases add wheel, debug, test, export, import, stop...
local SUBCOMMANDS = {
	help = PrintHelp,
	reset = function()
		ns.Panel:ResetLayout()
		ns.Print(L.PANEL_RESET_DONE)
	end,
}

local function HandleSlash(message)
	message = strtrim(message or "")
	if message == "" then
		ns.Panel:Toggle()
		return
	end
	local command, rest = message:match("^(%S+)%s*(.*)$")
	local handler = SUBCOMMANDS[strlower(command)]
	if handler then
		handler(rest)
	else
		ns.Print(L.SLASH_UNKNOWN:format(command))
	end
end

SLASH_PANTOMIME1 = "/panto"
SLASH_PANTOMIME2 = "/pmime"
SlashCmdList.PANTOMIME = HandleSlash

-- Addon Compartment (declared in Pantomime.toc). The client calls these with (addonName, ...).
function Pantomime_OnAddonCompartmentClick()
	ns.Panel:Toggle()
end

function Pantomime_OnAddonCompartmentEnter(_, button)
	GameTooltip:SetOwner(button, "ANCHOR_LEFT")
	GameTooltip_SetTitle(GameTooltip, L.ADDON_TITLE)
	GameTooltip_AddInstructionLine(GameTooltip, L.COMPARTMENT_LEFT_CLICK)
	GameTooltip:Show()
end

function Pantomime_OnAddonCompartmentLeave()
	GameTooltip:Hide()
end
