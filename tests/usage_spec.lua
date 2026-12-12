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

	describe("hidden emotes", function()
		local function Keys(entries)
			local keys = {}
			for i, entry in ipairs(entries) do
				keys[i] = entry.key
			end
			return keys
		end

		it("hides and shows keys, also without a hidden table", function()
			local db = {}
			assert.is_false(Usage.IsHidden(db, "WAVE"))
			Usage.SetHidden(db, "WAVE", true)
			Usage.SetHidden(db, "custom:3", true)
			assert.is_true(Usage.IsHidden(db, "WAVE"))
			assert.are.equal(2, Usage.HiddenCount(db))
			Usage.SetHidden(db, "WAVE", false)
			assert.is_false(Usage.IsHidden(db, "WAVE"))
			assert.is_nil(db.hidden.WAVE) -- shown keys leave no false behind
			assert.are.equal(1, Usage.HiddenCount(db))
		end)

		it("filters hidden entries and keeps the order", function()
			local db = { hidden = { B = true } }
			local entries = { { key = "A" }, { key = "B" }, { key = "C" } }
			assert.are.same({ "A", "C" }, Keys(Usage.WithoutHidden(db, entries)))
			assert.are.equal(3, #entries) -- the input list is not changed
		end)

		it("treats emotes missing from Forever as hidden, apart from the player's own list", function()
			local db = { hidden = { A = true } }
			local missing = { key = "QUACK", retailOnly = true }
			local entries = { { key = "A" }, missing, { key = "C" } }
			assert.is_true(Usage.IsUnavailable(missing))
			assert.is_false(Usage.IsUnavailable({ key = "C" }))
			assert.is_true(Usage.IsHiddenEntry(db, missing))
			assert.is_false(Usage.IsHidden(db, "QUACK")) -- never written to PantomimeDB.hidden
			assert.are.same({ "C" }, Keys(Usage.WithoutHidden(db, entries)))
			assert.are.equal(1, Usage.UnhideAll(db)) -- unhiding cannot bring it back
			assert.are.same({ "A", "C" }, Keys(Usage.WithoutHidden(db, entries)))
		end)

		it("unhides everything and reports the count", function()
			local db = { hidden = { A = true, B = true } }
			assert.are.equal(2, Usage.UnhideAll(db))
			assert.are.equal(0, Usage.HiddenCount(db))
			assert.are.equal(0, Usage.UnhideAll({}))
		end)

		it("repairs a damaged hidden value", function()
			local db = { hidden = "oops" }
			assert.is_false(Usage.IsHidden(db, "A"))
			assert.are.equal(0, Usage.HiddenCount(db))
			Usage.SetHidden(db, "A", true)
			assert.is_true(Usage.IsHidden(db, "A"))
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
