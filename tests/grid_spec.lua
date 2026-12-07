local loader = require("helpers.loader")

local function Emote(rowIndex)
	return { kind = "emote", rowIndex = rowIndex, entry = { key = "E" .. rowIndex } }
end

local function Header(category)
	return { kind = "header", category = category }
end

describe("Core/Grid.lua", function()
	local Grid

	before_each(function()
		Grid = loader.Load({ "Core/Grid.lua" }).Grid
	end)

	describe("Stride and TileWidth", function()
		it("fits as many minimum-width tiles as possible", function()
			assert.are.equal(1, Grid.Stride(50, 96, 6))
			assert.are.equal(1, Grid.Stride(197, 96, 6))
			assert.are.equal(2, Grid.Stride(198, 96, 6))
			assert.are.equal(4, Grid.Stride(420, 96, 6))
			assert.are.equal(Grid.MAX_STRIDE, Grid.Stride(5000, 96, 6))
			assert.are.equal(1, Grid.Stride(nil))
		end)

		it("splits the width between the tiles and their gaps", function()
			assert.are.equal(100, Grid.TileWidth(418, 4, 6))
			assert.are.equal(1, Grid.TileWidth(0, 4, 6))
		end)
	end)

	describe("Chunk", function()
		it("groups emotes into rows of stride cells", function()
			local rows = Grid.Chunk({ Emote(1), Emote(2), Emote(3), Emote(4), Emote(5) }, 2)
			assert.are.equal(3, #rows)
			assert.are.equal(2, #rows[1].cells)
			assert.are.equal(1, rows[1].first)
			assert.are.equal(2, rows[1].last)
			assert.are.equal(5, rows[3].first)
			assert.are.equal(5, rows[3].last)
			assert.are.equal(2, rows[3].stride)
		end)

		it("keeps headers as full rows and starts a new tile row after each", function()
			local rows = Grid.Chunk({ Header("A"), Emote(1), Emote(2), Emote(3), Header("B"), Emote(4) }, 4)
			assert.are.equal("header", rows[1].kind)
			assert.are.equal("tiles", rows[2].kind)
			assert.are.equal(3, #rows[2].cells)
			assert.are.equal("header", rows[3].kind)
			assert.are.equal(4, rows[4].first)
		end)

		it("returns no rows for an empty list", function()
			assert.are.same({}, Grid.Chunk({}, 3))
		end)
	end)

	describe("MoveVertical", function()
		local rows

		before_each(function()
			-- Row A: 1 2 3 | header | Row B: 4 5 | Row C: 6 7 8
			rows = Grid.Chunk({ Emote(1), Emote(2), Emote(3), Header("X"), Emote(4), Emote(5) }, 3)
			local more = Grid.Chunk({ Emote(6), Emote(7), Emote(8) }, 3)
			rows[#rows + 1] = more[1]
		end)

		it("keeps the column when the target row is long enough", function()
			assert.are.equal(4, Grid.MoveVertical(rows, 1, 1))
			assert.are.equal(7, Grid.MoveVertical(rows, 5, 1))
			assert.are.equal(2, Grid.MoveVertical(rows, 5, -1))
		end)

		it("goes to the last cell of a shorter row", function()
			assert.are.equal(5, Grid.MoveVertical(rows, 3, 1))
		end)

		it("stays put at the first and last rows", function()
			assert.are.equal(2, Grid.MoveVertical(rows, 2, -1))
			assert.are.equal(8, Grid.MoveVertical(rows, 8, 1))
		end)

		it("finds the row of a selection", function()
			assert.are.equal(4, Grid.RowFor(rows, 5).first)
			assert.is_nil(Grid.RowFor(rows, 99))
		end)
	end)
end)
