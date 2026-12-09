local loader = require("helpers.loader")

describe("Core/Custom.lua", function()
	local Custom

	local KNOWN = { WAVE = true, BOW = true, DANCE = true, SIT = true }
	local opts = {
		isToken = function(token)
			return KNOWN[token] == true
		end,
		categories = { GREETINGS = true, OTHER = true },
		icons = { Heart = true, Music = true },
	}

	before_each(function()
		Custom = loader.Load({ "Core/Custom.lua" }).Custom
	end)

	describe("keys", function()
		it("round-trips custom keys and rejects others", function()
			assert.are.equal("custom:7", Custom.KeyFor(7))
			assert.are.equal(7, Custom.IdFromKey("custom:7"))
			assert.is_nil(Custom.IdFromKey("WAVE"))
			assert.is_nil(Custom.IdFromKey("custom:abc"))
			assert.is_nil(Custom.IdFromKey("custom:0"))
			assert.is_nil(Custom.IdFromKey("custom:1.5"))
			assert.is_true(Custom.IsKey("custom:1"))
			assert.is_false(Custom.IsKey(nil))
		end)
	end)

	describe("Format", function()
		it("replaces %t, %n, %f and %%", function()
			local ctx = { target = "Thrall", player = "Jaina Proudmoore" }
			assert.are.equal(
				"Jaina Proudmoore (Jaina) waves at Thrall, 100%",
				Custom.Format("%n (%f) waves at %t, 100%%", ctx)
			)
		end)

		it("leaves unknown sequences and a trailing percent alone", function()
			assert.are.equal("50%x and %", Custom.Format("50%x and %", { player = "A" }))
		end)

		it("does not treat %% followed by t as a target", function()
			assert.is_false(Custom.UsesTarget("100%%t"))
			assert.is_true(Custom.UsesTarget("bows to %t"))
			assert.is_false(Custom.UsesTarget(nil))
		end)
	end)

	describe("ResolveText", function()
		local ctxTarget = { target = "Thrall", player = "Jaina" }
		local ctxAlone = { player = "Jaina" }

		it("formats the text when there is a target", function()
			assert.are.equal("bows before Thrall.", Custom.ResolveText({ text = "bows before %t." }, ctxTarget))
		end)

		it("uses the alternative text without a target", function()
			local step = { text = "bows before %t.", altText = "bows deeply." }
			assert.are.equal("bows deeply.", Custom.ResolveText(step, ctxAlone))
		end)

		it("drops the sentences that mention %t when there is no alternative", function()
			local step = { text = "smiles. Waves at %t! Then sits down." }
			assert.are.equal("smiles. Then sits down.", Custom.ResolveText(step, ctxAlone))
		end)

		it("returns nil when nothing is left", function()
			assert.is_nil(Custom.ResolveText({ text = "hugs %t" }, ctxAlone))
			assert.is_nil(Custom.ResolveText({ token = "WAVE" }, ctxAlone))
			assert.is_nil(Custom.ResolveText({ text = "" }, ctxTarget))
		end)

		it("treats an empty target name as no target", function()
			local step = { text = "pokes %t.", altText = "looks around." }
			assert.are.equal("looks around.", Custom.ResolveText(step, { target = "", player = "Jaina" }))
		end)

		it("drops %t sentences of an alternative text that also uses %t", function()
			local step = { text = "hugs %t.", altText = "sighs. Looks for %t." }
			assert.are.equal("sighs.", Custom.ResolveText(step, ctxAlone))
		end)

		it("keeps the result within the chat limit without splitting UTF-8", function()
			local long = string.rep("á", 200) -- 400 bytes
			local text = Custom.ResolveText({ text = long }, ctxAlone)
			assert.is_true(#text <= Custom.MAX_TEXT)
			assert.are.equal(0, #text % 2)
		end)
	end)

	describe("random lines", function()
		local ctxTarget = { target = "Thrall", player = "Jaina" }
		local ctxAlone = { player = "Jaina" }

		--- random(n) that returns the queued values in order.
		local function Queue(...)
			local values = { ... }
			return function(n)
				local value = table.remove(values, 1)
				assert(value >= 1 and value <= n, "queued value out of range")
				return value
			end
		end

		it("lists text then variants, skipping empty ones", function()
			assert.are.same({ "a", "b", "c" }, Custom.TextLines({ text = "a", variants = { "b", "", "c" } }))
			assert.are.same({}, Custom.TextLines({ variants = { "b" } })) -- no text: nothing is sent
			assert.are.same({}, Custom.TextLines(nil))
		end)

		it("resolves the picked line and falls back to altText per line", function()
			local step = { text = "waves.", variants = { "bows to %t." }, altText = "bows." }
			assert.are.equal("waves.", Custom.ResolveText(step, ctxTarget))
			assert.are.equal("bows to Thrall.", Custom.ResolveText(step, ctxTarget, 2))
			assert.are.equal("bows.", Custom.ResolveText(step, ctxAlone, 2))
			assert.is_nil(Custom.ResolveText(step, ctxTarget, 3))
		end)

		it("picks any line the first time and never the last one again", function()
			assert.are.equal(1, Custom.PickLine(1, 1, Queue()))
			assert.are.equal(1, Custom.PickLine(0, nil, Queue()))
			assert.are.equal(3, Custom.PickLine(3, nil, Queue(3)))
			-- last = 2: random(2) maps 1 -> 1 and 2 -> 3.
			assert.are.equal(1, Custom.PickLine(3, 2, Queue(1)))
			assert.are.equal(3, Custom.PickLine(3, 2, Queue(2)))
			assert.are.equal(2, Custom.PickLine(2, 1, Queue(1)))
			-- A stale last index (the emote lost lines) is ignored.
			assert.are.equal(2, Custom.PickLine(2, 5, Queue(2)))
		end)

		it("never repeats a line with the default random", function()
			local last
			for _ = 1, 50 do
				local pick = Custom.PickLine(3, last)
				assert.are_not.equal(last, pick)
				assert.is_true(pick >= 1 and pick <= 3)
				last = pick
			end
		end)

		it("normalizes lines: trims, drops empty ones, promotes and caps", function()
			local def = Custom.Normalize({
				name = "X",
				steps = { { text = "  ", variants = { " a ", "", "b", "c", "d", "e", "f", 7 } } },
			}, opts)
			assert.are.equal("a", def.steps[1].text)
			assert.are.same({ "b", "c", "d", "e" }, def.steps[1].variants)
			assert.are.equal(Custom.MAX_LINES, #Custom.TextLines(def.steps[1]))
			def = Custom.Normalize({ name = "X", steps = { { text = "a", variants = { "" } } } }, opts)
			assert.is_nil(def.steps[1].variants)
			def = Custom.Normalize({ name = "X", steps = { { token = "WAVE", variants = "oops" } } }, opts)
			assert.is_nil(def.steps[1].variants)
		end)

		it("warns about a variant that uses %t without an alternative text", function()
			local def = { mode = "single", steps = { { text = "waves.", variants = { "hugs %t." } } } }
			assert.are.same({ { step = 1, code = "NO_ALT_TEXT" } }, Custom.Warnings(def))
		end)

		it("counts the lines of the first step on the entry", function()
			local entry = Custom.BuildEntry({
				id = 1,
				name = "X",
				mode = "single",
				steps = { { text = "a", variants = { "b" } } },
			})
			assert.are.equal(2, entry.lineCount)
		end)
	end)

	describe("TruncateUtf8", function()
		it("backs off to a character boundary", function()
			assert.are.equal("ab", Custom.TruncateUtf8("abñ", 3))
			assert.are.equal("abñ", Custom.TruncateUtf8("abñ", 4))
			assert.are.equal("short", Custom.TruncateUtf8("short", 10))
		end)
	end)

	describe("Normalize", function()
		it("cleans a single emote and drops unknown fields", function()
			local def, errors = Custom.Normalize({
				name = "  Deep   bow ",
				mode = "single",
				category = "GREETINGS",
				steps = { { token = "bow", text = " bows   before %t. ", altText = "bows.", extra = 1 } },
				evil = function() end,
			}, opts)
			assert.are.same({}, errors)
			assert.are.equal("Deep bow", def.name)
			assert.are.equal("GREETINGS", def.category)
			assert.are.same({ { token = "BOW", text = "bows before %t.", altText = "bows." } }, def.steps)
			assert.is_nil(def.evil)
		end)

		it("keeps a known glyph and drops unknown or malformed ones", function()
			local def = Custom.Normalize({ name = "X", icon = "Heart", steps = { { token = "WAVE" } } }, opts)
			assert.are.equal("Heart", def.icon)
			def = Custom.Normalize({ name = "X", icon = "Skull", steps = { { token = "WAVE" } } }, opts)
			assert.is_nil(def.icon)
			def = Custom.Normalize({ name = "X", icon = "Glyph/Heart", steps = { { token = "WAVE" } } }, opts)
			assert.is_nil(def.icon)
			def = Custom.Normalize({ name = "X", icon = 7, steps = { { token = "WAVE" } } }, opts)
			assert.is_nil(def.icon)
		end)

		it("reports a missing name and an emote that does nothing", function()
			local _, errors = Custom.Normalize({ name = " ", steps = { {} } }, opts)
			assert.are.same({ "NAME_REQUIRED", "NOTHING_TO_DO" }, errors)
		end)

		it("rejects unknown tokens, modes and categories", function()
			local def = Custom.Normalize({
				name = "X",
				mode = "loop",
				category = "SECRET",
				steps = { { token = "NUKE", text = "hi" }, { token = "WA VE" } },
			}, opts)
			assert.are.equal("single", def.mode)
			assert.are.equal("OTHER", def.category)
			assert.are.same({ { text = "hi" } }, def.steps)
		end)

		it("keeps only the first step of a single emote", function()
			local def = Custom.Normalize({ name = "X", steps = { { token = "WAVE" }, { token = "BOW" } } }, opts)
			assert.are.equal(1, #def.steps)
		end)

		it("removes empty steps and caps the step count", function()
			local steps = { {}, { token = "WAVE" } }
			for _ = 1, 20 do
				steps[#steps + 1] = { token = "BOW" }
			end
			local def = Custom.Normalize({ name = "X", mode = "steps", steps = steps }, opts)
			assert.are.equal(Custom.MAX_STEPS, #def.steps)
			assert.are.equal("WAVE", def.steps[1].token)
		end)

		it("gives chain steps after the first a clamped delay and strips delays elsewhere", function()
			local def = Custom.Normalize({
				name = "X",
				mode = "chain",
				steps = { { token = "WAVE", delay = 5 }, { token = "BOW" }, { token = "SIT", delay = 0.2 } },
			}, opts)
			assert.is_nil(def.steps[1].delay)
			assert.are.equal(Custom.DEFAULT_DELAY, def.steps[2].delay)
			assert.are.equal(Custom.MIN_DELAY, def.steps[3].delay)

			local steps =
				Custom.Normalize({ name = "X", mode = "steps", steps = { { token = "WAVE", delay = 3 } } }, opts)
			assert.is_nil(steps.steps[1].delay)
		end)

		it("clamps the reset time", function()
			local def = Custom.Normalize({ name = "X", resetAfter = 999, steps = { { token = "WAVE" } } }, opts)
			assert.are.equal(Custom.MAX_RESET, def.resetAfter)
			def = Custom.Normalize({ name = "X", resetAfter = "nope", steps = { { token = "WAVE" } } }, opts)
			assert.are.equal(Custom.DEFAULT_RESET, def.resetAfter)
		end)

		it("accepts any token when no validator is given", function()
			local def = Custom.Normalize({ name = "X", steps = { { token = "anything" } } })
			assert.are.equal("ANYTHING", def.steps[1].token)
		end)
	end)

	describe("Warnings", function()
		it("flags text after a pause in a chain", function()
			local def = {
				mode = "chain",
				steps = { { token = "WAVE", text = "waves." }, { token = "BOW", text = "bows." } },
			}
			assert.are.same({ { step = 2, code = "TEXT_AFTER_PAUSE" } }, Custom.Warnings(def))
		end)

		it("flags %t text without an alternative", function()
			local def = { mode = "single", steps = { { text = "hugs %t." } } }
			assert.are.same({ { step = 1, code = "NO_ALT_TEXT" } }, Custom.Warnings(def))
			def.steps[1].altText = "hugs."
			assert.are.same({}, Custom.Warnings(def))
		end)
	end)

	describe("store", function()
		it("repairs a missing or damaged store", function()
			local db = { custom = "garbage" }
			local store = Custom.GetStore(db)
			assert.are.same({ list = {}, nextId = 1 }, store)
			assert.are.equal(store, db.custom)
		end)

		it("never hands out an id that is already used", function()
			local db = { custom = { nextId = 1, list = { { id = 4, name = "A", steps = {} } } } }
			local store = Custom.GetStore(db)
			local added = Custom.Add(store, { name = "B", steps = {} })
			assert.are.equal(5, added.id)
			assert.are.equal(6, store.nextId)
		end)

		it("adds, updates, duplicates and removes", function()
			local store = Custom.GetStore({})
			local a = Custom.Add(store, { name = "A", steps = { { token = "WAVE" } } })
			assert.are.equal(1, a.id)
			assert.is_true(Custom.Update(store, 1, { name = "A2", steps = {} }))
			assert.are.equal("A2", Custom.Get(store, 1).name)
			assert.is_false(Custom.Update(store, 99, { name = "Z", steps = {} }))

			local copy = Custom.Duplicate(store, 1, "A2 copy")
			assert.are.equal(2, copy.id)
			assert.are.equal("A2 copy", copy.name)
			assert.are_not.equal(Custom.Get(store, 1).steps, copy.steps)

			assert.is_true(Custom.Remove(store, 1))
			assert.is_nil(Custom.Get(store, 1))
			assert.is_false(Custom.Remove(store, 1))
			-- Ids are not reused after a removal.
			assert.are.equal(3, Custom.Add(store, { name = "C", steps = {} }).id)
		end)

		it("forgets a removed emote everywhere it was referenced", function()
			local db = {
				favorites = { "WAVE", "custom:2", "BOW" },
				wheels = { { size = 4, slots = { "custom:2", "WAVE" } }, { size = 4, slots = { [3] = "custom:2" } } },
			}
			local charDB = { recent = { "custom:2", "WAVE" }, usage = { ["custom:2"] = 3, WAVE = 1 } }
			Custom.ForgetKey(db, charDB, "custom:2")
			assert.are.same({ "WAVE", "BOW" }, db.favorites)
			assert.are.same({ [2] = "WAVE" }, db.wheels[1].slots)
			assert.are.same({}, db.wheels[2].slots)
			assert.are.same({ "WAVE" }, charDB.recent)
			assert.are.same({ WAVE = 1 }, charDB.usage)
		end)
	end)

	describe("entries", function()
		local catalog = {
			byToken = {
				WAVE = { animated = true, voice = false },
				CHEER = { animated = false, voice = true },
			},
		}

		it("builds entries with flags from the catalog, sorted by name", function()
			local store = Custom.GetStore({})
			Custom.Add(store, { name = "Zed", mode = "single", steps = { { token = "WAVE", text = "hi" } } })
			Custom.Add(store, { name = "alpha", mode = "chain", steps = { { token = "CHEER" }, { token = "WAVE" } } })
			local list, byKey = Custom.BuildEntries(store, catalog)
			assert.are.equal("alpha", list[1].name)
			assert.are.equal("custom:2", list[1].key)
			assert.is_true(list[1].sequence)
			assert.is_true(list[1].animated)
			assert.is_true(list[1].voice)
			assert.are.equal(2, list[1].stepCount)
			assert.are.equal("hi", list[2].preview)
			assert.is_false(list[2].sequence)
			assert.are.equal(list[2], byKey["custom:1"])
		end)

		it("skips damaged definitions", function()
			local store = { nextId = 3, list = { { id = 1, name = 5 }, { id = 2, name = "Ok", steps = {} } } }
			local list = Custom.BuildEntries(store)
			assert.are.equal(1, #list)
		end)

		it("searches names and looks up exact names", function()
			local store = Custom.GetStore({})
			Custom.Add(store, { name = "Deep bow", steps = {} })
			Custom.Add(store, { name = "Bow", steps = {} })
			local list = Custom.BuildEntries(store)
			local found = Custom.Search(list, "BOW")
			assert.are.equal("Bow", found[1].name)
			assert.are.equal("Deep bow", found[2].name)
			assert.are.same({}, Custom.Search(list, " "))
			assert.are.equal("Deep bow", Custom.Lookup(list, " deep BOW ").name)
			assert.is_nil(Custom.Lookup(list, "deep"))
		end)
	end)
end)
