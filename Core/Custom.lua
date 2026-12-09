-- Custom emotes: the player's own roleplay emotes, step sequences and animation sequences.
-- PURE MODULE: no WoW API calls. Functions take the store (PantomimeDB.custom) and plain tables.
--
-- A custom emote is { id, name, icon, category, mode, steps, resetAfter } (icon: a glyph name or nil):
--   mode "single": runs steps[1] (a token emote and/or an /e line).
--   mode "steps":  each click or key press runs the next step; it starts over after resetAfter idle seconds.
--   mode "chain":  one press runs steps[1] (emote + text), then plays the following steps' EMOTES on a timer.
--                  Text after a pause is never sent: /e needs a hardware event outside instances.
-- A step is { token = "BOW" | nil, text = "/e line" | nil, variants = { "other /e line", ... } | nil,
--   altText = "line when there is no target" | nil, delay = seconds before this step (chain only) }.
-- With variants, each use sends one line picked at random from text + variants (never the same one twice
-- in a row); altText stands in for whichever line was picked when it needs a target and there is none.
-- Text tokens: %t target name, %n your name, %f your first name, %% a percent sign.
local _, ns = ...

local Custom = {}
ns.Custom = Custom

Custom.KEY_PREFIX = "custom:"
Custom.MODE = { SINGLE = "single", STEPS = "steps", CHAIN = "chain" }
Custom.MODES = { "single", "steps", "chain" }
Custom.MAX_STEPS = 10
Custom.MAX_ITEMS = 200
Custom.MAX_NAME = 32
Custom.MAX_TEXT = 255 -- chat message limit, in bytes
Custom.MAX_LINES = 5 -- /e lines per step: text plus up to 4 random variants
Custom.MIN_DELAY = 1
Custom.MAX_DELAY = 10
Custom.DEFAULT_DELAY = 2
Custom.MIN_RESET = 3
Custom.MAX_RESET = 60
Custom.DEFAULT_RESET = 10
Custom.DEFAULT_CATEGORY = "OTHER"

local VALID_MODE = { single = true, steps = true, chain = true }

-- Helpers ---------------------------------------------------------------------------------------------

