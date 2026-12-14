-- Key binding labels and the single global entry point called by Bindings.xml.
-- Every handler runs synchronously inside the key press (a hardware event).
local _, ns = ...
local L = ns.L

local Bindings = {}
ns.Bindings = Bindings

Bindings.FAVORITE_COUNT = 10

-- The Keybindings settings page reads these globals for the section title and each binding's label.
local function SetGlobal(name, value)
	_G[name] = value
end

SetGlobal("BINDING_HEADER_PANTOMIME", L.ADDON_TITLE)
SetGlobal("BINDING_NAME_PANTOMIME_TOGGLE", L.BINDING_TOGGLE)
SetGlobal("BINDING_NAME_PANTOMIME_TOGGLE_CURSOR", L.BINDING_TOGGLE_CURSOR)
SetGlobal("BINDING_NAME_PANTOMIME_TOGGLE_BAR", L.BINDING_TOGGLE_BAR)
for index = 1, ns.Wheels.COUNT do
	SetGlobal("BINDING_NAME_PANTOMIME_WHEEL" .. index, L.BINDING_WHEEL:format(index))
end
for position = 1, Bindings.FAVORITE_COUNT do
	SetGlobal("BINDING_NAME_PANTOMIME_FAVORITE" .. position, L.BINDING_FAVORITE:format(position))
end

local function KeyText(action)
	local key = GetBindingKey(action)
	return key and GetBindingText(key) or nil
end

--- Display text of the key bound to favorite shortcut `position`, or nil.
function Bindings.GetFavoriteKeyText(position)
	if not position or position > Bindings.FAVORITE_COUNT then
		return nil
	end
	return KeyText("PANTOMIME_FAVORITE" .. position)
end

--- Display text of the key bound to wheel `index`, or nil.
function Bindings.GetWheelKeyText(index)
	return KeyText("PANTOMIME_WHEEL" .. index)
end

function Bindings.PerformFavorite(position)
	local key = ns.db.favorites[position]
	local entry = key and ns.Runner:Get(key)
	if not entry then
		ns.Print(L.FAVORITE_EMPTY:format(position))
		return
	end
	-- A key press: the mouse may be on a player, who gets the emote instead of the target.
	ns.Runner:Perform(entry, { fromHardwareEvent = true, aim = ns.Runner:MouseoverPlayer() })
end

--- Global entry point for Bindings.xml. `keystate` is "down" or "up" (only runOnUp bindings get "up").
function Pantomime_OnBinding(action, index, keystate)
	if not ns.db then
		return
	end
	if action == "TOGGLE" then
		ns.Panel:Toggle()
	elseif action == "TOGGLE_CURSOR" then
		ns.Panel:Toggle({ atCursor = true })
	elseif action == "TOGGLE_BAR" then
		ns.EmoteBar:Toggle()
	elseif action == "WHEEL" then
		if keystate == "up" then
			ns.Wheel:OnKeyUp(index)
		else
			ns.Wheel:OnKeyDown(index)
		end
	elseif action == "FAVORITE" then
		Bindings.PerformFavorite(index)
	end
end
