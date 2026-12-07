-- Emote catalog, built from the client's own globals exactly like ChatFrameUtil.ImportEmoteTokensToHash:
-- for i = 1..MAXEMOTEINDEX, token = EMOTE<i>_TOKEN and localized commands EMOTE<i>_CMD<j> (j = 1, 2, ...).
-- PURE MODULE: no WoW API calls. Build() receives a table shaped like _G, so tests can pass fakes.
local _, ns = ...

local Catalog = {}
ns.Catalog = Catalog

-- Faction-only voice emotes. The other faction's token is dropped from the catalog.
local FACTION_TOKENS = {
	FORTHEALLIANCE = "Alliance",
	FORTHEHORDE = "Horde",
}
Catalog.FACTION_TOKENS = FACTION_TOKENS

-- Emotes that change the character's stance. Performed with suppressMoveError and skipped by "test all".
local POSTURE_TOKENS = {
	SIT = true,
	STAND = true,
	SLEEP = true,
	KNEEL = true,
	LAYDOWN = true,
	LEAN = true,
}
Catalog.POSTURE_TOKENS = POSTURE_TOKENS

-- Client placeholders that are not real emotes. UNUSED (EMOTE27 in Forever build 71139) has a command
-- but no meaning; it was the only uncategorized token reported by /panto debug.
local IGNORED_TOKENS = {
	UNUSED = true,
}
Catalog.IGNORED_TOKENS = IGNORED_TOKENS

Catalog.DEFAULT_CATEGORY = "OTHER"

local function ToSet(list)
	local set = {}
	if type(list) == "table" then
		for _, value in ipairs(list) do
			set[value] = true
		end
	end
	return set
end

local function StripSlash(command)
	return (command:gsub("^/", ""))
end

--- Lower-case search key for a command or query: no leading slash, trimmed.
local function NormalizeKey(text)
	text = tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	return StripSlash(text):lower()
end
Catalog.NormalizeKey = NormalizeKey

-- "/wave" -> "Wave". Only an ASCII first letter is capitalized (string.upper is not UTF-8 aware).
local function DisplayName(command)
	local name = StripSlash(command)
	local first = name:sub(1, 1)
	if first:match("^%l$") then
		name = first:upper() .. name:sub(2)
	end
	return name
end