local function Trim(text)
	return (tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

--- Collapses runs of whitespace (newlines included) to one space.
local function Squash(text)
	return Trim((tostring(text or ""):gsub("%s+", " ")))
end

--- Cuts `text` to at most `maxBytes` without splitting a UTF-8 character.
local function TruncateUtf8(text, maxBytes)
	if #text <= maxBytes then
		return text
	end
	local cut = maxBytes
	-- Bytes 0x80-0xBF continue a multi-byte character: back off to the start of that character.
	while cut > 0 do
		local nextByte = text:byte(cut + 1)
		if not nextByte or nextByte < 0x80 or nextByte > 0xBF then
			break
		end
		cut = cut - 1
	end
	return text:sub(1, cut)
end
Custom.TruncateUtf8 = TruncateUtf8

local function OptionalText(value, maxBytes)
	if type(value) ~= "string" then
		return nil
	end
	local text = TruncateUtf8(Squash(value), maxBytes)
	return text ~= "" and text or nil
end

local function Clamp(value, minValue, maxValue, default)
	value = tonumber(value)
	if not value or value ~= value then
		return default
	end
	return math.max(minValue, math.min(maxValue, value))
end

-- Keys ------------------------------------------------------------------------------------------------

--- Favorites, wheels and recents store "custom:<id>" for custom emotes and the token for game emotes.
function Custom.KeyFor(id)
	return Custom.KEY_PREFIX .. id
end

function Custom.IdFromKey(key)
	if type(key) ~= "string" or key:sub(1, #Custom.KEY_PREFIX) ~= Custom.KEY_PREFIX then
		return nil
	end
	local id = tonumber(key:sub(#Custom.KEY_PREFIX + 1))
	if id and id >= 1 and id == math.floor(id) then
		return id
	end
	return nil
end

function Custom.IsKey(key)
	return Custom.IdFromKey(key) ~= nil
end

-- Text ------------------------------------------------------------------------------------------------

--- Whether `text` uses %t (an escaped "%%t" does not count).
function Custom.UsesTarget(text)
	if type(text) ~= "string" then
		return false
	end
	return text:gsub("%%%%", ""):find("%%t") ~= nil
end

--- Drops every sentence that mentions %t. Sentences end with . ! or ? (plus following spaces).
function Custom.DropTargetSentences(text)
	local kept = {}
	local position = 1
	while position <= #text do
		local _, finish = text:find("[%.!%?]+%s*", position)
		local sentence = text:sub(position, finish or #text)
		if not Custom.UsesTarget(sentence) then
			kept[#kept + 1] = sentence
		end
		if not finish then
			break
		end
		position = finish + 1
	end
	return Squash(table.concat(kept))
end

local function FirstName(name)
	return (tostring(name or ""):match("^%S+")) or ""
end

--- Replaces %t, %n, %f and %%. ctx = { target = name|nil, player = name }. Unknown sequences stay as typed.
function Custom.Format(text, ctx)
	ctx = ctx or {}
	local values = {
		t = ctx.target or "",
		n = ctx.player or "",
		f = FirstName(ctx.player),
		["%"] = "%",
	}
	return (
		text:gsub("%%(.)", function(code)
			local value = values[code]
			if value == nil then
				return "%" .. code
			end
			return value
		end)
	)
end

--- The /e lines of a step in order: text first, then its variants. Empty for a step without text.
function Custom.TextLines(step)
	local lines = {}
	if type(step) ~= "table" or type(step.text) ~= "string" or step.text == "" then
		return lines
	end
	lines[1] = step.text
	if type(step.variants) == "table" then
		for _, line in ipairs(step.variants) do
			if type(line) == "string" and line ~= "" then
				lines[#lines + 1] = line
			end
		end
	end
	return lines
end

--- Picks which of `count` lines to send: at random, but never `last` again when there is another choice.
--- random(n) returns an integer in 1..n (math.random by default; tests pass their own).
function Custom.PickLine(count, last, random)
	random = random or math.random
	if count <= 1 then
		return 1
	end
	if type(last) ~= "number" or last < 1 or last > count then
		return random(count)
	end
	local pick = random(count - 1)
	if pick >= last then
		pick = pick + 1
	end
	return pick
end

--- Final /e line for a step, or nil when there is nothing to send. `line` picks one of Custom.TextLines
--- (default 1, the text itself).
--- Without a target, a line that uses %t is replaced by altText; with no altText, its %t sentences are dropped.
function Custom.ResolveText(step, ctx, line)
	ctx = ctx or {}
	local hasTarget = type(ctx.target) == "string" and ctx.target ~= ""
	local text = Custom.TextLines(step)[line or 1]
	if type(text) ~= "string" or text == "" then
		return nil
	end
	if not hasTarget and Custom.UsesTarget(text) then
		local altText = step.altText
		text = (type(altText) == "string" and altText ~= "") and altText or text
		if Custom.UsesTarget(text) then
			text = Custom.DropTargetSentences(text)
		end
	end
	text = TruncateUtf8(Squash(Custom.Format(text, ctx)), Custom.MAX_TEXT)
	return text ~= "" and text or nil
end

-- Validation ------------------------------------------------------------------------------------------

local function StepHasContent(step)
	return step.token ~= nil or step.text ~= nil
end

--- Cleans one step. opts.isToken(token) rejects tokens the client does not know.
local function NormalizeStep(raw, opts)
	if type(raw) ~= "table" then
		return nil
	end
	local step = {}
	if type(raw.token) == "string" and raw.token ~= "" then
		local token = raw.token:upper()
		if token:match("^[%w_]+$") and (not opts.isToken or opts.isToken(token)) then
			step.token = token
		end
	end
	-- Lines: text first, then the variants; empty ones are dropped and the rest close ranks.
	local lines = {}
	local function AddLine(value)
		local line = OptionalText(value, Custom.MAX_TEXT)
		if line and #lines < Custom.MAX_LINES then
			lines[#lines + 1] = line
		end
	end
	AddLine(raw.text)
	if type(raw.variants) == "table" then
		for _, value in ipairs(raw.variants) do
			AddLine(value)
		end
	end
	step.text = lines[1]
	if #lines > 1 then
		step.variants = {}
		for index = 2, #lines do
			step.variants[index - 1] = lines[index]
		end
	end
	step.altText = OptionalText(raw.altText, Custom.MAX_TEXT)
	if raw.delay ~= nil then
		step.delay = Clamp(raw.delay, Custom.MIN_DELAY, Custom.MAX_DELAY, Custom.DEFAULT_DELAY)
	end
	return step
end

--- Returns a clean copy of a custom emote definition (unknown fields dropped, limits applied) and a list of
--- blocking error codes: NAME_REQUIRED, NOTHING_TO_DO. Empty steps are removed.
--- opts.isToken(token) -> bool, opts.categories = set of valid category ids, opts.icons = set of glyph
--- names (all optional).
function Custom.Normalize(raw, opts)
	opts = opts or {}
	local errors = {}
	if type(raw) ~= "table" then
		return nil, { "NOTHING_TO_DO" }
	end
	local def = {
		id = tonumber(raw.id),
		name = TruncateUtf8(Squash(type(raw.name) == "string" and raw.name or ""), Custom.MAX_NAME),
		mode = VALID_MODE[raw.mode] and raw.mode or Custom.MODE.SINGLE,
		category = Custom.DEFAULT_CATEGORY,
		resetAfter = Clamp(raw.resetAfter, Custom.MIN_RESET, Custom.MAX_RESET, Custom.DEFAULT_RESET),
		steps = {},
	}
	if type(raw.category) == "string" and (not opts.categories or opts.categories[raw.category]) then
		def.category = raw.category
	end
	if type(raw.icon) == "string" and raw.icon:match("^%a+$") and (not opts.icons or opts.icons[raw.icon]) then
		def.icon = raw.icon
	end
	if def.name == "" then
		errors[#errors + 1] = "NAME_REQUIRED"
	end
	if type(raw.steps) == "table" then
		for _, rawStep in ipairs(raw.steps) do
			local step = NormalizeStep(rawStep, opts)
			if step and StepHasContent(step) and #def.steps < Custom.MAX_STEPS then
				def.steps[#def.steps + 1] = step
			end
		end
	end
	if def.mode == Custom.MODE.SINGLE then
		for i = #def.steps, 2, -1 do
			def.steps[i] = nil
		end
	end
	for index, step in ipairs(def.steps) do
		if def.mode == Custom.MODE.CHAIN and index > 1 then
			step.delay = step.delay or Custom.DEFAULT_DELAY
		else
			step.delay = nil
		end
	end
	if #def.steps == 0 then
		errors[#errors + 1] = "NOTHING_TO_DO"
	end
	return def, errors
end

--- Non-blocking problems shown in the editor: { step = index, code = ... }.
---   TEXT_AFTER_PAUSE: a chain step after the first has text, which is never sent.
---   NO_ALT_TEXT: the text uses %t and has no line for "no target", so its %t sentences are dropped then.
function Custom.Warnings(def)
	local warnings = {}
	for index, step in ipairs(def.steps or {}) do
		local lines = Custom.TextLines(step)
		local usesTarget = false
		for _, line in ipairs(lines) do
			usesTarget = usesTarget or Custom.UsesTarget(line)
		end
		if def.mode == Custom.MODE.CHAIN and index > 1 and (#lines > 0 or step.altText) then
			warnings[#warnings + 1] = { step = index, code = "TEXT_AFTER_PAUSE" }
		elseif usesTarget and not step.altText then
			warnings[#warnings + 1] = { step = index, code = "NO_ALT_TEXT" }
		end
	end
	return warnings
end

-- Store -----------------------------------------------------------------------------------------------

--- Returns PantomimeDB.custom, repairing it when it is missing or damaged.
function Custom.GetStore(db)
	local store = db.custom
	if type(store) ~= "table" then
		store = {}
		db.custom = store
	end
	if type(store.list) ~= "table" then
		store.list = {}
	end
	local maxId = 0
	for _, def in ipairs(store.list) do
		maxId = math.max(maxId, tonumber(def.id) or 0)
	end
	store.nextId = math.max(tonumber(store.nextId) or 1, maxId + 1)
	return store
end

function Custom.Get(store, id)
	for index, def in ipairs(store.list) do
		if def.id == id then
			return def, index
		end
	end
	return nil
end

--- Adds a (normalized) definition with a fresh id that is never reused. Returns it, or nil when full.
function Custom.Add(store, def)
	if #store.list >= Custom.MAX_ITEMS then
		return nil
	end
	def.id = store.nextId
	store.nextId = store.nextId + 1
	store.list[#store.list + 1] = def
	return def
end

--- Replaces the definition with id `id`, keeping its id and position. Returns true when found.
function Custom.Update(store, id, def)
	local _, index = Custom.Get(store, id)
	if not index then
		return false
	end
	def.id = id
	store.list[index] = def
	return true
end

function Custom.Remove(store, id)
	local _, index = Custom.Get(store, id)
	if not index then
		return false
	end
	table.remove(store.list, index)
	return true
end

local function DeepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value) do
		copy[k] = DeepCopy(v)
	end
	return copy
end

--- Copies definition `id` under a new id and name. Returns the copy or nil.
function Custom.Duplicate(store, id, name)
	local def = Custom.Get(store, id)
	if not def then
		return nil
	end
	local copy = DeepCopy(def)
	copy.name = TruncateUtf8(name or def.name, Custom.MAX_NAME)
	return Custom.Add(store, copy)
end

--- Removes "custom:<id>" from a list of keys (favorites, recents) and from every wheel slot.
function Custom.ForgetKey(db, charDB, key)
	local function Strip(list)
		if type(list) ~= "table" then
			return
		end
		for i = #list, 1, -1 do
			if list[i] == key then
				table.remove(list, i)
			end
		end
	end
	Strip(db.favorites)
	if charDB then
		Strip(charDB.recent)
		if type(charDB.usage) == "table" then
			charDB.usage[key] = nil
		end
	end
	for _, wheel in pairs(type(db.wheels) == "table" and db.wheels or {}) do
		if type(wheel) == "table" and type(wheel.slots) == "table" then
			for slot, slotKey in pairs(wheel.slots) do
				if slotKey == key then
					wheel.slots[slot] = nil
				end
			end
		end
	end
end

-- Display entries -------------------------------------------------------------------------------------

--- Builds the list entry the panel, wheels and shortcuts show for a definition.
--- catalog (optional) marks the entry animated/voice when one of its emotes is.
function Custom.BuildEntry(def, catalog)
	local entry = {
		kind = "custom",
		key = Custom.KeyFor(def.id),
		id = def.id,
		name = def.name,
		icon = def.icon, -- nil: the UI uses the category glyph
		category = def.category or Custom.DEFAULT_CATEGORY,
		mode = def.mode,
		stepCount = #def.steps,
		sequence = def.mode ~= Custom.MODE.SINGLE,
		def = def,
		aliases = {},
		animated = false,
		voice = false,
		sortKey = def.name:lower(),
	}
	local first = def.steps[1]
	entry.preview = first and (first.text or first.altText) or nil
	entry.lineCount = #Custom.TextLines(first) -- more than 1: the first step picks a random line
	if catalog then
		for _, step in ipairs(def.steps) do
			local emote = step.token and catalog.byToken[step.token]
			if emote then
				entry.animated = entry.animated or emote.animated == true
				entry.voice = entry.voice or emote.voice == true
			end
		end
	end
	return entry
end

--- All entries, alphabetical. Returns list, byKey.
function Custom.BuildEntries(store, catalog)
	local list, byKey = {}, {}
	for _, def in ipairs(store.list) do
		if type(def) == "table" and type(def.name) == "string" and type(def.steps) == "table" then
			local entry = Custom.BuildEntry(def, catalog)
			list[#list + 1] = entry
			byKey[entry.key] = entry
		end
	end
	table.sort(list, function(a, b)
		if a.sortKey ~= b.sortKey then
			return a.sortKey < b.sortKey
		end
		return a.id < b.id
	end)
	return list, byKey
end

--- Entries whose name contains `query` (case-insensitive, plain text); name prefixes first.
function Custom.Search(entries, query)
	local needle = Trim(query):lower():gsub("^/", "")
	local results = {}
	if needle == "" then
		return results
	end
	local prefix, inside = {}, {}
	for _, entry in ipairs(entries) do
		local position = entry.sortKey:find(needle, 1, true)
		if position == 1 then
			prefix[#prefix + 1] = entry
		elseif position then
			inside[#inside + 1] = entry
		end
	end
	for _, entry in ipairs(prefix) do
		results[#results + 1] = entry
	end
	for _, entry in ipairs(inside) do
		results[#results + 1] = entry
	end
	return results
end

--- Entry whose name equals `text` (case-insensitive), for "/panto <name>".
function Custom.Lookup(entries, text)
	local needle = Trim(text):lower()
	for _, entry in ipairs(entries) do
		if entry.sortKey == needle then
			return entry
		end
	end
	return nil
end
