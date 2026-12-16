# Pantomime

Every emote in **World of Warcraft: Forever** one or two clicks away: a searchable panel, radial wheels,
favorite hotkeys, custom roleplay emotes and sequences. Localized, dependency-free and 100 % free.

[Leer en español](README.es.md)

<p align="center">
  <img src="docs/images/panel.png" alt="Emote panel in grid view, All tab" width="360">
  <img src="docs/images/wheel.png" alt="Radial emote wheel" width="280">
</p>
<p align="center">
  <img src="docs/images/editor.png" alt="Custom emote editor beside the panel, with live preview" width="640">
</p>
<p align="center">
  <img src="docs/images/preview.png" alt="Favorites tab with the animated preview and an emote tooltip" width="560">
</p>

## Features

- **Every emote, in your language.** The list is read from the game client itself, so new emotes appear
  on their own and names, aliases and commands match your client. Emotes are grouped by role categories
  (Greetings, Friendly, Laughter & fun, Emotions, Romance, Hostile, Actions, Postures, Combat & group).
- **Search as you type** over names and aliases; Enter performs the first match.
- **Tabs**: Favorites, Recent, Animated, Voice, All (collapsible categories) and Custom. Icons mark
  animated, voice and sequence emotes (always an icon, never color alone). Hide the emotes you never use
  from the lists (right-click); search still finds them.
- **List or grid**: rows with commands and aliases, or a grid of tiles that fits more emotes on screen.
  Every emote has its own icon.
- **Full keyboard control**: arrows to move, Enter to perform, 1-9 for the numbered rows, Shift+Enter or
  Shift+click to keep the panel open, ESC to close.
- **Target aware**: the header shows your target, and emotes are aimed at it. Favorite hotkeys and wheels
  aim at the player under the mouse instead, when there is one.
- **Emote wheels**: up to 4 radial wheels with 4 to 12 slots each. Hold the key, aim, release. Or switch
  to click to confirm.
- **Favorite hotkeys**: bind keys to your first 10 favorites (Options > Keybindings > Pantomime). Drag
  favorites to reorder them.
- **Emote bar** (optional): your favorites as buttons that stay on screen, like an action bar. Pick its
  layout and number of slots, move it, lock it or fold it into a small tab.
- **Custom emotes**: a game emote and/or an `/e` line with `%t` (target), `%n` (your name) and `%f`
  (first name), with a separate line for when you have no target. Give it up to 5 lines and each use
  picks one at random. Pick your own icon and category.
- **Sequences**: step sequences (each press runs the next step) and animation sequences (one press plays
  several emotes with pauses).
- **Animated preview** (experimental): hover an emote to see your own character play it.
- **Share**: export custom emotes, favorites and wheels as readable text and paste it in Discord.
  Imports are validated and never run as code.
- **Native options** (Options > AddOns > Pantomime), a minimap button, a chat button, an optional floating
  button and the Addon Compartment entry. When another addon has loaded LibDBIcon (BigWigs, Atlas,
  LuckyoneUI...), the minimap button is a LibDBIcon button, so minimap button collectors (LuckyoneUI,
  NaowhForever...) gather it and LibDataBroker bars list it.
- Languages: English, Spanish (Spain and Latin America), Brazilian Portuguese, German, French and Russian.

## What it does and does not do

| Pantomime does | Pantomime does not |
| --- | --- |
| Perform an emote when you click, press a key or type a command | Emote on its own, on a timer or in reaction to events |
| Play the emotes of a sequence you started, with pauses of at least 1 s | Loop emotes or repeat anything without you |
| Send your `/e` text right after your click or key press | Send `/e` text after a pause (WoW does not allow it) |
| Keep its own rate limit on top of the server's | Use secure buttons, bundle libraries or send hidden network messages |
| Store everything in your SavedVariables | Read anything from combat, or other players' data beyond the name of the one you aim at |

### Why can't the `/e` text come after a pause?

WoW only lets addons send chat text right after a click or a key press (a "hardware event"). Game emotes
like `/wave` can be played by a sequence after a pause, but custom `/e` text can only be sent by the step
you press. The editor warns you in amber when a line of text would not be sent.

### Why do emotes not work in battlegrounds?

WoW blocks the emotes of addons in PvP matches and may do it in other instances. Pantomime tells you in
chat when that happens and suggests typing the command yourself, e.g. `/wave`.

## Commands

| Command | What it does |
| --- | --- |
| `/panto` or `/pmime` | Open or close the panel |
| `/panto <emote>` | Perform an emote or a custom emote by name, e.g. `/panto dance` |
| `/panto wheel <1-4>` | Open a wheel |
| `/panto wheels` | Choose the emotes of each wheel |
| `/panto wheelmode` | Switch wheels between hold-and-release and click to confirm |
| `/panto new` | Write a custom emote or sequence |
| `/panto export` / `/panto import` | Share custom emotes, favorites and wheels |
| `/panto stop` | Stop a playing sequence |
| `/panto preview` | Turn the animated preview on or off |
| `/panto bar` | Show or hide the emote bar |
| `/panto chatbutton` / `/panto button` | Show or hide the chat button / floating button |
| `/panto minimap` | Show or hide the minimap button |
| `/panto config` | Open the options |
| `/panto reset` | Reset the panel position, size and scale |
| `/panto debug` | Show and save diagnostic information (useful for bug reports) |
| `/panto help` | List the commands |

## Versions

Pantomime follows [Semantic Versioning](https://semver.org/) from its first public release, 1.0.0:
MAJOR for changes that break saved data or remove features, MINOR for new features, PATCH for fixes.
See the [changelog](CHANGELOG.md).

## Bug reports

Open an issue on [GitHub](https://github.com/tyndorael/pantomime/issues) with what you did, what
happened, your client language and the output of `/panto debug`.

## Support the project

Pantomime is and will stay completely free, with every feature for everyone. If you want to support its
development, you can do it here, outside the game:

<!-- Add the donation links before the release (also in .github/FUNDING.yml):
- [GitHub Sponsors](https://github.com/sponsors/<user>)
- [Ko-fi](https://ko-fi.com/<user>)
-->

## Development

See [CLAUDE.md](CLAUDE.md) for the technical rules. Lint with `luacheck .`, test with `busted`, format
with `stylua .`. Emote data is generated with `Tools/gen_emote_flags.lua` and theme textures with
`node Tools/gen_media.js`.

Releases: pushing a `vX.Y.Z` tag runs the [BigWigs packager](https://github.com/BigWigsMods/packager),
which uploads to CurseForge and Wago.

## License

[MIT](LICENSE)

Bundled fonts in `Media/Fonts` are under the SIL Open Font License 1.1 (license files next to them):
[Inter](https://github.com/rsms/inter), [Space Grotesk](https://github.com/floriankarsten/space-grotesk)
and [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono).
