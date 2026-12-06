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
L.TARGET_LABEL = "Target"
L.SEARCH_PLACEHOLDER = "Search emotes... Enter runs the first"
L.PANEL_HINT = "Up/Down select · Enter perform · Shift+Enter keep open · 1-9 quick"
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

-- Key bindings (Options > Keybindings > Pantomime)
L.BINDING_TOGGLE = "Open or close the emote panel"
L.BINDING_TOGGLE_CURSOR = "Open the emote panel at the cursor"
L.BINDING_WHEEL = "Emote wheel %d (hold)"
L.BINDING_FAVORITE = "Favorite emote %d"
L.FAVORITE_EMPTY = "Favorite shortcut %d has no emote. Right-click an emote in the panel > Favorite shortcut."

-- Wheels
L.WHEEL_TITLE = "Wheel %d"
L.WHEEL_EMPTY = "This wheel is empty. Right-click emotes in the panel > Wheels to add them."
L.WHEEL_HINT_HOLD = "Aim and release to perform. Release in the center to cancel."
L.WHEEL_HINT_CLICK = "Left-click to perform. Right-click or ESC to cancel."
L.WHEEL_FULL = "Wheel %d is full. Remove an emote or add slots first."
L.WHEEL_MODE_CLICK = "Wheels now open on key press and perform on click."
L.WHEEL_MODE_HOLD = "Wheels now work by holding the key and releasing on an emote."
L.MENU_SHORTCUT = "Favorite shortcut"
L.MENU_SHORTCUT_N = "Shortcut %d"
L.MENU_SHORTCUT_N_KEY = "Shortcut %d (%s)"
L.MENU_WHEELS = "Wheels"
L.MENU_IN_THIS_WHEEL = "In this wheel"
L.MENU_WHEEL_SLOTS = "Slots"
L.MENU_WHEEL_OPEN = "Open this wheel"
L.MENU_WHEEL_CLEAR = "Empty this wheel"
L.MENU_EDIT_WHEELS = "Edit wheels..."
L.TOOLTIP_SHORTCUT = "Shortcut: %s"
L.TOOLTIP_CLICK_ASSIGN = "Click: put in slot %d of wheel %d"
L.TOOLTIP_SHIFT_CLICK_PERFORM = "Shift-click: perform"

-- Wheel editor (drawer beside the panel)
L.WHEEL_EDITOR_TITLE = "Wheels"
L.WHEEL_EDITOR_BUTTON_TOOLTIP = "Choose the emotes of each wheel"
L.WHEEL_EDITOR_KEY = "Hold %s to open it"
L.WHEEL_EDITOR_NO_KEY = "No key yet: Options > Keybindings > Pantomime"
L.WHEEL_EDITOR_SLOT_N = "SLOT %d"
L.WHEEL_EDITOR_EMPTY_SLOT = "Empty"
L.WHEEL_EDITOR_SLOT_CLICK = "Click: emotes from the list go here"
L.WHEEL_EDITOR_SLOT_RIGHT_CLICK = "Right-click: empty this slot"
L.WHEEL_EDITOR_SLOTS = "Slots"
L.WHEEL_EDITOR_TRY = "Try it"
L.WHEEL_EDITOR_EMPTY = "Empty wheel"
L.WHEEL_EDITOR_HELP = "Pick a slot, then click emotes in the list: each one fills the selected slot and "
	.. "the next empty slot is picked for you. Shift-click an emote to perform it instead."
L.TOOLTIP_IN_WHEELS = "In wheel: %s"

-- Chat button
L.CHAT_BUTTON_LEFT = "Click: open or close the emote panel"
L.CHAT_BUTTON_RIGHT = "Right-click: open a wheel"
L.MENU_OPEN_WHEEL = "Open wheel %d"
L.MENU_HIDE_CHAT_BUTTON = "Hide this button"
L.CHAT_BUTTON_HIDDEN = "Chat button hidden. Type /panto chatbutton to show it again."
L.CHAT_BUTTON_SHOWN = "Chat button shown."

-- Addon Compartment
L.COMPARTMENT_LEFT_CLICK = "Click to open or close the emote panel."

-- Slash commands
L.SLASH_HELP_HEADER = "Commands:"
L.SLASH_HELP_TOGGLE = "/panto - open or close the emote panel"
L.SLASH_HELP_EMOTE = "/panto <emote> - perform an emote by name, e.g. /panto dance"
L.SLASH_HELP_WHEEL = "/panto wheel <1-4> - open a wheel"
L.SLASH_HELP_WHEELS = "/panto wheels - choose the emotes of each wheel"
L.SLASH_HELP_WHEELMODE = "/panto wheelmode - switch wheels between hold-and-release and click to confirm"
L.SLASH_HELP_CHATBUTTON = "/panto chatbutton - show or hide the chat button"
L.SLASH_WHEEL_USAGE = "Usage: /panto wheel <1-4>"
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
L.TEST_ECHO_MISMATCH = "%d emote chat events arrived but none matched you (saved for the report)"
L.TEST_ALL_STARTED = "Testing %d emotes, one per second (about %d min). /panto stop cancels."
L.TEST_ALL_PROGRESS = "Testing all emotes: %d / %d"
L.TEST_ALL_SUMMARY = "Tested %d of %d: %d ok, %d without echo, %d errors."
L.TEST_ALL_NO_ECHO = "Without echo: %s"
L.TEST_ALL_RESTRICTED = "Refused by the game: %s"
L.TEST_ALL_ERRORS = "Errors: %s"
