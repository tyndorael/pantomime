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
