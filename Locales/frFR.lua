-- French. Only override keys from enUS.lua; missing keys fall back to English.
if GetLocale() ~= "frFR" then
	return
end

local _, ns = ...
local L = ns.L -- luacheck: no unused

-- Translations arrive in Phase 5.
