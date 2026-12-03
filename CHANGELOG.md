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
