-- Base locale. Every player-visible string lives here; other locale files only override keys.
local _, ns = ...

-- Missing keys fall back to the key itself so an untranslated string is visible instead of an error.
local L = setmetatable({}, {
	__index = function(_, key)
		return key
	end,
})
ns.L = L

L.ADDON_TITLE = "Pantomime"
L.YES = "yes"
L.NO = "no"
L.AND_MORE = "(+%d more)"

-- Panel
L.TAB_FAVORITES = "Favorites"
L.TAB_RECENT = "Recent"
L.TAB_ANIMATED = "Animated"
L.TAB_VOICE = "Voice"
L.TAB_ALL = "All"
L.TARGET_LABEL = "Target:"
L.NO_TARGET = "none"
L.EMPTY_FAVORITES = "No favorites yet.\nRight-click any emote to add it."
L.EMPTY_RECENT = "Emotes you use will show up here."
L.EMPTY_LIST = "Nothing to show."
L.EMPTY_SEARCH = 'No emote matches "%s".'
L.EMPTY_NOT_READY = "The emote list is not loaded yet."

-- Categories (Data/Categories.lua)
L.CATEGORY_GREETINGS = "Greetings"
L.CATEGORY_FRIENDLY = "Friendly"
L.CATEGORY_FUN = "Laughter & fun"
L.CATEGORY_EMOTIONS = "Emotions"
L.CATEGORY_ROMANCE = "Romance"
L.CATEGORY_HOSTILE = "Hostile"
L.CATEGORY_ACTIONS = "Actions"
L.CATEGORY_POSTURES = "Postures"
L.CATEGORY_GROUP = "Combat & group"
L.CATEGORY_OTHER = "Other"

-- Tooltip and flags
L.TOOLTIP_ALIASES = "Also: %s"
L.TOOLTIP_CLICK = "Click: perform"
L.TOOLTIP_SHIFT_CLICK = "Shift-click: perform and keep the panel open"
L.TOOLTIP_RIGHT_CLICK = "Right-click: options"
L.FLAG_ANIMATED = "Animated"
L.FLAG_VOICE = "Voice"
L.FLAG_FACTION_ONLY = "%s only"
L.FLAG_RESTRICTED = "The game refused this emote last time."
L.FACTION_ALLIANCE = "Alliance"
L.FACTION_HORDE = "Horde"

-- Context menu
L.MENU_ADD_FAVORITE = "Add to favorites"
L.MENU_REMOVE_FAVORITE = "Remove from favorites"
L.MENU_MOVE_UP = "Move up"
L.MENU_MOVE_DOWN = "Move down"
L.MENU_PUT_IN_CHAT = "Put command in chat box"

-- Performing
L.EMOTE_RESTRICTED = "The game did not allow %s right now."
L.EMOTE_FAILED = "%s failed. Type /panto debug and report it."
L.WARN_TEXT_NEEDS_HARDWARE = "Emote text can only be sent right after a click or key press. It was not sent."

-- Addon Compartment
L.COMPARTMENT_LEFT_CLICK = "Click to open or close the emote panel."

-- Slash commands
L.SLASH_HELP_HEADER = "Commands:"
L.SLASH_HELP_TOGGLE = "/panto - open or close the emote panel"
L.SLASH_HELP_EMOTE = "/panto <emote> - perform an emote by name, e.g. /panto dance"
L.SLASH_HELP_DEBUG = "/panto debug - show and save diagnostic information"
L.SLASH_HELP_TEST = "/panto test - open the in-game test window"
L.SLASH_HELP_STOP = "/panto stop - stop a running test"
L.SLASH_HELP_RESET = "/panto reset - reset the panel position, size and scale"
L.SLASH_HELP_HELP = "/panto help - show this list"
L.SLASH_UNKNOWN = 'Unknown command or emote "%s". Type /panto help.'
L.PANEL_RESET_DONE = "Panel position, size and scale reset."
L.NOTHING_TO_STOP = "Nothing is running."

-- /panto debug
L.DEBUG_HEADER = "Diagnostics:"
L.DEBUG_BUILD = "Version %s, build %s, interface %s"
L.DEBUG_PROJECT = "WOW_PROJECT_ID %s, MAXEMOTEINDEX %s"
L.DEBUG_COUNTS = "%d emotes, %d commands"
L.DEBUG_NO_COMMANDS = "Tokens without commands: %s"
L.DEBUG_UNCATEGORIZED = "Without category (%d): %s"
L.DEBUG_API = "PerformEmote %s, SendChatMessage %s, EmoteList %s, TextEmoteSpeechList %s, "
	.. "hash_EmoteTokenList %s, DoEmote %s"
L.DEBUG_LAST_RETURN = "Last PerformEmote return: %s"
L.DEBUG_SAVED = "Saved in PantomimeDB.debug (WTF\\Account\\<account>\\SavedVariables\\Pantomime.lua after /reload)."

-- /panto test
L.TEST_TITLE = "Pantomime test"
L.TEST_WARNING = "These tests really emote and send a short /e line. Use them somewhere quiet, without a "
	.. "target. Repeat each case in combat (training dummy) and inside an instance. Results are printed in "
	.. "chat and saved for /panto debug."
L.TEST_CASE_EMOTE_CLICK = "Emote (click)"
L.TEST_CASE_EMOTE_TIMER = "Emote (1 s timer)"
L.TEST_CASE_TEXT_CLICK = "/e text (click)"
L.TEST_CASE_TEXT_TIMER = "/e text (1 s timer)"
L.TEST_ALL_BUTTON = "Test all emotes"
L.TEST_STOP_BUTTON = "Stop"
L.TEST_STATUS_IDLE = "Pick a test."
L.TEST_TEXT_LINE = "waves. (Pantomime test)"
L.TEST_RESULT_LINE = "%s: %s (combat: %s, instance: %s, return: %s)"
L.TEST_OUTCOME_SUCCESS = "success"
L.TEST_OUTCOME_NO_ECHO = "no chat echo (blocked?)"
L.TEST_OUTCOME_BLOCKED = "blocked"
L.TEST_OUTCOME_ERROR = "error"
L.TEST_OUTCOME_SUPERSEDED = "replaced by a newer test"
L.TEST_ALL_STARTED = "Testing %d emotes, one per second (about %d min). /panto stop cancels."
L.TEST_ALL_PROGRESS = "Testing all emotes: %d / %d"
L.TEST_ALL_SUMMARY = "Tested %d of %d: %d ok, %d without echo, %d errors."
L.TEST_ALL_NO_ECHO = "Without echo: %s"
L.TEST_ALL_RESTRICTED = "Refused by the game: %s"
L.TEST_ALL_ERRORS = "Errors: %s"
