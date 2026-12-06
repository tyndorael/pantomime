# CLAUDE.md — Pantomime

Emote menu addon for **World of Warcraft: Forever** (Blizzard's official "Classic+", client codename
"Camelot", `WOW_PROJECT_ID == WOW_PROJECT_CAMELOT`). The full product brief lives in the user's
`PROMPT_Pantomime_Claude_Code.md`; this file is the condensed rule set every session must follow.

## How to work

- Work **phase by phase** (Phase 0 scaffolding → 1 catalog/panel → 2 bindings/wheels → 3 custom
  emotes/sequences → 4 data/preview → 5 polish/release). At the end of each phase: run lint + tests,
  summarize, list what to test in game, and **wait for the user's confirmation**.
- Talk to the user in **Spanish**. Code, comments, identifiers and commit messages in **English**.
  Every player-visible string goes through the locale table `L` (`Locales/`).
- **Never invent** API functions, events, templates or atlases. Unsure → `-- TODO(verify)` and check
  against the Blizzard UI source of the `forever` branch (and the `hated-wow-mcp` MCP when available;
  the MCP does not flag unknown functions for the `forever` flavor, so **the UI source wins**).

### Reference UI source

`ref/wow-ui-source` is a blobless clone of `Gethe/wow-ui-source`, branch `forever` (git-ignored).
Read single files with `git show`; **never** `git grep` the whole repo (it downloads every blob):

```bash
git -C ref/wow-ui-source ls-tree -r --name-only HEAD | grep -i <name>
git -C ref/wow-ui-source show HEAD:Interface/AddOns/<path>
```

TOCs there use `[Family]` = `Mainline` and `[Game]` = `Camelot` with `[AllowLoadGameType camelot]`;
when a `Camelot/` override exists, it is what Forever runs.

## Forever technical rules (hard)

- Client is a **Mainline (retail) branch derived from 12.1.5**, not Classic Era 1.15: use the modern
  `C_*` API. `## Interface: 16001` (verify in game: `/dump select(4, GetBuildInfo())`).
