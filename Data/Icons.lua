-- Emote glyphs (enrichment only). Pantomime draws its own monochrome glyphs (Media/Textures/Glyph*.tga,
-- made by Tools/gen_media.js) so icons match the Nocturne look instead of Blizzard ability art.
-- A token gets its own glyph from ICONS, otherwise the glyph of its category.
local _, ns = ...

ns.Data = ns.Data or {}

-- Every glyph, in the order the custom emote editor offers them. Each has a locale key ICON_<NAME>.
ns.Data.ICON_ORDER = {
	"Hand",
	"Smile",
	"Laugh",
	"Drop",
	"Heart",
	"Bolt",
	"Spark",
	"Seat",
	"Shield",
	"Bubble",
	"Music",
	"Moon",
	"Flag",
}

ns.Data.CATEGORY_ICONS = {
	GREETINGS = "Hand",
	FRIENDLY = "Smile",
	FUN = "Laugh",
	EMOTIONS = "Drop",
	ROMANCE = "Heart",
	HOSTILE = "Bolt",
	ACTIONS = "Spark",
	POSTURES = "Seat",
	GROUP = "Shield",
	OTHER = "Bubble",
}

-- Tokens whose glyph differs from their category's.
-- stylua: ignore
ns.Data.ICONS = {
	DANCE = "Music", SING = "Music", VIOLIN = "Music", WHISTLE = "Music", SHIMMY = "Music",
	SLEEP = "Moon", TIRED = "Moon", YAWN = "Moon", LAYDOWN = "Moon",
	FORTHEALLIANCE = "Flag", FORTHEHORDE = "Flag", CHARGE = "Flag", ATTACKMYTARGET = "Flag",
	LOVE = "Heart", KISS = "Heart", HUG = "Heart",
	CRY = "Drop",
	CHEER = "Spark",
}

--- Glyph name for a token in a category (always returns a glyph).
function ns.Data.IconFor(token, category)
	return ns.Data.ICONS[token] or ns.Data.CATEGORY_ICONS[category] or ns.Data.CATEGORY_ICONS.OTHER
end
