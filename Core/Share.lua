-- Export and import of custom emotes, favorites and wheels as readable JSON (easy to paste in Discord).
-- PURE MODULE: no WoW API calls. Imported text is parsed as data by a small strict JSON reader and validated
-- field by field; it is never run as code.
local _, ns = ...

local Custom = ns.Custom

local Share = {}
ns.Share = Share

Share.FORMAT = 1
Share.MAX_TEXT = 100000 -- bytes accepted by the import box
Share.MAX_DEPTH = 8
Share.MAX_FAVORITES = 50
Share.WHEEL_COUNT = 4

-- JSON writer ---------------------------------------------------------------------------------------------

local ESCAPES = {
	['"'] = '\\"',
	["\\"] = "\\\\",
	["\b"] = "\\b",
	["\f"] = "\\f",
	["\n"] = "\\n",
	["\r"] = "\\r",
	["\t"] = "\\t",
}

local function EncodeString(text)
	return '"'
		.. text:gsub('[%c"\\]', function(char)
			return ESCAPES[char] or string.format("\\u%04x", char:byte())
		end)
		.. '"'
end

local function IsArray(t)
	local count = 0
	for _ in pairs(t) do
		count = count + 1
	end
	return count == #t
end

local Encode
local function EncodeValue(value, indent, out)
	local kind = type(value)
	if kind == "string" then
		out[#out + 1] = EncodeString(value)
	elseif kind == "number" then
		out[#out + 1] = value == math.floor(value) and string.format("%d", value) or tostring(value)
	elseif kind == "boolean" then
		out[#out + 1] = tostring(value)
	elseif kind == "table" then
		Encode(value, indent, out)
	else
		out[#out + 1] = "null"
	end
end

--- Arrays of plain values stay on one line; objects get one key per line, keys sorted.
function Encode(t, indent, out)
	local inner = indent .. "  "
	if IsArray(t) then
		local simple = true
		for _, v in ipairs(t) do
			if type(v) == "table" then
				simple = false
			end
		end
		if #t == 0 then
			out[#out + 1] = "[]"
		elseif simple then
			out[#out + 1] = "["
			for i, v in ipairs(t) do
				EncodeValue(v, inner, out)
				if i < #t then
					out[#out + 1] = ", "
				end
			end
			out[#out + 1] = "]"
		else
			out[#out + 1] = "[\n"
			for i, v in ipairs(t) do
				out[#out + 1] = inner
				EncodeValue(v, inner, out)
				out[#out + 1] = i < #t and ",\n" or "\n"
			end
			out[#out + 1] = indent .. "]"
		end
		return
	end
	local keys = {}
	for k in pairs(t) do
		keys[#keys + 1] = tostring(k)
	end
	table.sort(keys)
	out[#out + 1] = "{\n"
	for i, k in ipairs(keys) do
		local v = t[k]
		if v == nil then
			v = t[tonumber(k)]
		end
		out[#out + 1] = inner .. EncodeString(k) .. ": "
		EncodeValue(v, inner, out)
		out[#out + 1] = i < #keys and ",\n" or "\n"
	end
	out[#out + 1] = indent .. "}"
end

function Share.EncodeJSON(value)
	local out = {}
	EncodeValue(value, "", out)
	return table.concat(out)
end

-- JSON reader ---------------------------------------------------------------------------------------------

local function Utf8(code)
	if code < 0x80 then
		return string.char(code)
	elseif code < 0x800 then
		return string.char(0xC0 + math.floor(code / 0x40), 0x80 + code % 0x40)
	end
	return string.char(0xE0 + math.floor(code / 0x1000), 0x80 + math.floor(code / 0x40) % 0x40, 0x80 + code % 0x40)
end

local UNESCAPE = { ['"'] = '"', ["\\"] = "\\", ["/"] = "/", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }

--- Strict JSON parser. Returns value, or nil and an error message. Never runs code.
function Share.DecodeJSON(text)
	local position = 1

	local function Fail(message)
		error({ jsonError = message .. " at character " .. position }, 0)
	end

	local function SkipSpace()
		position = text:find("[^ \t\r\n]", position) or #text + 1
	end

	local ParseValue

	local function ParseString()
		position = position + 1 -- opening quote
		local parts = {}
		while true do
			local char = text:sub(position, position)
			if char == "" then
				Fail("unterminated string")
			elseif char == '"' then
				position = position + 1
				return table.concat(parts)
			elseif char == "\\" then
				local code = text:sub(position + 1, position + 1)
				if code == "u" then
					local hex = text:sub(position + 2, position + 5)
					if not hex:match("^%x%x%x%x$") then
						Fail("bad unicode escape")
					end
					parts[#parts + 1] = Utf8(tonumber(hex, 16))
					position = position + 6
				elseif UNESCAPE[code] then
					parts[#parts + 1] = UNESCAPE[code]
					position = position + 2
				else
					Fail("bad escape")
				end
			elseif char:byte() < 32 then
				Fail("control character in string")
			else
				local finish = text:find('["\\%c]', position) or #text + 1
				parts[#parts + 1] = text:sub(position, finish - 1)
				position = finish
			end
		end
	end

	local function ParseNumber()
		local number = text:match("^-?%d+%.?%d*[eE]?[-+]?%d*", position)
		local value = number and tonumber(number)
		if not value then
			Fail("bad number")
		end
		position = position + #number
		return value
	end

	local function ParseLiteral(word, value)
		if text:sub(position, position + #word - 1) ~= word then
			Fail("unexpected character")
		end
		position = position + #word
		return value
	end

	local function ParseArray(depth)
		position = position + 1
		local result = {}
		local count = 0
		SkipSpace()
		if text:sub(position, position) == "]" then
			position = position + 1
			return result
		end
		while true do
			count = count + 1
			result[count] = ParseValue(depth + 1)
			SkipSpace()
			local char = text:sub(position, position)
			position = position + 1
			if char == "]" then
				return result
			elseif char ~= "," then
				Fail("expected , or ]")
			end
		end
	end

	local function ParseObject(depth)
		position = position + 1
		local result = {}
		SkipSpace()
		if text:sub(position, position) == "}" then
			position = position + 1
			return result
		end
		while true do
			SkipSpace()
			if text:sub(position, position) ~= '"' then
				Fail("expected a key")
			end
			local key = ParseString()
			SkipSpace()
			if text:sub(position, position) ~= ":" then
				Fail("expected :")
			end
			position = position + 1
			result[key] = ParseValue(depth + 1)
			SkipSpace()
			local char = text:sub(position, position)
			position = position + 1
			if char == "}" then
				return result
			elseif char ~= "," then
				Fail("expected , or }")
			end
		end
	end

	function ParseValue(depth)
		if depth > Share.MAX_DEPTH then
			Fail("too deeply nested")
		end
		SkipSpace()
		local char = text:sub(position, position)
		if char == "{" then
			return ParseObject(depth)
		elseif char == "[" then
			return ParseArray(depth)
		elseif char == '"' then
			return ParseString()
		elseif char == "t" then
			return ParseLiteral("true", true)
		elseif char == "f" then
			return ParseLiteral("false", false)
		elseif char == "n" then
			return ParseLiteral("null", nil)
		elseif char:match("[-%d]") then
			return ParseNumber()
		end
		Fail("unexpected character")
	end

	if type(text) ~= "string" then
		return nil, "not text"
	end
	local ok, result = pcall(function()
		local value = ParseValue(0)
		SkipSpace()
		if position <= #text then
			Fail("unexpected text after the data")
		end
		return value
	end)
	if ok then
		return result
	end
	if type(result) == "table" and result.jsonError then
		return nil, result.jsonError
	end
	return nil, tostring(result)
end

-- Export --------------------------------------------------------------------------------------------------

--- Builds the export text. parts = { custom = bool, favorites = bool, wheels = bool }.
function Share.Export(db, parts)
	local payload = { pantomime = Share.FORMAT }
	if parts.custom then
		payload.custom = {}
		for _, def in ipairs(Custom.GetStore(db).list) do
			payload.custom[#payload.custom + 1] = def
		end
	end
	if parts.favorites then
		payload.favorites = {}
		for i, key in ipairs(db.favorites or {}) do
			payload.favorites[i] = key
		end
	end
	if parts.wheels then
		payload.wheels = {}
		for index = 1, Share.WHEEL_COUNT do
			local wheel = type(db.wheels) == "table" and db.wheels[index]
			local entry = { size = 0, slots = {} }
			if type(wheel) == "table" then
				entry.size = tonumber(wheel.size) or 0
				-- Empty slots are "" so the array keeps its positions.
				for slot = 1, entry.size do
					local key = type(wheel.slots) == "table" and wheel.slots[slot]
					entry.slots[slot] = type(key) == "string" and key or ""
				end
			end
			payload.wheels[index] = entry
		end
	end
	return Share.EncodeJSON(payload)
end

-- Import --------------------------------------------------------------------------------------------------

--- Validates a key from imported favorites or wheels: a known token or a custom key from the same text.
local function CleanKey(value, opts, customIds)
	if type(value) ~= "string" or value == "" then
		return nil
	end
	local customId = Custom.IdFromKey(value)
	if customId then
		return customIds[customId] and value or nil
	end
	local token = value:upper()
	if not token:match("^[%w_]+$") or (opts.isToken and not opts.isToken(token)) then
		return nil
	end
	return token
end

--- Parses and validates an export text. Returns a clean payload or nil plus an error code:
--- TOO_LONG, NOT_JSON, NOT_PANTOMIME, NEWER_FORMAT, EMPTY.
--- payload = { custom = { defs }, favorites = { keys } | nil, wheels = { [i] = { size, slots } } | nil,
---   skipped = number of entries that did not pass validation }.
--- opts.isToken(token), opts.categories, opts.wheelSizes (set of allowed sizes).
function Share.Parse(text, opts)
	opts = opts or {}
	if type(text) ~= "string" then
		return nil, "NOT_JSON"
	end
	if #text > Share.MAX_TEXT then
		return nil, "TOO_LONG"
	end
	local data = Share.DecodeJSON(text)
	if type(data) ~= "table" then
		return nil, "NOT_JSON"
	end
	local format = tonumber(data.pantomime)
	if not format then
		return nil, "NOT_PANTOMIME"
	end
	if format > Share.FORMAT then
		return nil, "NEWER_FORMAT"
	end

	local payload = { skipped = 0 }
	local customIds = {}
	if type(data.custom) == "table" then
		payload.custom = {}
		for _, raw in ipairs(data.custom) do
			local def, errors = Custom.Normalize(raw, opts)
			if def and #errors == 0 and #payload.custom < Custom.MAX_ITEMS then
				payload.custom[#payload.custom + 1] = def
				if def.id then
					customIds[def.id] = true
				end
			else
				payload.skipped = payload.skipped + 1
			end
		end
	end

	if type(data.favorites) == "table" then
		payload.favorites = {}
		local seen = {}
		for _, value in ipairs(data.favorites) do
			local key = CleanKey(value, opts, customIds)
			if key and not seen[key] and #payload.favorites < Share.MAX_FAVORITES then
				seen[key] = true
				payload.favorites[#payload.favorites + 1] = key
			elseif value ~= "" then
				payload.skipped = payload.skipped + 1
			end
		end
	end

	if type(data.wheels) == "table" then
		payload.wheels = {}
		for index = 1, Share.WHEEL_COUNT do
			local raw = data.wheels[index]
			local size = type(raw) == "table" and tonumber(raw.size)
			if size and size > 0 then
				if opts.wheelSizes and not opts.wheelSizes[size] then
					size = nil
					payload.skipped = payload.skipped + 1
				end
			else
				size = nil
			end
			if size then
				local wheel = { size = size, slots = {} }
				local slots = type(raw.slots) == "table" and raw.slots or {}
				for slot = 1, size do
					local key = CleanKey(slots[slot], opts, customIds)
					if key then
						wheel.slots[slot] = key
					elseif slots[slot] ~= nil and slots[slot] ~= "" then
						payload.skipped = payload.skipped + 1
					end
				end
				payload.wheels[index] = wheel
			end
		end
	end

	if not payload.custom and not payload.favorites and not payload.wheels then
		return nil, "EMPTY"
	end
	return payload
end

local function RemapKey(key, idMap)
	local customId = Custom.IdFromKey(key)
	if customId then
		local newId = idMap[customId]
		return newId and Custom.KeyFor(newId) or nil
	end
	return key
end

--- Applies a parsed payload. Custom emotes are always ADDED (with new ids); favorites and wheels found in
--- the payload REPLACE the current ones. parts = { custom, favorites, wheels } chooses what to apply.
--- Returns { custom = added, favorites = count, wheels = count }.
function Share.Apply(db, payload, parts)
	local summary = { custom = 0, favorites = 0, wheels = 0 }
	local idMap = {}
	if parts.custom and payload.custom then
		local store = Custom.GetStore(db)
		for _, def in ipairs(payload.custom) do
			local oldId = def.id
			local copy = {}
			for k, v in pairs(def) do
				copy[k] = v
			end
			local added = Custom.Add(store, copy)
			if not added then
				break
			end
			if oldId then
				idMap[oldId] = added.id
			end
			summary.custom = summary.custom + 1
		end
	end

	if parts.favorites and payload.favorites then
		local favorites = {}
		for _, key in ipairs(payload.favorites) do
			local mapped = RemapKey(key, idMap)
			if mapped then
				favorites[#favorites + 1] = mapped
			end
		end
		db.favorites = favorites
		summary.favorites = #favorites
	end

	if parts.wheels and payload.wheels then
		db.wheels = type(db.wheels) == "table" and db.wheels or {}
		for index, wheel in pairs(payload.wheels) do
			local slots = {}
			for slot, key in pairs(wheel.slots) do
				slots[slot] = RemapKey(key, idMap)
			end
			db.wheels[index] = { size = wheel.size, slots = slots }
			summary.wheels = summary.wheels + 1
		end
	end
	return summary
end
