local loader = require("helpers.loader")

describe("Data/Categories.lua", function()
	local ns, clientTokens

	before_each(function()
		ns = loader.Load({ "Locales/enUS.lua", "Data/Categories.lua" })
		clientTokens = {}
		for _, token in pairs(dofile("tests/fixtures/forever_tokens.lua")) do
			clientTokens[token] = true
		end
	end)

	it("only references tokens that exist in the Forever client", function()
		for category, tokens in pairs(ns.Data.CATEGORY_MEMBERS) do
			for _, token in ipairs(tokens) do
				assert(clientTokens[token], ("unknown token %s in %s"):format(token, category))
			end
		end
	end)

	it("puts every token in at most one category", function()
		local seen = {}
		for category, tokens in pairs(ns.Data.CATEGORY_MEMBERS) do
			for _, token in ipairs(tokens) do
				assert(not seen[token], ("%s is in both %s and %s"):format(token, tostring(seen[token]), category))
				seen[token] = category
			end
		end
	end)

	it("only uses categories from CATEGORY_ORDER", function()
		local ordered = {}
		for _, id in ipairs(ns.Data.CATEGORY_ORDER) do
			ordered[id] = true
		end
		for category in pairs(ns.Data.CATEGORY_MEMBERS) do
			assert(ordered[category], "category missing from CATEGORY_ORDER: " .. category)
		end
	end)

	it("has an enUS label for every category", function()
		for _, id in ipairs(ns.Data.CATEGORY_ORDER) do
			assert(rawget(ns.L, "CATEGORY_" .. id), "missing locale key CATEGORY_" .. id)
		end
	end)

	it("covers at least 150 tokens", function()
		local count = 0
		for _ in pairs(ns.Data.Categories) do
			count = count + 1
		end
		assert.is_true(count >= 150, "only " .. count .. " tokens categorized")
	end)
end)

local function ClientTokens()
	local tokens = {}
	for _, token in pairs(dofile("tests/fixtures/forever_tokens.lua")) do
		tokens[token] = true
	end
	return tokens
end

-- Tokens the catalog hides on purpose (Core/Catalog.lua); the game data has no row for them.
local HIDDEN = { UNUSED = true }

describe("Data/EmoteFlags.lua", function()
	local ns, clientTokens

	before_each(function()
		ns = loader.Load({ "Data/EmoteFlags.lua" })
		clientTokens = ClientTokens()
	end)

	it("names its source build", function()
		local source = ns.Data.EMOTE_FLAGS_SOURCE
		assert.are.equal("wowf", source.product)
		assert(source.build:match("^%d+%.%d+%.%d+%.%d+$"), "bad build " .. tostring(source.build))
	end)

	it("only has well-formed entries", function()
		for token, flags in pairs(ns.Data.EmoteFlags) do
			assert(token:match("^[%u%d_]+$"), "bad token " .. token)
			if flags.animID ~= nil then
				assert(type(flags.animID) == "number" and flags.animID > 0, "bad animID for " .. token)
				assert(flags.anim == true, token .. " has an animID but no anim flag")
			end
			if flags.stance ~= nil then
				assert(type(flags.stance) == "number", "bad stance for " .. token)
			end
		end
	end)

	it("knows every token of the Forever client", function()
		local missing = {}
		for token in pairs(clientTokens) do
			if not ns.Data.EmoteFlags[token] and not HIDDEN[token] then
				missing[#missing + 1] = token
			end
		end
		table.sort(missing)
		assert(#missing == 0, "no data for: " .. table.concat(missing, ", "))
	end)

	it("has the animations Pantomime relies on", function()
		local flags = ns.Data.EmoteFlags
		assert.is_true(flags.WAVE.anim)
		assert.is_true(flags.DANCE.loop)
		assert.are.equal("number", type(flags.SIT.stance))
	end)
end)

describe("Data/Icons.lua", function()
	local ns, clientTokens

	before_each(function()
		ns = loader.Load({ "Locales/enUS.lua", "Data/Categories.lua", "Data/Icons.lua" })
		clientTokens = ClientTokens()
	end)

	it("lists every glyph it uses in ICON_ORDER", function()
		local ordered = {}
		for _, name in ipairs(ns.Data.ICON_ORDER) do
			assert(not ordered[name], "duplicated glyph " .. name)
			ordered[name] = true
		end
		for category, name in pairs(ns.Data.CATEGORY_ICONS) do
			assert(ordered[name], ("glyph %s of %s is not in ICON_ORDER"):format(name, category))
		end
	end)

	it("has a texture file and a label for every glyph", function()
		for _, name in ipairs(ns.Data.ICON_ORDER) do
			local file = io.open("Media/Textures/Glyph" .. name .. ".tga", "rb")
			assert(file, "missing Media/Textures/Glyph" .. name .. ".tga")
			file:close()
			assert(rawget(ns.L, "ICON_" .. name:upper()), "missing locale key ICON_" .. name:upper())
		end
	end)

	it("gives every category a glyph", function()
		for _, category in ipairs(ns.Data.CATEGORY_ORDER) do
			assert(ns.Data.CATEGORY_ICONS[category], "no glyph for " .. category)
		end
	end)

	it("draws a different glyph for every emote of the Forever client", function()
		local owner = {}
		for token in pairs(clientTokens) do
			local category = ns.Data.Categories[token]
			if category then
				local path = "Media/Textures/Glyph" .. ns.Data.IconFor(token, category) .. ".tga"
				local file = io.open(path, "rb")
				assert(file, "missing " .. path)
				local pixels = file:read("*a")
				file:close()
				assert(not owner[pixels], ("%s and %s have the same glyph"):format(token, tostring(owner[pixels])))
				owner[pixels] = token
			end
		end
	end)

	it("falls back from token to category to OTHER", function()
		assert.are.equal("_DANCE", ns.Data.IconFor("DANCE", "FUN"))
		assert.are.equal("Laugh", ns.Data.IconFor("NEWTOKEN", "FUN"))
		assert.are.equal("Bubble", ns.Data.IconFor(nil, nil))
	end)
end)
