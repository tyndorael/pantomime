local loader = require("helpers.loader")

-- Fake client globals: aliases, a gap in the numbering, a token without commands,
-- a duplicated token, both faction emotes and an index beyond MAXEMOTEINDEX.
local function FakeEnv()
	return {
		MAXEMOTEINDEX = 9,
		EmoteList = { "WAVE", "DANCE", "SIT" },
		TextEmoteSpeechList = { "CHEER", "FORTHEALLIANCE" },

		EMOTE1_TOKEN = "WAVE",
		EMOTE1_CMD1 = "/wave",
		EMOTE1_CMD2 = "/hi5",
		-- EMOTE2 missing (gap)
		EMOTE3_TOKEN = "DANCE",
		EMOTE3_CMD1 = "/dance",
		EMOTE4_TOKEN = "NOCOMMANDS", -- no commands
		EMOTE5_TOKEN = "WAVE", -- duplicate token at a second index
		EMOTE5_CMD1 = "/wavey",
		EMOTE5_CMD2 = "/WAVE", -- same command, different case
		EMOTE6_TOKEN = "FORTHEALLIANCE",
		EMOTE6_CMD1 = "/forthealliance",
		EMOTE7_TOKEN = "FORTHEHORDE",
		EMOTE7_CMD1 = "/forthehorde",
		EMOTE8_TOKEN = "CHEER",
		EMOTE8_CMD1 = "/cheer",
		EMOTE8_CMD2 = "/woot",
		EMOTE9_TOKEN = "SIT",
		EMOTE9_CMD1 = "/sit",
		EMOTE10_TOKEN = "BEYOND", -- index > MAXEMOTEINDEX: ignored
		EMOTE10_CMD1 = "/beyond",
	}
end

