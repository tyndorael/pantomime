-- Roleplay categories for emote tokens (enrichment only: the catalog itself comes from the client).
-- Tokens not listed here appear under OTHER, and /panto debug lists them for the next version.
-- Seed inspired by Quick RP and EzEmote groupings. Each token must appear at most once.
local _, ns = ...

ns.Data = ns.Data or {}

-- Display order. Each id has a locale key CATEGORY_<id>.
ns.Data.CATEGORY_ORDER = {
	"GREETINGS",
	"FRIENDLY",
	"FUN",
	"EMOTIONS",
	"ROMANCE",
	"HOSTILE",
	"ACTIONS",
	"POSTURES",
	"GROUP",
	"OTHER",
}

-- stylua: ignore
ns.Data.CATEGORY_MEMBERS = {
	GREETINGS = {
		"BECKON", "BOW", "BYE", "CURTSEY", "GREET", "HAIL", "HELLO", "INTRODUCE", "NOD", "SALUTE", "WAVE",
		"WELCOME",
	},
	FRIENDLY = {
		"AGREE", "AMAZE", "APOLOGIZE", "APPLAUD", "AWE", "CALM", "CHEER", "CLAP", "COMFORT", "COMMEND",
		"CONGRATULATE", "ENCOURAGE", "GOLFCLAP", "HIGHFIVE", "HUG", "HUZZAH", "IMPRESSED", "LUCK", "MAGNIFICENT",
		"OFFER", "PAT", "PET", "PITY", "PRAISE", "PROMISE", "PROUD", "SOOTHE", "THANK", "TRUCE", "YW",
	},
	FUN = {
		"BARK", "BOGGLE", "BOOP", "BOUNCE", "BURP", "CACKLE", "CHICKEN", "CHUCKLE", "DANCE", "FART", "GIGGLE",
		"GUFFAW", "JK", "JOKE", "LAUGH", "MEOW", "MOO", "MOON", "OOPS", "QUACK", "RASP", "ROFL", "SHIMMY",
		"SING", "SNICKER", "TEASE", "TICKLE", "VIOLIN", "WHISTLE", "WHOA",
	},
	EMOTIONS = {
		"ABSENT", "BADFEELING", "BASHFUL", "BLANK", "BLINK", "BLUSH", "BORED", "COLD", "CONFUSED", "COWER",
		"CRINGE", "CRY", "CURIOUS", "DOUBT", "EMBARRASS", "EYEBROW", "FACEPALM", "FIDGET", "FROWN", "GASP",
		"GRIN", "HAPPY", "HEADACHE", "HUNGRY", "IDEA", "JEALOUS", "LOST", "MOURN", "NERVOUS", "PANIC", "PONDER",
		"POUT", "PUZZLE", "REGRET", "ROLLEYES", "SAD", "SCARED", "SHIVER", "SHRUG", "SHUDDER", "SHY", "SIGH", "SMILE",
		"SURPRISED", "SUSPICIOUS", "SWEAT", "THINK", "THIRSTY", "TIRED", "TWIDDLE", "WHINE", "WINCE", "YAWN",
	},
	ROMANCE = {
		"CHARM", "CUDDLE", "FLIRT", "HOLDHAND", "KISS", "LICK", "LOVE", "MASSAGE", "PURR", "SEXY", "WINK",
	},
	HOSTILE = {
		"ANGRY", "BLAME", "BONK", "CHALLENGE", "CROSSARMS", "DISAGREE", "ENEMY", "GLARE", "GLOAT", "GLOWER",
		"GROWL", "HISS", "INSULT", "MOCK", "NO", "OBJECT", "PINCH", "POKE", "PUNCH", "REVENGE", "ROAR", "RUDE",
		"SCOFF", "SCOLD", "SCOWL", "SHAKEFIST", "SHIFTY", "SHOO", "SLAP", "SMACK", "SMIRK", "SNARL", "SNORT",
		"SNUB", "SPIT", "TAUNT", "THREATEN", "VETO", "WARN",
	},
	ACTIONS = {
		"ARM", "BACKPACK", "BEG", "BITE", "BLEED", "BRANDISH", "BREATH", "CHUG", "COUGH", "COVEREARS", "CRACK",
		"DING", "DRINK", "DROOL", "DUCK", "EAT", "EYE", "FAINT", "FLEX", "FLOP", "GAZE", "GROAN", "GROVEL",
		"HICCUP", "LISTEN", "LOOK", "MAP", "MERCY", "MOUNTSPECIAL", "MUTTER", "NOSEPICK", "PEER", "PLEAD",
		"POINT", "POUNCE", "PRAY", "PULSE", "RAISE", "READ", "RUFFLE", "SCRATCH", "SEARCH", "SHOUT", "SIGNAL",
		"SILENCE", "SNAP", "SNEAK", "SNEEZE", "SNIFF", "SQUEAL", "STARE", "SURRENDER", "TALK", "TALKEX", "TALKQ",
		"TAP", "VICTORY", "WORK",
	},
	POSTURES = {
		"KNEEL", "LAYDOWN", "LEAN", "SIT", "SLEEP", "STAND",
	},
	GROUP = {
		"ATTACKMYTARGET", "BRB", "CHARGE", "FLEE", "FOLLOW", "FORTHEALLIANCE", "FORTHEHORDE", "GO", "GOING",
		"HEALME", "HELPME", "HURRY", "INCOMING", "OOM", "OPENFIRE", "READY", "TRAIN", "WAIT",
	},
}

-- token -> category id
local byToken = {}
for category, tokens in pairs(ns.Data.CATEGORY_MEMBERS) do
	for _, token in ipairs(tokens) do
		byToken[token] = category
	end
end
ns.Data.Categories = byToken
