-- Emote glyphs (enrichment only). Pantomime draws its own monochrome glyphs (Media/Textures/Glyph*.tga,
-- made by Tools/gen_media.js) so icons match the Nocturne look instead of Blizzard ability art.
-- Every token of Data/Categories.lua has a glyph of its own, Glyph_<TOKEN>.tga (Tools/emote_glyphs.js); a
-- token this version does not know yet falls back to a category glyph.
local _, ns = ...

ns.Data = ns.Data or {}

-- Category glyphs, in the order the custom emote editor offers them. Each has a locale key ICON_<NAME>.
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

--- Glyph name (texture "Glyph" .. name) for a token in a category: the token's own, else the category's.
function ns.Data.IconFor(token, category)
	if token and ns.Data.Categories[token] then
		return "_" .. token
	end
	return ns.Data.CATEGORY_ICONS[category] or ns.Data.CATEGORY_ICONS.OTHER
end
