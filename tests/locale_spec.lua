local loader = require("helpers.loader")

local SOURCE_DIRS = { "Core", "UI", "Data" }
local LOCALES = { "esES", "esMX", "ptBR", "deDE", "frFR", "ruRU" }
-- Strings that read the same in every language (a name, a pure format).
local SAME_EVERYWHERE = { ADDON_TITLE = true, TOAST_PLAYING = true }

-- Lists the .lua files of a folder through the TOC, so the test needs no filesystem library.
local function AddonFiles()
	local files = {}
	for line in io.lines("Pantomime.toc") do
		local path = line:match("^([%w_\\/]+%.lua)%s*$")
		if path then
			path = path:gsub("\\", "/")
			for _, dir in ipairs(SOURCE_DIRS) do
				if path:sub(1, #dir + 1) == dir .. "/" then
					files[#files + 1] = path
				end
			end
		end
	end
	return files
end

local function ReadFile(path)
	local file = assert(io.open(path, "rb"))
	local text = file:read("*a")
	file:close()
	return text
end

--- Format specifiers in order ("%s", "%d", "%.1f"...), ignoring "%%".
local function Specifiers(text)
	local list = {}
	for spec in text:gsub("%%%%", ""):gmatch("%%[%-%d%.]*[sdfxi]") do
		list[#list + 1] = spec
	end
	return table.concat(list, " ")
end

--- Loads enUS, then one locale file with GetLocale() faked, and returns the keys that file set.
local function LoadLocale(locale)
	local ns = loader.Load({ "Locales/enUS.lua" })
	local base = {}
	for key, value in pairs(ns.L) do
		base[key] = value
	end
	local overrides = {}
	local L = setmetatable({}, {
		__index = ns.L,
		__newindex = function(_, key, value)
			overrides[key] = value
		end,
	})
	ns.L = L
	_G.GetLocale = function()
		return locale
	end
	loader.Load({ "Locales/" .. locale .. ".lua" }, ns)
	_G.GetLocale = nil
	return base, overrides
end

describe("Locales", function()
	it("has an enUS string for every L.KEY the addon uses", function()
		local ns = loader.Load({ "Locales/enUS.lua" })
		local missing = {}
		for _, path in ipairs(AddonFiles()) do
			local text = ReadFile(path)
			for key in text:gmatch("L%.([%u%d_]+)") do
				if rawget(ns.L, key) == nil then
					missing[#missing + 1] = path .. ": " .. key
				end
			end
			for key in text:gmatch('L%["([%u%d_]+)"%]') do
				if rawget(ns.L, key) == nil then
					missing[#missing + 1] = path .. ": " .. key
				end
			end
		end
		assert(#missing == 0, "missing enUS strings:\n" .. table.concat(missing, "\n"))
	end)

	for _, locale in ipairs(LOCALES) do
		it(locale .. " only translates existing keys and keeps their format specifiers", function()
			local base, overrides = LoadLocale(locale)
			for key, value in pairs(overrides) do
				assert(base[key] ~= nil, locale .. " has a key enUS does not: " .. key)
				assert(type(value) == "string", locale .. "." .. key .. " is not a string")
				assert(
					Specifiers(value) == Specifiers(base[key]),
					("%s.%s: specifiers %q differ from enUS %q"):format(
						locale,
						key,
						Specifiers(value),
						Specifiers(base[key])
					)
				)
			end
		end)

		it(locale .. " translates every enUS string", function()
			local base, overrides = LoadLocale(locale)
			local missing = {}
			for key in pairs(base) do
				if overrides[key] == nil and not SAME_EVERYWHERE[key] then
					missing[#missing + 1] = key
				end
			end
			table.sort(missing)
			assert(#missing == 0, locale .. " is missing: " .. table.concat(missing, ", "))
		end)
	end
end)
