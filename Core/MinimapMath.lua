-- Minimap button geometry (pure): where a button sits on the minimap edge for a given angle, and the
-- angle that points at the cursor while the player drags it.
-- PURE MODULE: no WoW API calls; UI/MinimapButton.lua passes the minimap size and shape in.
local _, ns = ...

local MinimapMath = {}
ns.MinimapMath = MinimapMath

MinimapMath.DEFAULT_ANGLE = 225 -- degrees, 0 = right, counter-clockwise: lower left of the minimap
MinimapMath.PADDING = 5 -- how far the button center sits outside the minimap edge
MinimapMath.CORNER_INSET = 10 -- pulls buttons on a square corner slightly inwards

-- Shapes reported by GetMinimapShape(), a global that minimap addons (ElvUI, SexyMap...) define.
-- Each lists the quadrants whose edge is round; the other quadrants are square corners.
local ROUND_QUADRANTS = {
	ROUND = { TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true },
	SQUARE = {},
	["CORNER-TOPLEFT"] = { TOPLEFT = true },
	["CORNER-TOPRIGHT"] = { TOPRIGHT = true },
	["CORNER-BOTTOMLEFT"] = { BOTTOMLEFT = true },
	["CORNER-BOTTOMRIGHT"] = { BOTTOMRIGHT = true },
	["SIDE-LEFT"] = { TOPLEFT = true, BOTTOMLEFT = true },
	["SIDE-RIGHT"] = { TOPRIGHT = true, BOTTOMRIGHT = true },
	["SIDE-TOP"] = { TOPLEFT = true, TOPRIGHT = true },
	["SIDE-BOTTOM"] = { BOTTOMLEFT = true, BOTTOMRIGHT = true },
	["TRICORNER-TOPLEFT"] = { TOPLEFT = true, TOPRIGHT = true, BOTTOMLEFT = true },
	["TRICORNER-TOPRIGHT"] = { TOPLEFT = true, TOPRIGHT = true, BOTTOMRIGHT = true },
	["TRICORNER-BOTTOMLEFT"] = { TOPLEFT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true },
	["TRICORNER-BOTTOMRIGHT"] = { TOPRIGHT = true, BOTTOMLEFT = true, BOTTOMRIGHT = true },
}

--- Keeps an angle (degrees) in [0, 360). Anything that is not a number becomes DEFAULT_ANGLE.
function MinimapMath.NormalizeAngle(angle)
	angle = tonumber(angle)
	if not angle or angle ~= angle or angle == math.huge or angle == -math.huge then
		return MinimapMath.DEFAULT_ANGLE
	end
	return angle % 360
end

-- QUADRANTS[isTop][isLeft]: a lookup instead of string building, since dragging runs this every frame.
local QUADRANTS = {
	[true] = { [true] = "TOPLEFT", [false] = "TOPRIGHT" },
	[false] = { [true] = "BOTTOMLEFT", [false] = "BOTTOMRIGHT" },
}

--- Name of the quadrant that a direction (x, y) points into; y grows upwards like WoW offsets.
function MinimapMath.Quadrant(x, y)
	return QUADRANTS[y > 0][x < 0]
end

--- True when the minimap edge is round in `quadrant` for `shape` (unknown shapes count as ROUND).
function MinimapMath.IsRound(shape, quadrant)
	local quadrants = ROUND_QUADRANTS[shape] or ROUND_QUADRANTS.ROUND
	return quadrants[quadrant] == true
end

--- Offset (x, y) from the minimap center for a button at `angle` degrees on a minimap of
--- `width` x `height` with the given shape. Round quadrants follow the ellipse; square ones follow
--- the rectangle edge, clamped so the button never leaves the minimap's bounding box plus padding.
function MinimapMath.Offset(angle, width, height, shape, padding)
	padding = padding or MinimapMath.PADDING
	local radians = math.rad(MinimapMath.NormalizeAngle(angle))
	local x, y = math.cos(radians), math.sin(radians)
	local halfWidth = (tonumber(width) or 0) / 2 + padding
	local halfHeight = (tonumber(height) or 0) / 2 + padding
	if MinimapMath.IsRound(shape, MinimapMath.Quadrant(x, y)) then
		return x * halfWidth, y * halfHeight
	end
	local diagonalWidth = math.sqrt(2 * halfWidth * halfWidth) - MinimapMath.CORNER_INSET
	local diagonalHeight = math.sqrt(2 * halfHeight * halfHeight) - MinimapMath.CORNER_INSET
	x = math.max(-halfWidth, math.min(x * diagonalWidth, halfWidth))
	y = math.max(-halfHeight, math.min(y * diagonalHeight, halfHeight))
	return x, y
end

--- Angle (degrees, [0, 360)) from the minimap center (centerX, centerY) to the point (x, y).
function MinimapMath.AngleTo(centerX, centerY, x, y)
	local dx, dy = x - centerX, y - centerY
	if dx == 0 and dy == 0 then
		return MinimapMath.DEFAULT_ANGLE
	end
	return MinimapMath.NormalizeAngle(math.deg(math.atan2(dy, dx)))
end