local function CollectCommands(env, index)
	local commands = {}
	local j = 1
	local command = env["EMOTE" .. index .. "_CMD" .. j]
	while command ~= nil do
		if type(command) == "string" and command ~= "" then
			commands[#commands + 1] = command
		end
		j = j + 1
		command = env["EMOTE" .. index .. "_CMD" .. j]
	end
	return commands
end

local function NewEntry(token, opts, animated, voice)
	local extra = opts.flags and opts.flags[token] or {}
	local categories = opts.categories or {}
	return {
		kind = "emote",
		token = token,
		key = token, -- what favorites, wheels and recents store (custom emotes use "custom:<id>")
		name = nil, -- set from the first command
		command = nil,
		aliases = {},
		searchKeys = {},
		seenKeys = {},
		animated = animated[token] == true or extra.anim == true,
		voice = voice[token] == true or extra.voice == true,
		animID = extra.animID, -- AnimationData ID for the preview (Data/EmoteFlags.lua)
		loop = extra.loop == true,
		inData = opts.flags ~= nil and opts.flags[token] ~= nil,
		retailOnly = extra.retail == true,
		faction = FACTION_TOKENS[token],
		posture = POSTURE_TOKENS[token] == true,
		category = categories[token] or Catalog.DEFAULT_CATEGORY,
	}
end

local function AddCommand(catalog, entry, command)
	local key = NormalizeKey(command)
	if key == "" or entry.seenKeys[key] then
		return
	end
	entry.seenKeys[key] = true
	entry.searchKeys[#entry.searchKeys + 1] = key
	if not entry.command then
		entry.command = command
		entry.name = DisplayName(command)
		entry.sortKey = key
	else
		entry.aliases[#entry.aliases + 1] = command
	end
	if catalog.byCommand[key] == nil then
		catalog.byCommand[key] = entry.token
	end
	catalog.commandCount = catalog.commandCount + 1
end

--- Builds the catalog.
--- @param env table _G or a fake: EMOTE<i>_TOKEN, EMOTE<i>_CMD<j>, MAXEMOTEINDEX, EmoteList, TextEmoteSpeechList
--- @param opts table|nil faction = "Alliance"|"Horde"|nil, categories = token -> category,
---   flags = token -> { anim, voice, animID }
--- @return table catalog list, byToken, byCommand, tokensWithoutCommands, otherFaction, maxIndex,
---   tokenCount, commandCount
function Catalog.Build(env, opts)
	opts = opts or {}
	local maxIndex = tonumber(env.MAXEMOTEINDEX) or 0
	local animated = ToSet(env.EmoteList)
	local voice = ToSet(env.TextEmoteSpeechList)

	local catalog = {
		list = {},
		byToken = {},
		byCommand = {},
		tokensWithoutCommands = {},
		otherFaction = {},
		maxIndex = maxIndex,
		tokenCount = 0,
		commandCount = 0,
	}

	local withoutCommands = {}
	for i = 1, maxIndex do
		local token = env["EMOTE" .. i .. "_TOKEN"]
		if type(token) == "string" and token ~= "" and not IGNORED_TOKENS[token] then
			local tokenFaction = FACTION_TOKENS[token]
			local commands = CollectCommands(env, i)
			if tokenFaction and opts.faction and tokenFaction ~= opts.faction then
				catalog.otherFaction[token] = true
			elseif #commands == 0 then
				withoutCommands[token] = true
			else
				-- The same token can appear at several indices (e.g. INCOMING, FLEE): merge their commands.
				local entry = catalog.byToken[token]
				if not entry then
					entry = NewEntry(token, opts, animated, voice)
					catalog.byToken[token] = entry
					catalog.list[#catalog.list + 1] = entry
				end
				for _, command in ipairs(commands) do
					AddCommand(catalog, entry, command)
				end
			end
		end
	end

	for token in pairs(withoutCommands) do
		if not catalog.byToken[token] then
			catalog.tokensWithoutCommands[#catalog.tokensWithoutCommands + 1] = token
		end
	end
	table.sort(catalog.tokensWithoutCommands)

	for _, entry in ipairs(catalog.list) do
		entry.seenKeys = nil
		-- The English token is a last-resort search key, handy on non-English clients.
		entry.searchKeys[#entry.searchKeys + 1] = entry.token:lower()
		entry.tokenKeyIndex = #entry.searchKeys
	end

	table.sort(catalog.list, function(a, b)
		if a.sortKey ~= b.sortKey then
			return a.sortKey < b.sortKey
		end
		return a.token < b.token
	end)
	catalog.tokenCount = #catalog.list

	return catalog
end

--- Returns the entries matching `query` on name, aliases or token, best matches first:
--- exact name > name prefix > alias prefix > substring > token. Empty query -> empty list.
function Catalog.Search(catalog, query)
	local needle = NormalizeKey(query)
	local results = {}
	if needle == "" then
		return results
	end

	local ranked = {}
	for _, entry in ipairs(catalog.list) do
		local best
		for keyIndex, key in ipairs(entry.searchKeys) do
			local position = key:find(needle, 1, true)
			if position then
				local rank
				if keyIndex == entry.tokenKeyIndex then
					rank = (key == needle) and 4 or 6
				elseif key == needle then
					rank = keyIndex == 1 and 0 or 1
				elseif position == 1 then
					rank = keyIndex == 1 and 2 or 3
				else
					rank = 5
				end
				if not best or rank < best then
					best = rank
				end
			end
		end
		if best then
			ranked[#ranked + 1] = { entry = entry, rank = best }
		end
	end

	table.sort(ranked, function(a, b)
		if a.rank ~= b.rank then
			return a.rank < b.rank
		end
		return a.entry.sortKey < b.entry.sortKey
	end)

	for i, item in ipairs(ranked) do
		results[i] = item.entry
	end
	return results
end

--- Resolves a typed name ("dance", "/dance", an alias or the token "DANCE") to a catalog entry.
function Catalog.Lookup(catalog, text)
	local key = NormalizeKey(text)
	if key == "" then
		return nil
	end
	local token = catalog.byCommand[key]
	if token then
		return catalog.byToken[token]
	end
	return catalog.byToken[key:upper()]
end

--- Entries for a list of tokens (favorites, recents), skipping tokens the catalog does not have.
function Catalog.EntriesForTokens(catalog, tokens)
	local entries = {}
	for _, token in ipairs(tokens or {}) do
		local entry = catalog.byToken[token]
		if entry then
			entries[#entries + 1] = entry
		end
	end
	return entries
end

--- Entries matching a predicate, in catalog (alphabetical) order.
function Catalog.Filter(catalog, predicate)
	local entries = {}
	for _, entry in ipairs(catalog.list) do
		if predicate(entry) then
			entries[#entries + 1] = entry
		end
	end
	return entries
end
