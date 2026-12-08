local loader = require("helpers.loader")

local function assertNear(expected, actual)
	assert.is_true(math.abs(expected - actual) < 1e-6, ("expected %s, got %s"):format(expected, actual))
end

describe("Core/MinimapMath.lua", function()
	local MinimapMath

	before_each(function()
		MinimapMath = loader.Load({ "Core/MinimapMath.lua" }).MinimapMath
	end)

	describe("NormalizeAngle", function()
		it("wraps angles into [0, 360)", function()
			assert.are.equal(0, MinimapMath.NormalizeAngle(360))
			assert.are.equal(270, MinimapMath.NormalizeAngle(-90))
			assert.are.equal(45, MinimapMath.NormalizeAngle(765))
		end)

		it("falls back to the default angle for bad values", function()
			assert.are.equal(MinimapMath.DEFAULT_ANGLE, MinimapMath.NormalizeAngle(nil))
			assert.are.equal(MinimapMath.DEFAULT_ANGLE, MinimapMath.NormalizeAngle("left"))
			assert.are.equal(MinimapMath.DEFAULT_ANGLE, MinimapMath.NormalizeAngle(0 / 0))
			assert.are.equal(MinimapMath.DEFAULT_ANGLE, MinimapMath.NormalizeAngle(math.huge))
		end)
	end)

	describe("Quadrant and IsRound", function()
		it("names quadrants with y growing upwards", function()
			assert.are.equal("TOPRIGHT", MinimapMath.Quadrant(1, 1))
			assert.are.equal("TOPLEFT", MinimapMath.Quadrant(-1, 1))
			assert.are.equal("BOTTOMLEFT", MinimapMath.Quadrant(-1, -1))
			assert.are.equal("BOTTOMRIGHT", MinimapMath.Quadrant(1, -1))
		end)

		it("knows which edges are round", function()
			assert.is_true(MinimapMath.IsRound("ROUND", "TOPLEFT"))
			assert.is_false(MinimapMath.IsRound("SQUARE", "TOPLEFT"))
			assert.is_true(MinimapMath.IsRound("CORNER-TOPLEFT", "TOPLEFT"))
			assert.is_false(MinimapMath.IsRound("CORNER-TOPLEFT", "BOTTOMRIGHT"))
			assert.is_true(MinimapMath.IsRound("SIDE-LEFT", "BOTTOMLEFT"))
			assert.is_false(MinimapMath.IsRound("SIDE-LEFT", "TOPRIGHT"))
			assert.is_false(MinimapMath.IsRound("TRICORNER-TOPLEFT", "BOTTOMRIGHT"))
			assert.is_true(MinimapMath.IsRound("TRICORNER-TOPLEFT", "BOTTOMLEFT"))
		end)

		it("treats unknown shapes as round", function()
			assert.is_true(MinimapMath.IsRound("HEXAGON", "TOPRIGHT"))
			assert.is_true(MinimapMath.IsRound(nil, "BOTTOMLEFT"))
		end)
	end)

	describe("Offset", function()
		it("puts the button on the circle edge plus padding on a round minimap", function()
			local x, y = MinimapMath.Offset(0, 140, 140, "ROUND", 5)
			assertNear(75, x)
			assertNear(0, y)
			x, y = MinimapMath.Offset(90, 140, 140, "ROUND", 5)
			assertNear(0, x)
			assertNear(75, y)
			x, y = MinimapMath.Offset(225, 140, 140, "ROUND", 5)
			assertNear(-75 * math.sqrt(2) / 2, x)
			assertNear(-75 * math.sqrt(2) / 2, y)
		end)

		it("follows the square edge into the corner on a square minimap", function()
			local x, y = MinimapMath.Offset(45, 140, 140, "SQUARE", 5)
			-- diagonal radius sqrt(2) * 75 - 10, projected on each axis
			local expected = (math.sqrt(2) * 75 - 10) * math.sqrt(2) / 2
			assertNear(expected, x)
			assertNear(expected, y)
			assert.is_true(x <= 75 and y <= 75)
		end)

		it("never leaves the square bounding box", function()
			for angle = 0, 359, 7 do
				local x, y = MinimapMath.Offset(angle, 200, 120, "SQUARE", 5)
				assert.is_true(math.abs(x) <= 105 + 1e-9, "x at " .. angle)
				assert.is_true(math.abs(y) <= 65 + 1e-9, "y at " .. angle)
			end
		end)

		it("uses the default angle when none is saved", function()
			local x1, y1 = MinimapMath.Offset(nil, 140, 140, "ROUND")
			local x2, y2 = MinimapMath.Offset(MinimapMath.DEFAULT_ANGLE, 140, 140, "ROUND")
			assert.are.equal(x1, x2)
			assert.are.equal(y1, y2)
		end)
	end)

	describe("AngleTo", function()
		it("points from the minimap center to the cursor", function()
			assertNear(0, MinimapMath.AngleTo(100, 100, 150, 100))
			assertNear(90, MinimapMath.AngleTo(100, 100, 100, 150))
			assertNear(180, MinimapMath.AngleTo(100, 100, 50, 100))
			assertNear(270, MinimapMath.AngleTo(100, 100, 100, 50))
			assertNear(225, MinimapMath.AngleTo(0, 0, -1, -1))
		end)

		it("round-trips through Offset on a round minimap", function()
			local x, y = MinimapMath.Offset(123, 140, 140, "ROUND")
			assertNear(123, MinimapMath.AngleTo(0, 0, x, y))
		end)

		it("keeps the default angle when the cursor sits on the center", function()
			assert.are.equal(MinimapMath.DEFAULT_ANGLE, MinimapMath.AngleTo(10, 10, 10, 10))
		end)
	end)
end)
