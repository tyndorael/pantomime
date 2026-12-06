-- Radial wheel data and geometry.
-- PURE MODULE: no WoW API calls. A wheel is { size = 4..12, slots = { [slot] = token } }; slots can be empty.
-- Slot 1 sits at the top and slots go clockwise.
local _, ns = ...

local Wheels = {}
ns.Wheels = Wheels

Wheels.COUNT = 4
Wheels.MIN_SIZE = 4
Wheels.MAX_SIZE = 12
Wheels.DEFAULT_SIZE = 8
Wheels.SIZES = { 4, 6, 8, 10, 12 }

local function ClampSize(size)
	size = math.floor(tonumber(size) or Wheels.DEFAULT_SIZE)
	return math.max(Wheels.MIN_SIZE, math.min(Wheels.MAX_SIZE, size))
end

function Wheels.New(size)
	return { size = ClampSize(size), slots = {} }
end

--- Returns wheel `index` from the account DB. With `create`, a missing wheel is created.
function Wheels.Get(db, index, create)
	db.wheels = db.wheels or {}
	local wheel = db.wheels[index]
	if type(wheel) ~= "table" then
		wheel = nil
		if create then
			wheel = Wheels.New()
			db.wheels[index] = wheel
		end
	end
	if wheel then
		wheel.size = ClampSize(wheel.size)
		wheel.slots = type(wheel.slots) == "table" and wheel.slots or {}
	end
	return wheel
end

--- Slot holding `token` within the wheel's current size, or nil.
function Wheels.Find(wheel, token)
	for slot = 1, wheel.size do
		if wheel.slots[slot] == token then
			return slot
		end
	end
	return nil
end

--- Puts `token` in the first empty slot. Returns the slot, or nil when the wheel is full.
function Wheels.Add(wheel, token)
	local existing = Wheels.Find(wheel, token)
	if existing then
		return existing
	end
	for slot = 1, wheel.size do
		if not wheel.slots[slot] then
			wheel.slots[slot] = token
			return slot
		end
	end
	return nil
end

--- Empties every slot holding `token`. Returns true when something was removed.
function Wheels.Remove(wheel, token)
	local removed = false
	for slot, slotToken in pairs(wheel.slots) do
		if slotToken == token then
			wheel.slots[slot] = nil
			removed = true
		end
	end
	return removed
end

--- Puts `token` in `slot`. If the token already sits in another visible slot, the two slots swap,
-- so a token never shows twice. Returns the token that was in `slot` before (or nil).
function Wheels.SetSlot(wheel, slot, token)
	local previous = wheel.slots[slot]
	local existing = Wheels.Find(wheel, token)
	if existing and existing ~= slot then
		wheel.slots[existing] = previous
	end
	wheel.slots[slot] = token
	return previous
end

--- Empties one slot. Returns the token it held (or nil).
function Wheels.ClearSlot(wheel, slot)
	local previous = wheel.slots[slot]
	wheel.slots[slot] = nil
	return previous
end

--- First empty slot after `slot`, going clockwise and wrapping around; nil when every slot is filled.
function Wheels.NextEmptySlot(wheel, slot)
	for step = 1, wheel.size do
		local candidate = (slot + step - 1) % wheel.size + 1
		if not wheel.slots[candidate] then
			return candidate
		end
	end
	return nil
end

--- Changes the slot count. Tokens beyond the new size are kept but not shown, so growing back restores them.
function Wheels.SetSize(wheel, size)
	wheel.size = ClampSize(size)
end

function Wheels.Clear(wheel)
	wheel.slots = {}
end

--- Angle of a slot's center, in degrees, counter-clockwise from the positive x axis (90 = top).
function Wheels.SlotAngle(slot, size)
	return 90 - (slot - 1) * 360 / size
end

--- Slot under a cursor offset (dx, dy) from the wheel center, or nil inside the dead zone.
function Wheels.SlotAt(dx, dy, size, deadzone)
	if dx * dx + dy * dy < deadzone * deadzone then
		return nil
	end
	local step = 360 / size
	local clockwiseFromTop = (90 - math.deg(math.atan2(dy, dx))) % 360
	return math.floor((clockwiseFromTop + step / 2) / step) % size + 1
end