- All Midnight addon restrictions (secret values) apply. Pantomime reads nothing from combat.
- `require` is renamed to `import`. Trial accounts cannot send addon messages (we don't use them).
- **Emote catalog** is built exactly like `ChatFrameUtil.ImportEmoteTokensToHash()`: for
  `i = 1..MAXEMOTEINDEX`, token `_G["EMOTE"..i.."_TOKEN"]`, localized commands
  `_G["EMOTE"..i.."_CMD"..j]` for `j = 1, 2, …`. Group by token; first CMD = main name, rest = aliases.
  **Never hardcode the emote list.** `EmoteList` / `TextEmoteSpeechList`
  (`Blizzard_ChatFrameBase/Mainline/ChatEmoteConstants.lua`) seed the "animated"/"voice" flags.
- **Perform**: `C_ChatInfo.PerformEmote(emoteName [, targetName [, suppressMoveError]])`.
  `DoEmote` was removed in 12.0.0 — never use it. Docs call the return `success`, Blizzard's chat code
  treats it as `restricted`: handle defensively, confirm in game. Docs mark it `HasRestrictions`.
  Omit `targetName` to hit the current target (unit IDs like `"target"` misbehave with NPCs).
  Use `suppressMoveError` for posture emotes (SIT/STAND/SLEEP/KNEEL).
- **Free text `/e`**: `C_ChatInfo.SendChatMessage(text, "EMOTE", languageID, target)`. Outside
  instances it **requires a hardware event** → send it **synchronously inside the click/key handler**.
  Never from `C_Timer`, `OnUpdate`, queues or events.
- Token emotes have a ~0.25 s server throttle; whether they need a hardware event is decided by the
  Phase 1 in-game test (`/panto test`). Add our own rate limit on top.
- **No secure buttons** (`SecureActionButtonTemplate`) unless the test proves they are required.

## Blizzard policy / monetization (non-negotiable)

- 100 % free: no premium features, no ads, no donor-only icons or wheels.
- **No donation requests in game**: no text, button, URL, popup or chat line, not even in "About".
  Never read `X-Donate` to show it. Donation links only on CurseForge/Wago donation fields,
  `README.md` and `.github/FUNDING.yml`.
- Readable, unobfuscated source. MIT license.
- No spam: never loop emotes, never emote automatically, own rate limit besides the server throttle.

## UI rules (native Blizzard look, "enhance, don't replace")

- Main panel inherits `ButtonFrameTemplate` (verified in `forever`: `PortraitFrameTemplate`,
  `ButtonFrameTemplate`, `ButtonFrameTemplate_HideButtonBar`, `SetTitle`, `SetPortraitToAsset`).
  Movable with saved position (`SetDontSavePosition(true)`, we store it ourselves), ESC closes via
  `UISpecialFrames`, resizable with bounds, scale 80–130 %, optional "open at cursor".
- Tabs: `TabSystemTemplate`/`TabSystemOwnerMixin` (loaded for camelot). Lists: **ScrollBox +
  DataProvider** only (no `FauxScrollFrame`, no `UIDropDownMenu`). Context menus: `MenuUtil`.
  `SearchBoxTemplate` with auto-focus; Enter runs the first match. Full keyboard navigation.
- Flags for animation/voice/sequence use an **icon in addition to color**. Tooltips via `GameTooltip`
  (`GameTooltip_SetTitle`, `GameTooltip_AddInstructionLine`). Fonts `GameFontNormal`/`Highlight`,
  colors via `CreateColor`. Atlases only after verifying they exist.
- Settings: native Settings API. Bindings: `Bindings.xml`. Addon Compartment via TOC
  (`AddonCompartmentFunc`, `…OnEnter`, `…OnLeave`, `IconTexture`/`IconAtlas`). No LibDBIcon, zero
  libraries. Slash `/panto` (alias `/pmime`).
- Performance: catalog once at `PLAYER_LOGIN`, UI built lazily on first open, no `OnUpdate` except
  the open wheel. Target < 300 KB memory idle, 0 errors with `/console scriptErrors 1`.

## Code rules

- Everything `local`; share through `local addonName, ns = ...`. **Zero globals** except
  SavedVariables, slash command entries, binding names and Addon Compartment callbacks (all declared
  in `.luacheckrc`).
- `PantomimeDB` (account: favorites, wheels, custom emotes, settings, debug) and `PantomimeCharDB`
  (per character: recents, usage, profile). `version` + incremental `Migrate`; defaults only fill
  `nil` keys (lists are never merged).
- Favorites, wheels and bindings store **tokens** (`"DANCE"`), never localized names. Custom emotes
  use our own stable IDs.
- Pure-logic modules (`Catalog`, `Custom`, sequence planning, DB defaults/migrations) never call the
  WoW API at load time: they take tables and return results, so `busted` can test them.
- **`Core/Performer.lua` is the only gateway to chat** (`Performer:Emote(token, opts)`,
  `Performer:Text(text, opts)`). `Text` requires `opts.fromHardwareEvent = true`; otherwise outside
  instances it refuses and warns once.
- Hide emotes that come back restricted or fail; record them in `PantomimeDB.debug.restricted`.

## Layout

```
Pantomime.toc  Bindings.xml (calls the global Pantomime_OnBinding; labels set in UI/Bindings.lua)
Locales/   enUS.lua (base) + esES esMX ptBR deDE frFR (override only when GetLocale() matches)
Core/      Init.lua (ns, DB defaults/migrations)  Events.lua (dispatcher + lifecycle, builds the catalog)
           Catalog.lua (pure)  Usage.lua (pure: recents, counts, favorites)  Performer.lua (chat gateway)
           Diagnostics.lua (/panto debug, /panto test)  Commands.lua (slash + Addon Compartment)
           Wheels.lua (pure: wheel data + slot geometry)  Custom/Sequence (Phase 3)
UI/        Panel.lua  EmoteButton.lua (rows)  Bindings.lua  Wheel.lua (radial)  ChatButton.lua  TestPanel.lua
           (+ Preview, Editor, Settings… in later phases)
Data/      Categories.lua, EmoteFlags (generated, Phase 4), Icons — enrichment only
Tools/     gen_emote_flags.lua (Phase 4), syntax_check.lua
tests/     busted specs (*_spec.lua); fixtures/forever_tokens.lua = real token list of the forever build
```

## Open questions (decided by the in-game `/panto test`)

- `C_ChatInfo.PerformEmote` return: we follow Blizzard's chat code (`true` = restricted) behind
  `ns.PERFORM_EMOTE_RETURNS_RESTRICTED`. **Confirmed in game (build 71139, open world, out of combat):
  it returns `false` when the emote works**, so `false` is not a failure. What `true` looks like is not
  observed yet; restricted tokens stay recorded/dimmed, **not hidden**.
- **Confirmed:** `PerformEmote` works from a 1 s `C_Timer` out of combat (no hardware event needed there).
  Still open: `/e` text from a timer, and both kinds in combat and in instances. These decide animation
  sequences (Phase 3) and wheels in combat (Phase 2).
- `/panto test` echo check: the emotes and the `/e` line showed in chat, but the test reported "no echo"
  for all of them. Since then each test stores the raw `CHAT_MSG_TEXT_EMOTE`/`CHAT_MSG_EMOTE` sender and
  GUID it saw (`debug.tests[n].echoes`, `debug.recentEchoes`) and matches by GUID first; check the
  next SavedVariables before trusting echo-based results.
- Confirmed facts from `/panto debug`: `## Interface: 16001`, `WOW_PROJECT_ID` 18, `MAXEMOTEINDEX` 628,
  257 tokens / 325 commands. `DoEmote` still exists in Forever, but we never call it.
- Atlases `friendslist-favorite` and `voicechat-icon-speaker` come from the forever UI source but are
  not yet seen in game.

## Tooling

- Lint: `luacheck .` (config `.luacheckrc`). Tests: `busted` (config `.busted`). Format: `stylua .`.
- Local Windows box: StyLua works; LuaJIT is installed but **blocked by Windows Smart App Control**
  and there is no C compiler, so luacheck/busted do not run locally yet. CI
  (`.github/workflows/lint.yml`, Ubuntu) runs both. `stylua --check .` doubles as a local parse check.
  Where Lua runs: `lua Tools/syntax_check.lua $(git ls-files "*.lua")`.
- Addon frames closed through `HideUIPanel` stay open in combat (`CheckProtectedFunctionsAllowed`):
  use `onCloseCallback` / direct `:Hide()` for our own frames.
- Release: push tag `vX.Y.Z` → `BigWigsMods/packager@v2` (CurseForge + Wago). Version comes from
  `@project-version@` in the TOC.
