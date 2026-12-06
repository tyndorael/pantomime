local loader = require("helpers.loader")

describe("Core/Wheels.lua", function()
	local Wheels

	before_each(function()
		Wheels = loader.Load({ "Core/Wheels.lua" }).Wheels
	end)

	describe("data", function()
		it("creates wheels on demand with the default size", function()
			local db = {}
			assert.is_nil(Wheels.Get(db, 2))
			local wheel = Wheels.Get(db, 2, true)
			assert.are.equal(8, wheel.size)
			assert.are.equal(wheel, db.wheels[2])
		end)

		it("repairs a corrupted wheel", function()
			local db = { wheels = { { size = 99, slots = "x" } } }
			local wheel = Wheels.Get(db, 1)
			assert.are.equal(12, wheel.size)
			assert.are.same({}, wheel.slots)
		end)

		it("adds to the first empty slot and does not duplicate", function()
			local wheel = Wheels.New(4)
			wheel.slots[1] = "WAVE"
			wheel.slots[3] = "BOW"
			assert.are.equal(2, Wheels.Add(wheel, "DANCE"))
			assert.are.equal(2, Wheels.Add(wheel, "DANCE"))
			assert.are.equal(4, Wheels.Add(wheel, "SIT"))
			assert.is_nil(Wheels.Add(wheel, "CHEER"))
		end)

		it("removes and finds tokens", function()
			local wheel = Wheels.New(4)
			Wheels.Add(wheel, "WAVE")
			assert.are.equal(1, Wheels.Find(wheel, "WAVE"))
			assert.is_true(Wheels.Remove(wheel, "WAVE"))
			assert.is_nil(Wheels.Find(wheel, "WAVE"))
			assert.is_false(Wheels.Remove(wheel, "WAVE"))
		end)

		it("keeps tokens beyond a smaller size and restores them when growing", function()
			local wheel = Wheels.New(8)
			wheel.slots[7] = "DANCE"
			Wheels.SetSize(wheel, 4)
			assert.are.equal(4, wheel.size)
			assert.is_nil(Wheels.Find(wheel, "DANCE"))
			Wheels.SetSize(wheel, 8)
			assert.are.equal(7, Wheels.Find(wheel, "DANCE"))
		end)

		it("sets a slot and swaps when the token is already in the wheel", function()
			local wheel = Wheels.New(4)
			wheel.slots[1] = "WAVE"
			wheel.slots[2] = "BOW"
			assert.is_nil(Wheels.SetSlot(wheel, 3, "DANCE"))
			assert.are.equal("DANCE", wheel.slots[3])
			assert.are.equal("BOW", Wheels.SetSlot(wheel, 2, "WAVE"))
			assert.are.same({ "BOW", "WAVE", "DANCE" }, { wheel.slots[1], wheel.slots[2], wheel.slots[3] })
			assert.are.equal("WAVE", Wheels.SetSlot(wheel, 2, "WAVE"))
			assert.are.equal("WAVE", wheel.slots[2])
		end)

		it("moves a token into an empty slot without duplicating it", function()
			local wheel = Wheels.New(4)
			wheel.slots[1] = "WAVE"
			Wheels.SetSlot(wheel, 4, "WAVE")
			assert.is_nil(wheel.slots[1])
			assert.are.equal("WAVE", wheel.slots[4])
		end)

		it("clears single slots", function()
			local wheel = Wheels.New(4)
			wheel.slots[2] = "BOW"
			assert.are.equal("BOW", Wheels.ClearSlot(wheel, 2))
			assert.is_nil(wheel.slots[2])
			assert.is_nil(Wheels.ClearSlot(wheel, 2))
		end)

		it("finds the next empty slot clockwise, wrapping around", function()
			local wheel = Wheels.New(4)
			wheel.slots[1] = "WAVE"
			wheel.slots[2] = "BOW"
			assert.are.equal(3, Wheels.NextEmptySlot(wheel, 1))
			wheel.slots[3] = "DANCE"
			assert.are.equal(4, Wheels.NextEmptySlot(wheel, 1))
			wheel.slots[4] = "SIT"
			assert.is_nil(Wheels.NextEmptySlot(wheel, 1))
			wheel.slots[1] = nil
			assert.are.equal(1, Wheels.NextEmptySlot(wheel, 3))
		end)

		it("clamps sizes", function()
			local wheel = Wheels.New(2)
			assert.are.equal(4, wheel.size)
			Wheels.SetSize(wheel, 20)
			assert.are.equal(12, wheel.size)
		end)
	end)

	describe("geometry", function()
		it("puts slot 1 on top and goes clockwise", function()
			assert.are.equal(90, Wheels.SlotAngle(1, 4))
			assert.are.equal(0, Wheels.SlotAngle(2, 4))
			assert.are.equal(-90, Wheels.SlotAngle(3, 4))
		end)

		it("maps cursor directions to slots", function()
			assert.are.equal(1, Wheels.SlotAt(0, 100, 4, 10))
			assert.are.equal(2, Wheels.SlotAt(100, 0, 4, 10))
			assert.are.equal(3, Wheels.SlotAt(0, -100, 4, 10))
			assert.are.equal(4, Wheels.SlotAt(-100, 0, 4, 10))
		end)

		it("splits sectors halfway between slots", function()
			-- 8 slots: sectors are 45 degrees wide, centered on each slot.
			assert.are.equal(1, Wheels.SlotAt(math.sin(math.rad(20)) * 100, math.cos(math.rad(20)) * 100, 8, 10))
			assert.are.equal(2, Wheels.SlotAt(math.sin(math.rad(25)) * 100, math.cos(math.rad(25)) * 100, 8, 10))
			assert.are.equal(8, Wheels.SlotAt(math.sin(math.rad(-25)) * 100, math.cos(math.rad(-25)) * 100, 8, 10))
		end)

		it("returns nil inside the dead zone", function()
			assert.is_nil(Wheels.SlotAt(3, 4, 8, 10))
		end)

		it("agrees with SlotAngle for every slot and size", function()
			for _, size in ipairs(Wheels.SIZES) do
				for slot = 1, size do
					local angle = math.rad(Wheels.SlotAngle(slot, size))
					assert.are.equal(slot, Wheels.SlotAt(math.cos(angle) * 100, math.sin(angle) * 100, size, 10))
				end
			end
		end)
	end)
end)
