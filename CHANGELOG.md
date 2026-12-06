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

### Fixed

- The client placeholder emote "UNUSED" no longer shows up in the list.
- `/panto test` matches the chat echo by GUID and saves what it saw, so a missed echo can be diagnosed.
