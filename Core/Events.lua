-- Central event dispatcher and addon lifecycle.
-- Game events are registered on one hidden frame. Internal messages (names starting with "PANTOMIME_")
-- go through the same API but are never registered with the client.
local addonName, ns = ...

local Events = {}
ns.Events = Events

local INTERNAL_PREFIX = "PANTOMIME_"

local frame = CreateFrame("Frame")
local callbacks = {} -- event -> array of functions

local function IsInternal(event)
	return event:sub(1, #INTERNAL_PREFIX) == INTERNAL_PREFIX
end

local function Dispatch(event, ...)
	local list = callbacks[event]
	if not list then
		return
	end
	-- Iterate over a snapshot so callbacks can unregister themselves safely.
	local snapshot = { unpack(list) }
	for i = 1, #snapshot do
		snapshot[i](...)
	end
end

--- Subscribes `callback(...)` to a game event or an internal "PANTOMIME_*" message.
function Events:On(event, callback)
	local list = callbacks[event]
	if not list then
		list = {}
		callbacks[event] = list
		if not IsInternal(event) then
			frame:RegisterEvent(event)
		end
	end
	list[#list + 1] = callback
end

--- Removes a callback previously added with Events:On.
function Events:Off(event, callback)
	local list = callbacks[event]
	if not list then
		return
	end
	for i = #list, 1, -1 do
		if list[i] == callback then
			table.remove(list, i)
		end
	end
	if #list == 0 then
		callbacks[event] = nil
		if not IsInternal(event) then
			frame:UnregisterEvent(event)
		end
	end
end

--- Sends an internal message to its subscribers (synchronously).
function Events:Fire(message, ...)
	assert(IsInternal(message), "internal messages must start with " .. INTERNAL_PREFIX)
	Dispatch(message, ...)
end

frame:SetScript("OnEvent", function(_, event, ...)
	Dispatch(event, ...)
end)

-- Lifecycle -----------------------------------------------------------------------------------------

local function OnAddonLoaded(loadedName)
	if loadedName ~= addonName then
		return
	end
	Events:Off("ADDON_LOADED", OnAddonLoaded)
	ns.InitDatabases()
	Events:Fire("PANTOMIME_DB_READY")
end
Events:On("ADDON_LOADED", OnAddonLoaded)

local function OnPlayerLogin()
	Events:Off("PLAYER_LOGIN", OnPlayerLogin)
	-- The catalog is built once per session from the client's own emote globals.
	ns.catalog = ns.Catalog.Build(_G, {
		faction = UnitFactionGroup("player"),
		categories = ns.Data.Categories,
		flags = ns.Data.EmoteFlags,
	})
	Events:Fire("PANTOMIME_READY")
end
Events:On("PLAYER_LOGIN", OnPlayerLogin)
