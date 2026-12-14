-- Namespace, SavedVariables defaults and migrations.
-- The table helpers and Migrate are pure (no WoW API) so tests/init_spec.lua can exercise them.
local addonName, ns = ...

ns.addonName = addonName
-- Same file as the TOC IconTexture (Media/Textures/LogoIcon.tga, made by Tools/gen_media.js).
ns.ICON = "Interface\\AddOns\\" .. addonName .. "\\Media\\Textures\\LogoIcon"

-- Bump when the shape of PantomimeDB changes and add a matching entry to MIGRATIONS.
ns.DB_VERSION = 2
ns.CHAR_DB_VERSION = 1

ns.SCALE_MIN = 0.8
ns.SCALE_MAX = 1.3

-- Account-wide data (PantomimeDB). Favorites, wheels and bindings always store emote TOKENS.
ns.DB_DEFAULTS = {
	settings = {
		openAtCursor = false,
		closeAfterPerform = true,
		viewMode = "list",
		scale = 1,
		chatButton = true,
		floatingButton = false,
		minimapButton = true, -- UI/MinimapButton.lua
		lastTab = "FAVORITES",
		wheelClickToConfirm = false,
		showPreview = true, -- animated preview beside the panel (UI/Preview.lua)
		sortMode = "alpha", -- "alpha" or "usage": order of the Animated, Voice, All and Custom tabs
		chainDelay = 2, -- seconds between the steps of a new animation sequence (editor default)
		showHidden = false, -- show hidden emotes (dimmed) in the Animated, Voice and All tabs
		mouseoverTarget = true, -- shortcuts and wheels aim at the player under the mouse (Runner:MouseoverPlayer)
		emoteBar = false, -- on-screen bar of the favorites (UI/EmoteBar.lua)
	},
	floating = {}, -- point = { point, relativePoint, x, y } of the floating button, once moved
	-- Emote bar layout (Core/BarLayout.lua): columns per row, slots shown, locked, folded; point once moved.
	bar = { columns = 12, slots = 10, locked = false, folded = false },
	minimap = {}, -- LibDBIcon-style db of the minimap button: minimapPos (degrees), hide (UI/MinimapButton.lua)
	panel = {
		-- point = { point, relativePoint, x, y }, width, height (filled when the player moves/resizes)
		collapsed = {}, -- category id -> true when folded in the "All" tab
	},
	favorites = { "WAVE", "BOW", "DANCE", "CHEER", "THANK", "LAUGH", "SALUTE", "SIT", "HELLO", "BYE" },
	hidden = {}, -- key -> true: kept out of the Animated, Voice and All tabs (Core/Usage.lua)
	-- Wheel 1 starts with the first 8 default favorites; wheels 2-4 are created when the player assigns to them.
	wheels = {
		{ size = 8, slots = { "WAVE", "BOW", "DANCE", "CHEER", "THANK", "LAUGH", "SALUTE", "SIT" } },
	},
	-- Custom emotes (Core/Custom.lua). Ids are never reused; favorites and wheels refer to "custom:<id>".
	custom = { nextId = 1, list = {} },
	debug = {},
}

-- Per-character data (PantomimeCharDB).
ns.CHAR_DB_DEFAULTS = {
	recent = {},
	usage = {},
	profile = "Default",
}

-- MIGRATIONS[n] upgrades a database from version n - 1 to version n.
local MIGRATIONS = {
	-- v2 (Phase 2): v1 saved an empty wheel list, which defaults never refill (lists are not merged).
	[2] = function(db)
		if type(db.wheels) ~= "table" or next(db.wheels) == nil then
			db.wheels = ns.DeepCopy(ns.DB_DEFAULTS.wheels)
		end
	end,
}
local CHAR_MIGRATIONS = {}

local function DeepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value) do
		copy[k] = DeepCopy(v)
	end
	return copy
end
ns.DeepCopy = DeepCopy

-- A table with a [1] entry is treated as a list: it is copied when missing but never merged,
-- so items the player removed (e.g. a default favorite) do not come back.
local function IsList(t)
	return t[1] ~= nil
end

--- Fills keys that are nil in `target` with copies of `defaults`. Existing values are never replaced.
local function ApplyDefaults(target, defaults)
	for key, defaultValue in pairs(defaults) do
		local current = target[key]
		if current == nil then
			target[key] = DeepCopy(defaultValue)
		elseif type(current) == "table" and type(defaultValue) == "table" and not IsList(defaultValue) then
			ApplyDefaults(current, defaultValue)
		end
	end
	return target
end
ns.ApplyDefaults = ApplyDefaults

--- Runs every migration step between the stored version and `targetVersion`.
--- A brand-new (empty) table skips migrations. A table from a newer addon version is left untouched.
local function Migrate(db, targetVersion, steps)
	if next(db) == nil then
		db.version = targetVersion
		return db
	end
	local from = tonumber(db.version) or 0
	if from >= targetVersion then
		return db
	end
	for version = from + 1, targetVersion do
		local step = steps[version]
		if step then
			step(db)
		end
		db.version = version
	end
	return db
end

function ns.MigrateDB(db)
	return Migrate(db, ns.DB_VERSION, MIGRATIONS)
end

function ns.MigrateCharDB(db)
	return Migrate(db, ns.CHAR_DB_VERSION, CHAR_MIGRATIONS)
end

--- Prepares one SavedVariables table: migrate first (renames/moves), then fill defaults.
function ns.PrepareDB(db, isCharDB)
	if type(db) ~= "table" then
		db = {}
	end
	if isCharDB then
		ns.MigrateCharDB(db)
		ApplyDefaults(db, ns.CHAR_DB_DEFAULTS)
	else
		ns.MigrateDB(db)
		ApplyDefaults(db, ns.DB_DEFAULTS)
	end
	return db
end

--- Empties a SavedVariables table in place and fills it with fresh defaults. The table itself is
--- kept, so every reference to it (ns.db, the client's global) stays valid.
function ns.ResetDB(db, isCharDB)
	for key in pairs(db) do
		db[key] = nil
	end
	return ns.PrepareDB(db, isCharDB)
end

--- Called once on ADDON_LOADED, when the client has restored the SavedVariables globals.
function ns.InitDatabases()
	PantomimeDB = ns.PrepareDB(PantomimeDB, false)
	PantomimeCharDB = ns.PrepareDB(PantomimeCharDB, true)
	ns.db = PantomimeDB
	ns.charDB = PantomimeCharDB
end

local PRINT_PREFIX_COLOR = { r = 1, g = 0.82, b = 0 }

--- Prints one line to the default chat frame, prefixed with the addon title.
function ns.Print(message)
	local color = CreateColor(PRINT_PREFIX_COLOR.r, PRINT_PREFIX_COLOR.g, PRINT_PREFIX_COLOR.b)
	DEFAULT_CHAT_FRAME:AddMessage(color:WrapTextInColorCode(ns.L.ADDON_TITLE .. ":") .. " " .. tostring(message))
end
