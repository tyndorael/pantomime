-- Spanish (Latin America). Only override keys from enUS.lua; missing keys fall back to English.
if GetLocale() ~= "esMX" then
	return
end

local _, ns = ...
local L = ns.L -- luacheck: no unused

-- Translations arrive in Phase 5.
