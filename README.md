# Pantomime

Every emote in **World of Warcraft: Forever** one or two clicks away: a searchable panel, radial
wheels, favorite hotkeys, custom roleplay emotes and step-by-step sequences. Localized, dependency-free
and 100 % free.

> Work in progress — Phase 0 (scaffolding). Full documentation, screenshots and the feature list arrive
> with v1.0.

## Usage (current)

- `/panto` or `/pmime` — open or close the panel (ESC also closes it).
- `/panto reset` — reset the panel position and scale.
- Addon Compartment (minimap) — click Pantomime to open or close the panel.

## Development

See [CLAUDE.md](CLAUDE.md) for the technical rules. Lint with `luacheck .`, test with `busted`,
format with `stylua .`.

## License

[MIT](LICENSE)

Bundled fonts in `Media/Fonts` are under the SIL Open Font License 1.1 (license files next to them):
[Inter](https://github.com/rsms/inter), [Space Grotesk](https://github.com/floriankarsten/space-grotesk)
and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono).
