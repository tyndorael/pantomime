local loader = require("helpers.loader")

describe("Core/Usage.lua", function()
	local Usage

	before_each(function()
		Usage = loader.Load({ "Core/Usage.lua" }).Usage
	end)

	describe("Record", function()
		it("puts the newest token first without duplicates", function()
			local charDB = {}
			Usage.Record(charDB, "WAVE")
			Usage.Record(charDB, "DANCE")
			Usage.Record(charDB, "WAVE")
			assert.are.same({ "WAVE", "DANCE" }, charDB.recent)
		end)

		it("caps the recent list", function()
			local charDB = {}
			for _, token in ipairs({ "A", "B", "C", "D" }) do
				Usage.Record(charDB, token, 3)
			end
			assert.are.same({ "D", "C", "B" }, charDB.recent)
		end)

		it("counts uses", function()
			local charDB = {}
			Usage.Record(charDB, "WAVE")
			Usage.Record(charDB, "WAVE")
			assert.are.equal(2, Usage.GetCount(charDB, "WAVE"))
			assert.are.equal(0, Usage.GetCount(charDB, "DANCE"))
		end)
	end)

	describe("favorites", function()
		it("adds, detects and removes favorites", function()
			local db = { favorites = { "WAVE" } }
			Usage.SetFavorite(db, "DANCE", true)
			Usage.SetFavorite(db, "DANCE", true)
			assert.are.same({ "WAVE", "DANCE" }, db.favorites)
			assert.is_true(Usage.IsFavorite(db, "DANCE"))
			Usage.SetFavorite(db, "WAVE", false)
			assert.are.same({ "DANCE" }, db.favorites)
			assert.is_false(Usage.IsFavorite(db, "WAVE"))
		end)

		it("places a token at a shortcut position", function()
			local db = { favorites = { "A", "B", "C" } }
			assert.are.equal(1, Usage.SetFavoritePosition(db, "C", 1))
			assert.are.same({ "C", "A", "B" }, db.favorites)
			assert.are.equal(4, Usage.SetFavoritePosition(db, "NEW", 10))
			assert.are.same({ "C", "A", "B", "NEW" }, db.favorites)
			assert.are.equal(2, Usage.GetFavoritePosition(db, "A"))
			assert.is_nil(Usage.GetFavoritePosition(db, "NOPE"))
		end)

		it("moves favorites within bounds", function()
			local db = { favorites = { "A", "B", "C" } }
			assert.is_true(Usage.MoveFavorite(db, "C", -1))
			assert.are.same({ "A", "C", "B" }, db.favorites)
			assert.is_false(Usage.MoveFavorite(db, "A", -1))
			assert.is_false(Usage.MoveFavorite(db, "NOPE", 1))
		end)

		it("drops a favorite before or after another one", function()
			local db = { favorites = { "A", "B", "C", "D" } }
			assert.is_true(Usage.MoveFavoriteTo(db, "D", "B"))
			assert.are.same({ "A", "D", "B", "C" }, db.favorites)
			assert.is_true(Usage.MoveFavoriteTo(db, "A", "C", true))
			assert.are.same({ "D", "B", "C", "A" }, db.favorites)
			assert.is_true(Usage.MoveFavoriteTo(db, "A", "D"))
			assert.are.same({ "A", "D", "B", "C" }, db.favorites)
		end)

		it("reports no change for drops next to itself or on unknown favorites", function()
			local db = { favorites = { "A", "B", "C" } }
			assert.is_false(Usage.MoveFavoriteTo(db, "B", "C"))
			assert.is_false(Usage.MoveFavoriteTo(db, "B", "A", true))
			assert.is_false(Usage.MoveFavoriteTo(db, "B", "B"))
			assert.is_false(Usage.MoveFavoriteTo(db, "B", "NOPE"))
			assert.is_false(Usage.MoveFavoriteTo(db, "NOPE", "A"))
			assert.are.same({ "A", "B", "C" }, db.favorites)
		end)
	end)

	describe("SortByUse", function()
		it("puts the most used first and keeps the input order on ties", function()
			local charDB = { usage = { B = 3, C = 3, D = 1 } }
			local entries = { { key = "A" }, { key = "B" }, { key = "C" }, { key = "D" } }
			local sorted = Usage.SortByUse(charDB, entries)
			local keys = {}
			for i, entry in ipairs(sorted) do
				keys[i] = entry.key
			end
			assert.are.same({ "B", "C", "D", "A" }, keys)
			assert.are.equal("A", entries[1].key) -- the input list is not reordered
		end)

		it("works for a character without usage", function()
			local sorted = Usage.SortByUse({}, { { key = "X" }, { key = "Y" } })
			assert.are.equal("X", sorted[1].key)
			assert.are.equal("Y", sorted[2].key)
		end)
	end)
end)