describe("Core/Catalog.lua", function()
	local Catalog

	before_each(function()
		Catalog = loader.Load({ "Core/Catalog.lua" }).Catalog
	end)

	describe("Build", function()
		it("groups commands by token: first command is the name, the rest are aliases", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			local wave = catalog.byToken.WAVE
			assert.are.equal("Wave", wave.name)
			assert.are.equal("/wave", wave.command)
			assert.are.same({ "/hi5", "/wavey" }, wave.aliases)
		end)

		it("survives gaps in the numbering and ignores indices beyond MAXEMOTEINDEX", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			assert.is_not_nil(catalog.byToken.DANCE)
			assert.is_nil(catalog.byToken.BEYOND)
			assert.are.equal(9, catalog.maxIndex)
		end)

		it("lists tokens without commands and keeps them out of the list", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			assert.is_nil(catalog.byToken.NOCOMMANDS)
			assert.are.same({ "NOCOMMANDS" }, catalog.tokensWithoutCommands)
		end)

		it("skips client placeholder tokens even when they have commands", function()
			local env = FakeEnv()
			env.EMOTE2_TOKEN = "UNUSED"
			env.EMOTE2_CMD1 = "/unused"
			local catalog = Catalog.Build(env, { faction = "Alliance" })
			assert.is_nil(catalog.byToken.UNUSED)
			assert.is_nil(catalog.byCommand.unused)
			assert.are.equal(5, catalog.tokenCount)
			assert.are.same({ "NOCOMMANDS" }, catalog.tokensWithoutCommands)
		end)

		it("keeps only the player's faction emote", function()
			local alliance = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			assert.is_not_nil(alliance.byToken.FORTHEALLIANCE)
			assert.is_nil(alliance.byToken.FORTHEHORDE)
			assert.is_true(alliance.otherFaction.FORTHEHORDE)
			assert.are.equal("Alliance", alliance.byToken.FORTHEALLIANCE.faction)

			local horde = Catalog.Build(FakeEnv(), { faction = "Horde" })
			assert.is_nil(horde.byToken.FORTHEALLIANCE)
			assert.is_not_nil(horde.byToken.FORTHEHORDE)
		end)

		it("keeps both faction emotes when the faction is unknown", function()
			local catalog = Catalog.Build(FakeEnv())
			assert.is_not_nil(catalog.byToken.FORTHEALLIANCE)
			assert.is_not_nil(catalog.byToken.FORTHEHORDE)
		end)

		it("sorts the list alphabetically by name", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			local names = {}
			for i, entry in ipairs(catalog.list) do
				names[i] = entry.name
			end
			assert.are.same({ "Cheer", "Dance", "Forthealliance", "Sit", "Wave" }, names)
			assert.are.equal(5, catalog.tokenCount)
		end)

		it("counts unique commands", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			-- wave, hi5, wavey, dance, forthealliance, cheer, woot, sit
			assert.are.equal(8, catalog.commandCount)
		end)

		it("sets animated/voice/posture flags from the client lists and extra data", function()
			local catalog = Catalog.Build(FakeEnv(), {
				faction = "Alliance",
				flags = { DANCE = { voice = true, animID = 69 }, FORTHEALLIANCE = { voice = true, retail = true } },
			})
			assert.is_true(catalog.byToken.WAVE.animated)
			assert.is_false(catalog.byToken.WAVE.voice)
			assert.is_true(catalog.byToken.CHEER.voice)
			assert.is_true(catalog.byToken.DANCE.voice)
			assert.are.equal(69, catalog.byToken.DANCE.animID)
			assert.is_true(catalog.byToken.SIT.posture)
			assert.is_false(catalog.byToken.WAVE.posture)
			assert.is_true(catalog.byToken.FORTHEALLIANCE.retailOnly) -- missing from Forever: hidden in the lists
			assert.is_false(catalog.byToken.DANCE.retailOnly)
		end)

		it("assigns categories with OTHER as fallback", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance", categories = { WAVE = "GREETINGS" } })
			assert.are.equal("GREETINGS", catalog.byToken.WAVE.category)
			assert.are.equal("OTHER", catalog.byToken.DANCE.category)
		end)

		it("handles an empty environment", function()
			local catalog = Catalog.Build({})
			assert.are.equal(0, catalog.tokenCount)
			assert.are.same({}, catalog.list)
		end)
	end)

	describe("Search", function()
		local catalog
		before_each(function()
			catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
		end)

		local function Tokens(entries)
			local tokens = {}
			for i, entry in ipairs(entries) do
				tokens[i] = entry.token
			end
			return tokens
		end

		it("returns nothing for an empty query", function()
			assert.are.same({}, Catalog.Search(catalog, "   "))
		end)

		it("matches names and aliases, case-insensitive, with or without slash", function()
			assert.are.same({ "CHEER" }, Tokens(Catalog.Search(catalog, "/WOOT")))
			assert.are.same({ "WAVE" }, Tokens(Catalog.Search(catalog, "hi5")))
		end)

		it("ranks name prefixes before substrings", function()
			-- "a" is a prefix of nothing; "da" prefixes dance; "an" is a substring of dance and forthealliance
			assert.are.same({ "DANCE" }, Tokens(Catalog.Search(catalog, "da")))
			assert.are.same({ "DANCE", "FORTHEALLIANCE" }, Tokens(Catalog.Search(catalog, "an")))
		end)

		it("puts an exact name first", function()
			local results = Tokens(Catalog.Search(catalog, "wave"))
			assert.are.equal("WAVE", results[1])
		end)

		it("falls back to the English token", function()
			catalog = Catalog.Build({ MAXEMOTEINDEX = 1, EMOTE1_TOKEN = "DANCE", EMOTE1_CMD1 = "/bailar" })
			assert.are.same({ "DANCE" }, Tokens(Catalog.Search(catalog, "dance")))
		end)
	end)

	describe("Lookup", function()
		local catalog
		before_each(function()
			catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
		end)

		it("resolves names, aliases and tokens", function()
			assert.are.equal("WAVE", Catalog.Lookup(catalog, "wave").token)
			assert.are.equal("WAVE", Catalog.Lookup(catalog, "/Wavey").token)
			assert.are.equal("DANCE", Catalog.Lookup(catalog, "DANCE").token)
		end)

		it("returns nil for unknown or empty text", function()
			assert.is_nil(Catalog.Lookup(catalog, "nope"))
			assert.is_nil(Catalog.Lookup(catalog, ""))
		end)
	end)

	describe("EntriesForTokens", function()
		it("keeps order and skips unknown tokens", function()
			local catalog = Catalog.Build(FakeEnv(), { faction = "Alliance" })
			local entries = Catalog.EntriesForTokens(catalog, { "SIT", "NOPE", "WAVE" })
			assert.are.equal(2, #entries)
			assert.are.equal("SIT", entries[1].token)
			assert.are.equal("WAVE", entries[2].token)
		end)
	end)
end)
