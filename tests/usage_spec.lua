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
	end)
end)
