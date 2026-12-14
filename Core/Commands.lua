-- Slash commands and Addon Compartment entry points (the only intentional global functions).
local _, ns = ...
local L = ns.L
local Theme = ns.Theme

local function PrintHelp()
	ns.Print(L.SLASH_HELP_HEADER)
	ns.Print(L.SLASH_HELP_TOGGLE)
	ns.Print(L.SLASH_HELP_EMOTE)
	ns.Print(L.SLASH_HELP_WHEEL)
	ns.Print(L.SLASH_HELP_WHEELS)
	ns.Print(L.SLASH_HELP_WHEELMODE)
	ns.Print(L.SLASH_HELP_CHATBUTTON)
	ns.Print(L.SLASH_HELP_PREVIEW)
	ns.Print(L.SLASH_HELP_BAR)
	ns.Print(L.SLASH_HELP_BUTTON)
	ns.Print(L.SLASH_HELP_MINIMAP)
	ns.Print(L.SLASH_HELP_CONFIG)
	ns.Print(L.SLASH_HELP_NEW)
	ns.Print(L.SLASH_HELP_EXPORT)
	ns.Print(L.SLASH_HELP_IMPORT)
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
	bar = function()
		ns.EmoteBar:Toggle()
	end,
	button = function()
		local settings = ns.db.settings
		settings.floatingButton = not settings.floatingButton
		ns.FloatingButton:Update()
		ns.Print(settings.floatingButton and L.FLOATING_BUTTON_SHOWN or L.FLOATING_BUTTON_HIDDEN)
	end,
	minimap = function()
		local settings = ns.db.settings
		settings.minimapButton = not settings.minimapButton
		ns.MinimapButton:Update()
		ns.Print(settings.minimapButton and L.MINIMAP_BUTTON_SHOWN or L.MINIMAP_BUTTON_HIDDEN)
	end,
	config = function()
		ns.Settings:Open()
	end,
	preview = function()
		ns.Preview:Toggle()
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
		local stoppedSequence = ns.Runner:Stop()
		local stoppedTest = ns.Diagnostics:Stop()
		if not stoppedSequence and not stoppedTest then
			ns.Print(L.NOTHING_TO_STOP)
		end
	end,
	new = function()
		ns.Editor:Open()
	end,
	export = function()
		ns.ShareDialog:Open("export")
	end,
	import = function()
		ns.ShareDialog:Open("import")
	end,
}

--- "/panto dance" or "/panto <custom emote name>": typing the command is a key press, so this runs
--- inside a hardware event.
local function PerformByName(text)
	if not ns.catalog then
		return false
	end
	local entry = ns.Custom.Lookup(ns.Runner:GetCustomList(), text) or ns.Catalog.Lookup(ns.catalog, text)
	if not entry then
		return false
	end
	ns.Runner:Perform(entry, { fromHardwareEvent = true })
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

-- Addon Compartment (declared in Pantomime.toc). The click gets (addonName, mouseButtonName).
function Pantomime_OnAddonCompartmentClick(_, mouseButton)
	if mouseButton == "RightButton" then
		ns.Settings:Open()
	else
		ns.Panel:Toggle()
	end
end

function Pantomime_OnAddonCompartmentEnter(_, button)
	GameTooltip:SetOwner(button, "ANCHOR_LEFT")
	GameTooltip_SetTitle(GameTooltip, L.ADDON_TITLE)
	Theme.AddTooltipHint(GameTooltip, L.COMPARTMENT_LEFT_CLICK)
	Theme.AddTooltipHint(GameTooltip, L.COMPARTMENT_RIGHT_CLICK)
	GameTooltip:Show()
end

function Pantomime_OnAddonCompartmentLeave()
	GameTooltip:Hide()
end
