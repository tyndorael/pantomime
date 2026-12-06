-- Slash commands and Addon Compartment entry points (the only intentional global functions).
local _, ns = ...
local L = ns.L

local function PrintHelp()
	ns.Print(L.SLASH_HELP_HEADER)
	ns.Print(L.SLASH_HELP_TOGGLE)
	ns.Print(L.SLASH_HELP_EMOTE)
	ns.Print(L.SLASH_HELP_WHEEL)
	ns.Print(L.SLASH_HELP_WHEELS)
	ns.Print(L.SLASH_HELP_WHEELMODE)
	ns.Print(L.SLASH_HELP_CHATBUTTON)
	ns.Print(L.SLASH_HELP_DEBUG)
	ns.Print(L.SLASH_HELP_TEST)
	ns.Print(L.SLASH_HELP_STOP)
	ns.Print(L.SLASH_HELP_RESET)
	ns.Print(L.SLASH_HELP_HELP)
end

-- Subcommand -> handler(rest). Later phases add export, import...
local SUBCOMMANDS = {
	help = PrintHelp,
	wheel = function(rest)
		local index = tonumber(rest)
		if index and index >= 1 and index <= ns.Wheels.COUNT and index == math.floor(index) then
			ns.Wheel:Open(index, "click")
		else
			ns.Print(L.SLASH_WHEEL_USAGE)
		end
	end,
	wheels = function()
		ns.WheelEditor:Open()
	end,
	wheelmode = function()
		local settings = ns.db.settings
		settings.wheelClickToConfirm = not settings.wheelClickToConfirm
		ns.Print(settings.wheelClickToConfirm and L.WHEEL_MODE_CLICK or L.WHEEL_MODE_HOLD)
	end,
	chatbutton = function()
		local settings = ns.db.settings
		settings.chatButton = not settings.chatButton
		ns.ChatButton:Update()
		ns.Print(settings.chatButton and L.CHAT_BUTTON_SHOWN or L.CHAT_BUTTON_HIDDEN)
	end,
	reset = function()
		ns.Panel:ResetLayout()
		ns.Print(L.PANEL_RESET_DONE)
	end,
	debug = function()
		ns.Diagnostics:PrintDebug()
	end,
	test = function()
		ns.TestPanel:Toggle()
	end,
	stop = function()
		if not ns.Diagnostics:Stop() then
			ns.Print(L.NOTHING_TO_STOP)
		end
	end,
}

--- "/panto dance": typing the command is a key press, so this runs inside a hardware event.
local function PerformByName(text)
	local entry = ns.catalog and ns.Catalog.Lookup(ns.catalog, text)
	if not entry then
		return false
	end
	ns.Performer:EmoteWithFeedback(entry, { fromHardwareEvent = true })
	return true
end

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
	elseif not PerformByName(message) then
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
