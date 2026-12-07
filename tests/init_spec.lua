local loader = require("helpers.loader")

describe("Core/Init.lua", function()
	local ns

	before_each(function()
		ns = loader.Load({ "Core/Init.lua" })
	end)

	describe("PrepareDB", function()
		it("creates a full account DB from nil", function()
			local db = ns.PrepareDB(nil, false)
			assert.are.equal(ns.DB_VERSION, db.version)
			assert.are.same(ns.DB_DEFAULTS.favorites, db.favorites)
			assert.are.equal(1, db.settings.scale)
		end)

		it("creates a full character DB from nil", function()
			local db = ns.PrepareDB(nil, true)
			assert.are.equal(ns.CHAR_DB_VERSION, db.version)
			assert.are.same({}, db.recent)
			assert.are.equal("Default", db.profile)
		end)

		it("does not share tables with the defaults", function()
			local db = ns.PrepareDB(nil, false)
			table.insert(db.favorites, "KISS")
			db.settings.scale = 1.2
			assert.are.equal(10, #ns.DB_DEFAULTS.favorites)
			assert.are.equal(1, ns.DB_DEFAULTS.settings.scale)
		end)

		it("keeps existing values and fills only missing keys", function()
			local db = ns.PrepareDB({ version = ns.DB_VERSION, settings = { scale = 1.2, chatButton = false } }, false)
			assert.are.equal(1.2, db.settings.scale)
			assert.is_false(db.settings.chatButton)
			assert.are.equal("list", db.settings.viewMode)
		end)

		it("never merges default lists into a saved list", function()
			local db = ns.PrepareDB({ version = ns.DB_VERSION, favorites = { "KISS" } }, false)
			assert.are.same({ "KISS" }, db.favorites)
		end)

		it("keeps an emptied favorites list empty", function()
			local db = ns.PrepareDB({ version = ns.DB_VERSION, favorites = {} }, false)
			assert.are.same({}, db.favorites)
		end)

		it("replaces a corrupted (non-table) DB", function()
			local db = ns.PrepareDB("garbage", false)
			assert.are.equal("table", type(db))
			assert.are.equal(ns.DB_VERSION, db.version)
		end)
	end)

	describe("MigrateDB", function()
		it("stamps the current version on a table from before versioning", function()
			local db = ns.MigrateDB({ settings = {} })
			assert.are.equal(ns.DB_VERSION, db.version)
		end)

		it("v2 gives a v1 DB with an empty wheel list the default wheel 1", function()
			local db = ns.MigrateDB({ version = 1, wheels = {} })
			assert.are.equal(2, db.version)
			assert.are.same(ns.DB_DEFAULTS.wheels, db.wheels)
			assert.are_not.equal(ns.DB_DEFAULTS.wheels, db.wheels)
		end)

		it("v2 keeps wheels the player already has", function()
			local custom = { [2] = { size = 4, slots = { "KISS" } } }
			local db = ns.MigrateDB({ version = 1, wheels = custom })
			assert.are.equal(custom, db.wheels)
		end)

		it("leaves a DB from a newer addon version untouched", function()
			local db = ns.MigrateDB({ version = ns.DB_VERSION + 5, keep = true })
			assert.are.equal(ns.DB_VERSION + 5, db.version)
			assert.is_true(db.keep)
		end)
	end)

	describe("ApplyDefaults", function()
		it("does not overwrite a value whose type differs from the default", function()
			local target = { settings = "oops" }
			ns.ApplyDefaults(target, { settings = { a = 1 } })
			assert.are.equal("oops", target.settings)
		end)
	end)

	describe("ResetDB", function()
		it("empties the same table and refills the defaults", function()
			local db = ns.PrepareDB(nil, false)
			db.favorites = { "X" }
			db.custom.list[1] = { id = 1, name = "Mine" }
			db.settings.scale = 1.2
			local reset = ns.ResetDB(db, false)
			assert.are.equal(db, reset)
			assert.are.same(ns.DB_DEFAULTS.favorites, db.favorites)
			assert.are.same({}, db.custom.list)
			assert.are.equal(1, db.settings.scale)
			assert.are.equal(ns.DB_VERSION, db.version)
		end)

		it("resets a character DB", function()
			local charDB = ns.PrepareDB(nil, true)
			charDB.recent = { "WAVE" }
			ns.ResetDB(charDB, true)
			assert.are.same({}, charDB.recent)
		end)
	end)
end)
