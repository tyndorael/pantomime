# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses [SemVer](https://semver.org/).

## [Unreleased]

### Added

- Project scaffolding: TOC for WoW: Forever, SavedVariables with migrations, event dispatcher,
  locale tables (enUS base).
- Empty native panel (`/panto`, `/pmime`), closes with ESC, remembers its position.
- Addon Compartment entry.
- Live emote catalog read from the game client (every emote, in the client language, with aliases),
  role categories and animated/voice flags.
- Panel tabs (Favorites, Recent, Animated, Voice, All with collapsible categories), search on names and
  aliases, keyboard control (arrows, Enter, 1-9, ESC), target header, tooltips, right-click menu,
  resizable window.
- `/panto <emote>`, `/panto debug`, `/panto test` (in-game rules check) and `/panto stop`.
- Key bindings (Options > Keybindings > Pantomime): toggle the panel, open it at the cursor,
  10 favorite shortcuts and 4 emote wheels.
- Emote wheels: hold the key, aim, release (or click to confirm with `/panto wheelmode`); 4 to 12 slots,
  filled from the panel's right-click menu (Wheels submenu). `/panto wheel <1-4>`.
- "Favorite shortcut" right-click submenu; shortcut and wheel lines in emote tooltips.
- Chat button (left-click: panel, right-click: wheels); `/panto chatbutton` shows or hides it.

### Changed

- New visual identity "Nocturne": slate surfaces, soft corners and a mint accent instead of Blizzard's
  gold frames. Panel, list rows (keycaps for 1-9, colored icon badges for favorite/animated/voice),
  segmented tabs, search box, wheel, chat button and Addon Compartment icon all use it.
- Bundled fonts (OFL): Space Grotesk for titles, Inter for text, JetBrains Mono for commands and keys.
- Wheel editor: a drawer beside the panel (wheel button in the title bar, "Edit wheels..." in the menus,
  `/panto wheels`). Pick a wheel and a slot, then click emotes in the list to fill it; right-click a slot
  to empty it, change the slot count, try the wheel.
- Wheels opened from a menu, the panel or `/panto wheel` show in the middle of the screen; only the key
  bindings open them at the cursor.

### Fixed

- The client placeholder emote "UNUSED" no longer shows up in the list.
- `/panto test` matches the chat echo by GUID and saves what it saw, so a missed echo can be diagnosed.
