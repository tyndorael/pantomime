# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Starting with the first public release (1.0.0),
versions follow [SemVer](https://semver.org/): MAJOR for changes that break saved data or remove features,
MINOR for new features, PATCH for fixes.

## [Unreleased]

## [1.2.0] - 2026-12-15

### Added

- Emote bar: your favorites as buttons that stay on screen, like an action bar. Turn it on with the new
  button in the panel's title bar, in Options, with `/panto bar`, from the minimap button menu or with a key
  binding. Right-click it to pick the layout (12 × 1, 6 × 2, 4 × 3...), the number of slots (6 to 12), lock
  it, fold it into a small tab or hide it.
  Slot N is favorite N, so it shows that favorite's shortcut key and follows the order of the Favorites tab.
  A new favorite that does not fit makes the bar grow to the next slot count (up to 12).

### Changed

- Every emote has its own icon. Emotes of the same kind used to share one (/wave and /bow both showed a
  hand), so they looked the same in the grid, on the wheels and on the emote bar.

### Fixed

- Where WoW blocks the emotes of addons (battlegrounds and maybe other instances), Pantomime no longer fails
  without a word: a chat line, once per loading screen, says so and suggests typing the command instead.

## [1.1.0] - 2026-12-11

### Added

- Hide emotes you never use: right-click > "Hide from the lists" keeps them out of the Animated, Voice and
  All tabs. Search still finds them (dimmed), and favorites, recents and wheels are not affected. Options
  can show hidden emotes again or unhide them all.
- Random lines for custom emotes: a step can have up to 5 `/e` lines, and each use sends one at random,
  never the same one twice in a row. Add lines with the chips under the text box in the editor; the text
  for "no target" stands in for any of them. Exports and imports keep the lines.
- Aim at the player under the mouse: favorite hotkeys and wheels send the emote (and `%t`) to the player
  under the mouse when you press the key, instead of your target. The wheel shows that player's name in
  mint. On by default; turn it off in Options > Wheels.

### Fixed

- Emotes that WoW Forever does not have yet (13 of them, such as /forthealliance, /quack and /lean) no
  longer look like they work: the game ignored them without a word. They are now hidden from the
  Animated, Voice and All tabs, and their tooltip explains why. Search and "Show hidden emotes" still
  list them, dimmed.

## [1.0.2] - 2026-12-09

### Fixed

- An emote the game refused once (for example in combat) no longer stays dimmed forever: it lights up
  again the next time it works, and an open panel updates right away.

## [1.0.1] - 2026-12-09

### Fixed

- The scroll bars of the panel and the share window use Pantomime's own look (slate track, rounded thumb,
  chevron arrows) instead of Blizzard's gold scroll bar.
- Tooltip hints ("Click: perform", "Right-click: options"...) are mint instead of Blizzard's bright green,
  in every Pantomime tooltip, the minimap button and the Addon Compartment.

## [1.0.0] - 2026-12-08

First public release for World of Warcraft: Forever.

### Added

#### Emote panel

- Every emote read live from the game client, in the client language, with its aliases; new emotes
  appear on their own. Grouped by role categories (Greetings, Friendly, Laughter & fun, Emotions, Romance,
  Hostile, Actions, Postures, Combat & group).
- Tabs: Favorites, Recent, Animated, Voice, All (collapsible categories) and Custom. Flags for animated,
  voice and sequence emotes always use an icon, never color alone.
- Search as you type over names and aliases; Enter performs the first match.
- List view (rows with commands and aliases) or grid view (tiles that reflow to the panel width). Switch
  with the button in the title bar or in the options; the choice is saved.
- Full keyboard control: arrows, Enter, 1-9 for the numbered rows, Shift+Enter or Shift+click to keep the
  panel open, ESC to close.
- Target header: emotes are aimed at your current target.
- Right-click menu on every emote: favorites, favorite shortcuts, wheels, put the command in the chat box,
  new custom emote from it.
- Drag and drop to reorder the Favorites tab, in the list and in the grid; favorite shortcuts follow the
  new order.
- Movable and resizable panel that remembers its position, with scale (80-130 %), "open at cursor" and
  "close after an emote" options.
- Emote glyphs: every row, tile and wheel slot shows a small icon, by emote or by category.
- Animated preview (experimental): hovering an emote shows your character playing it in a card beside
  the panel. `/panto preview` turns it on or off.

#### Wheels and key bindings

- Up to 4 radial emote wheels with 4 to 12 slots. Hold the key, aim and release, or switch to click to
  confirm (`/panto wheelmode`). `/panto wheel <1-4>`.
- Wheel editor in a drawer beside the panel (`/panto wheels`): pick a wheel and a slot, then click emotes
  to fill it.
- Key bindings (Options > Keybindings > Pantomime): toggle the panel, open it at the cursor, 10 favorite
  shortcuts and the 4 wheels.

#### Custom emotes and sequences

- Custom emotes: a game emote and/or an `/e` line with `%t` (target), `%n` (your name) and `%f` (first
  name), plus a line for when you have no target. Own icon and category, live preview in the editor
  (`/panto new`). They work everywhere game emotes do: search, favorites, shortcuts and wheels.
- Step sequences: each press runs the next step and the sequence starts over after a few idle seconds.
- Animation sequences: one press sends the first step's text and plays every emote with pauses of
  1-10 s. Text after a pause is never sent (WoW needs a click or key press for it) and the editor warns
  about it. A progress bar shows the playing sequence; ESC, a click on it, `/panto stop` or any other emote
  stops it.
- Export and import (`/panto export`, `/panto import`): custom emotes, favorites and wheels as readable
  JSON. Imports are validated and never run as code.

#### Buttons, options and languages

- Minimap button (on by default, `/panto minimap`): left-click opens the panel, right-click shows the
  wheels and options, drag it around the minimap (round or square, e.g. ElvUI). When another addon has
  loaded LibDBIcon (BigWigs, Atlas, LuckyoneUI...), it is a LibDBIcon button, so minimap button collectors
  gather it; broker bars list Pantomime as a launcher. Pantomime bundles no library.
- Addon Compartment entry, chat button (`/panto chatbutton`) and optional floating button
  (`/panto button`).
- Options in Options > AddOns > Pantomime (`/panto config`): panel behavior, view, sort by name or by
  use, scale, animated preview, wheels, default pause of sequences, buttons, reset the panel or all data.
- Own visual identity "Nocturne": slate surfaces, soft corners and a mint accent, with bundled OFL fonts
  (Space Grotesk, Inter, JetBrains Mono).
- Languages: English, Spanish (Spain and Latin America), Brazilian Portuguese, German, French and Russian.
  Russian keeps the game font for titles, since the bundled title font has no Cyrillic.

#### Diagnostics

- `/panto debug` prints and saves client, catalog and emote data details (useful for bug reports), and
  `/panto test` checks the game's emote rules in your client.

[Unreleased]: https://github.com/tyndorael/pantomime/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/tyndorael/pantomime/compare/v1.0.2...v1.1.0
[1.0.2]: https://github.com/tyndorael/pantomime/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/tyndorael/pantomime/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/tyndorael/pantomime/releases/tag/v1.0.0
