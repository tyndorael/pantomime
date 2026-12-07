local loader = require("helpers.loader")

describe("Core/Share.lua", function()
	local Share, Custom

	local KNOWN = { WAVE = true, BOW = true, DANCE = true, SIT = true }
	local opts = {
		isToken = function(token)
			return KNOWN[token] == true
		end,
		categories = { GREETINGS = true, OTHER = true },
		wheelSizes = { [4] = true, [6] = true, [8] = true, [10] = true, [12] = true },
	}

	before_each(function()
		local ns = loader.Load({ "Core/Custom.lua", "Core/Share.lua" })
		Share, Custom = ns.Share, ns.Custom
	end)

	describe("JSON", function()
		it("round-trips nested data", function()
			local value = { a = { 1, 2, 3 }, b = { x = "y", z = true }, c = 2.5, list = { { k = "v" } } }
			assert.are.same(value, Share.DecodeJSON(Share.EncodeJSON(value)))
		end)

		it("escapes and unescapes strings", function()
			local text = 'quote " backslash \\ newline \n tab \t bell \7 ñ'
			local encoded = Share.EncodeJSON({ text })
			assert.is_nil(encoded:find("\n", 1, true))
			assert.are.same({ text }, Share.DecodeJSON(encoded))
		end)

		it("decodes unicode escapes to UTF-8", function()
			assert.are.same({ "ñ€" }, Share.DecodeJSON('["\\u00f1\\u20ac"]'))
		end)

		it("rejects malformed text without raising", function()
			for _, bad in ipairs({ "", "{", "[1,]", '{"a" 1}', "nope", '"open', "[1] extra", "{'a':1}", "-" }) do
				local value, err = Share.DecodeJSON(bad)
				assert.is_nil(value)
				assert.is_not_nil(err)
			end
		end)

		it("refuses data nested too deeply", function()
			local deep = string.rep("[", Share.MAX_DEPTH + 2) .. string.rep("]", Share.MAX_DEPTH + 2)
			assert.is_nil(Share.DecodeJSON(deep))
		end)

		it("never runs Lua code", function()
			assert.is_nil(Share.DecodeJSON("PANTOMIME_PWNED = true"))
			assert.is_nil(Share.DecodeJSON("return { os.exit() }"))
			assert.is_nil(rawget(_G, "PANTOMIME_PWNED"))
		end)
	end)

	local function SampleDB()
		local db = {
			favorites = { "WAVE", "custom:1", "BOW" },
			wheels = { { size = 4, slots = { "WAVE", nil, "custom:2" } } },
			custom = { nextId = 1, list = {} },
		}
		local store = Custom.GetStore(db)
		local greet = { name = "Greet", mode = "single", category = "GREETINGS" }
		greet.steps = { { token = "WAVE", text = "waves at %t." } }
		Custom.Add(store, greet)
		local combo = { name = "Combo", mode = "chain", category = "OTHER", resetAfter = 10 }
		combo.steps = { { token = "BOW" }, { token = "SIT", delay = 2 } }
		Custom.Add(store, combo)
		return db
	end

	local ALL = { custom = true, favorites = true, wheels = true }

	describe("Export and Parse", function()
		it("exports readable JSON that parses back", function()
			local text = Share.Export(SampleDB(), ALL)
			assert.is_not_nil(text:find('"pantomime": 1', 1, true))
			local payload = Share.Parse(text, opts)
			assert.are.equal(2, #payload.custom)
			assert.are.same({ "WAVE", "custom:1", "BOW" }, payload.favorites)
			assert.are.same({ size = 4, slots = { "WAVE", nil, "custom:2" } }, payload.wheels[1])
			assert.is_nil(payload.wheels[2])
			assert.are.equal(0, payload.skipped)
		end)

		it("exports only the parts asked for", function()
			local payload = Share.Parse(Share.Export(SampleDB(), { favorites = true }), opts)
			assert.is_nil(payload.custom)
			assert.is_nil(payload.wheels)
			assert.are.same({ "WAVE", "BOW" }, payload.favorites) -- custom:1 is not in the text
		end)

		it("reports what it cannot use", function()
			assert.are.same({ nil, "NOT_JSON" }, { Share.Parse("hello", opts) })
			assert.are.same({ nil, "NOT_PANTOMIME" }, { Share.Parse('{"a": 1}', opts) })
			assert.are.same({ nil, "NEWER_FORMAT" }, { Share.Parse('{"pantomime": 99}', opts) })
			assert.are.same({ nil, "EMPTY" }, { Share.Parse('{"pantomime": 1}', opts) })
			assert.are.same({ nil, "TOO_LONG" }, { Share.Parse(string.rep(" ", Share.MAX_TEXT + 1), opts) })
			assert.are.same({ nil, "NOT_JSON" }, { Share.Parse(nil, opts) })
		end)

		it("skips invalid entries and counts them", function()
			local text = [[{
				"pantomime": 1,
				"favorites": ["WAVE", "NUKE", "wave", "custom:9", 5],
				"wheels": [{ "size": 5, "slots": ["WAVE"] }, { "size": 4, "slots": ["BOW", "NUKE", "", "DANCE"] }],
				"custom": [
					{ "id": 3, "name": "", "steps": [{ "token": "WAVE" }] },
					{ "name": "Ok", "steps": [{ "text": "hi" }] }
				]
			}]]
			local payload = Share.Parse(text, opts)
			assert.are.same({ "WAVE" }, payload.favorites)
			assert.is_nil(payload.wheels[1])
			assert.are.same({ size = 4, slots = { "BOW", nil, nil, "DANCE" } }, payload.wheels[2])
			assert.are.equal(1, #payload.custom)
			-- NUKE, wave (duplicate), custom:9, 5 | size 5 | NUKE | nameless custom
			assert.are.equal(7, payload.skipped)
		end)
	end)

	describe("Apply", function()
		it("adds custom emotes with new ids and remaps favorites and wheels", function()
			local payload = Share.Parse(Share.Export(SampleDB(), ALL), opts)
			local target = {
				favorites = { "DANCE" },
				wheels = { [3] = { size = 6, slots = { "SIT" } } },
				custom = { nextId = 1, list = {} },
			}
			Custom.Add(Custom.GetStore(target), { name = "Mine", steps = { { token = "SIT" } } })

			local summary = Share.Apply(target, payload, ALL)
			assert.are.same({ custom = 2, favorites = 3, wheels = 1 }, summary)
			local store = Custom.GetStore(target)
			assert.are.equal(3, #store.list)
			assert.are.equal("Greet", Custom.Get(store, 2).name)
			assert.are.equal("Combo", Custom.Get(store, 3).name)
			assert.are.same({ "WAVE", "custom:2", "BOW" }, target.favorites)
			assert.are.same({ "WAVE", nil, "custom:3" }, target.wheels[1].slots)
			assert.are.same({ "SIT" }, target.wheels[3].slots) -- untouched
		end)

		it("drops references to custom emotes that were not imported", function()
			local payload = Share.Parse(Share.Export(SampleDB(), ALL), opts)
			local target = { favorites = {}, wheels = {}, custom = { nextId = 1, list = {} } }
			Share.Apply(target, payload, { favorites = true, wheels = true })
			assert.are.same({ "WAVE", "BOW" }, target.favorites)
			assert.are.same({ "WAVE" }, target.wheels[1].slots)
			assert.are.equal(0, #Custom.GetStore(target).list)
		end)
	end)
end)
