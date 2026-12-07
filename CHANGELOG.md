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
- Custom emotes: a game emote and/or an `/e` line with `%t` (target), `%n` (your name) and `%f` (first
  name), plus a line for when you have no target (otherwise the sentences with `%t` are left out).
  Written in an editor beside the panel (+ in the title bar, `/panto new`, or "New custom emote with
  this..." on any emote) with a live preview. New "Custom" tab; custom emotes also show in search, in
  their category under "All", and can be favorites, shortcuts and wheel slots.
- Step sequences: each press runs the next step (emote and text); the row shows "next: step 2/4" and the
  sequence starts over after a few idle seconds.
- Animation sequences: one press sends the first step's text and plays every emote with pauses
  (1-10 s). Text after a pause is never sent (WoW needs a click or key press for it) and the editor says
  so in amber. A bar at the top shows the progress; ESC, a click on it, `/panto stop` or any other emote
  stops it, and it stops by itself if the game refuses an emote.
- Export and import (share button in the title bar, `/panto export`, `/panto import`): custom emotes,
  favorites and wheels as readable JSON to paste anywhere. Imports are validated and never run as code;
  custom emotes are added, favorites and wheels are replaced.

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
