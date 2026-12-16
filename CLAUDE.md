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
  A player **name** is fine (Blizzard's chat edit box passes the typed `/wave Name` text): shortcuts and wheels
  aim at the player under the mouse with `Runner:MouseoverPlayer()` (`settings.mouseoverTarget`), read at the
  key press. Not yet seen in game, nor `Name-Realm` for other realms.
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

## UI rules (own visual identity "Nocturne", design direction A)

- Pantomime has its **own look**, deliberately unlike other emote addons and Blizzard frame art: slate
  surfaces, soft corners, one mint accent. All colors, fonts and shapes come from `UI/Theme.lua`
  (`ns.Theme`); never hardcode a color or a Blizzard frame template look in other files.
  Palette: ground `#0F1216`, surface `#181D24`, raised `#222934`, line `#2E3744`, text `#E8EDF2`,
  muted `#93A0B0`, accent/favorite mint `#5FE3C0`, animated lilac `#A99CFF`, voice coral `#FF8D6E`,
  warning amber `#FFC857` (editor notes, always with a written explanation).
- Fonts: Space Grotesk Bold (display), Inter Regular/SemiBold (body), JetBrains Mono Medium (commands,
  keycaps), bundled under `Media/Fonts` (OFL, license files next to them). `Theme.SetFont` falls back
  to the game font when a file cannot load and on clients whose script they do not cover (CJK; ruRU
  keeps the game font for display text).
- Shapes: white TGA masks in `Media/Textures`, generated by `node Tools/gen_media.js`, tinted with
  `SetVertexColor`. Rounded rectangles (radius 4/8/16) are 9-slice via `SetTextureSliceMargins`
  (margin = radius). Change the script and regenerate; never edit the TGAs by hand.
- Main panel: plain `Frame` with `Theme.CreateBox` + `Theme.CreateShadow` (no `ButtonFrameTemplate`).
  Movable with saved position (`SetDontSavePosition(true)`, we store it ourselves), ESC closes via
  `UISpecialFrames`, resizable with bounds, scale 80–130 %, optional "open at cursor".
- Tabs: own segmented control. Lists: **ScrollBox + DataProvider** only (no `FauxScrollFrame`, no
  `UIDropDownMenu`). Scroll bars: Blizzard's `MinimalScrollBar` for its wiring, always restyled with
  `Theme.SkinScrollBar` (its gold atlases stay at alpha 0, our track/thumb/chevrons on top). Context menus: `MenuUtil`. Own search `EditBox` with auto-focus; Enter runs the
  first match. Full keyboard navigation.
- Flags for animation/voice/sequence use an **icon in addition to color**. Tooltips via `GameTooltip`
  (`GameTooltip_SetTitle`, theme-colored lines). Hint lines ("Click: ...") use `Theme.AddTooltipHint` (mint),
  never `GameTooltip_AddInstructionLine` (Blizzard's fixed green). UI skins such as ElvUI may restyle the
  tooltip frame itself; that is fine.
  Atlases only after verifying they exist. `/panto test` (TestPanel) is a developer tool and keeps
  Blizzard templates.
- Settings: native Settings API. Bindings: `Bindings.xml`. Addon Compartment via TOC
  (`AddonCompartmentFunc`, `…OnEnter`, `…OnLeave`, `IconTexture`/`IconAtlas`). Slash `/panto` (alias `/pmime`).
- Minimap button (`UI/MinimapButton.lua`, on by default, `/panto minimap`; UI addons like ElvUI may hide the
  Addon Compartment). **Zero bundled libraries**, but we use the ones *other* addons loaded, looked up with
  `LibStub(major, true)`: LibDataBroker-1.1 → a `launcher` data object; LibDBIcon-1.0 → it draws the minimap
  button from that object, because most collectors (LuckyoneUI, NaowhForever, WindTools) only gather LibDBIcon
  buttons. Without LibDBIcon we draw our own `PantomimeMinimapButton` (named child of `Minimap`, icon in
  `.icon`/`<name>Icon`, never re-anchored except while dragged on the minimap or on reset; geometry in pure
  `Core/MinimapMath.lua`, shape from the addon-defined `GetMinimapShape`, nil = round). Both share
  `PantomimeDB.minimap` as LibDBIcon's db (`minimapPos`, `hide` mirrors `settings.minimapButton`).
  `/panto debug` prints the mode (`libdbicon`/`own`/`none`).
- Performance: catalog once at `PLAYER_LOGIN`, UI built lazily on first open, no `OnUpdate` except
  the open wheel, an active favorite drag and an active minimap button drag. Target < 300 KB memory idle, 0 errors with `/console scriptErrors 1`.

## Code rules

- Everything `local`; share through `local addonName, ns = ...`. **Zero globals** except
  SavedVariables, slash command entries, binding names and Addon Compartment callbacks (all declared
  in `.luacheckrc`).
- `PantomimeDB` (account: favorites, hidden keys, wheels, custom emotes, settings, debug) and `PantomimeCharDB`
  (per character: recents, usage, profile). `version` + incremental `Migrate`; defaults only fill
  `nil` keys (lists are never merged).
- Favorites, wheels, recents and bindings store **keys**: the token (`"DANCE"`) for game emotes,
  `"custom:<id>"` for custom emotes (ids are never reused). Never localized names. Every list entry has
  `key` and `kind` (`"emote"`/`"custom"`); resolve keys with `ns.Runner:Get(key)` and perform with
  `ns.Runner:Perform(entry, opts)`, which dispatches to Performer and plays sequences.
- Pure-logic modules (`Catalog`, `Custom`, sequence planning, DB defaults/migrations) never call the
  WoW API at load time: they take tables and return results, so `busted` can test them.
- **`Core/Performer.lua` is the only gateway to chat** (`Performer:Emote(token, opts)`,
  `Performer:Text(text, opts)`). `Text` requires `opts.fromHardwareEvent = true`; otherwise outside
  instances it refuses and warns once.
- Hide emotes that come back restricted or fail; record them in `PantomimeDB.debug.restricted`.

## Layout

```
Pantomime.toc  Bindings.xml (calls the global Pantomime_OnBinding; labels set in UI/Bindings.lua)
Locales/   enUS.lua (base) + esES esMX ptBR deDE frFR ruRU (override only when GetLocale() matches)
Core/      Init.lua (ns, DB defaults/migrations)  Events.lua (dispatcher + lifecycle, builds the catalog)
           Catalog.lua (pure)  Usage.lua (pure: recents, counts, favorites)  Performer.lua (chat gateway)
           Diagnostics.lua (/panto debug, /panto test)  Commands.lua (slash + Addon Compartment)
           Wheels.lua (pure: wheel data + slot geometry)  Custom.lua (pure: custom emotes, %t/%n/%f text, random lines)
           Grid.lua (pure: grid stride, rows, Up/Down moves)  MinimapMath.lua (pure: minimap button angle/offset)
           BarLayout.lua (pure: emote bar slots, rows/columns, frame size, short keycaps)
           Sequence.lua (pure: step/chain planning)  Share.lua (pure: JSON export/import, never runs code)
           Runner.lua (key lookup, performs entries, plays chains on C_Timer)
UI/        Theme.lua (palette, fonts, shapes; loads first)  Panel.lua  EmoteButton.lua (rows)
           FavoriteDrag.lua (drag and drop to reorder the Favorites tab; OnUpdate only while dragging)
           EmoteTile.lua (grid tiles; settings.viewMode "list"/"grid")  Bindings.lua
           Wheel.lua (radial)  WheelEditor.lua + Editor.lua (drawers beside the panel, one at a time)
           ShareDialog.lua (export/import)  SequenceToast.lua (playing chain; ESC stops)  ChatButton.lua
           FloatingButton.lua (optional, draggable)  MinimapButton.lua (LibDBIcon when loaded, else own button)
           EmoteBar.lua (optional on-screen bar: slot N = favorites[N] = favorite shortcut N; layout in
           PantomimeDB.bar; refreshes on PANTOMIME_FAVORITES_CHANGED, which Panel fires on every favorite change)
           Settings.lua (Options > AddOns, proxy settings)
           Preview.lua (animated model card on row hover, Phase 4 spike)  TestPanel.lua
Media/     Textures/*.tga (generated)  Fonts/*.ttf + OFL licenses
Data/      Categories.lua  EmoteFlags.lua (generated)  Icons.lua (glyph per token/category) — enrichment only
Tools/     gen_emote_flags.lua (DB2 CSV -> Data/EmoteFlags.lua), gen_media.js (theme textures + glyphs),
           emote_glyphs.js (one drawing per emote token, used by gen_media.js),
           syntax_check.lua
tests/     busted specs (*_spec.lua); fixtures/forever_tokens.lua = real token list of the forever build;
           locale_spec checks every L.KEY exists in enUS and every locale translates all keys with the
           same %s/%d specifiers (ADDON_TITLE, TOAST_PLAYING are the same everywhere)
```

## Game data (Data/EmoteFlags.lua)

- Generated, never edited by hand. Source: wago.tools DB2 CSVs of product `wowf` (Forever), with Retail
  (`wow`) as fallback for tokens Forever's tables lack (marked `retail = true`, listed by `/panto debug`).
  Tables: `EmotesText` (Name = token, EmoteID) → `Emotes` (AnimID, EmoteSpecProc 0 one-shot / 1 stance,
  param = stand state / 2 looping) and `EmotesTextSound` (voice).
- **Confirmed in game:** `retail = true` tokens do nothing in Forever (FORTHEALLIANCE, QUACK, LEAN on an
  Alliance character, FORTHEHORDE on a Horde one), yet `PerformEmote` returns `false` exactly like a
  working emote, so no return value can detect them. `ns.Usage.IsUnavailable(entry)` (`entry.retailOnly`)
  counts them as hidden for the browsing tabs and the dimming, apart from `PantomimeDB.hidden` ("unhide
  all" does not bring them back).
  Regenerate:

  ```bash
  # B = Forever build, R = Retail build (https://wago.tools/api/builds); CSVs go to ref/db2/<build>/ (ignored)
  curl -o ref/db2/$B/EmotesText.csv "https://wago.tools/db2/EmotesText/csv?build=$B"   # + Emotes, EmotesTextSound
  luajit Tools/gen_emote_flags.lua ref/db2/$B $B ref/db2/$R $R
  ```
- Glyphs (`Data/Icons.lua`, `ns.Runner:IconFor(entry)`): every token in `Data/Categories.lua` has its own
  `Media/Textures/Glyph_<TOKEN>.tga`, drawn in `Tools/emote_glyphs.js` (the data spec fails when one is missing
  or two are identical; they must stay readable at 16 px). Unknown tokens fall back to the 13 category glyphs
  `Glyph<Name>.tga`, which have a locale key `ICON_<NAME>` and are the choices for custom emotes (`icon`,
  validated against `ICON_ORDER`).
- Preview (spike): `CreateFrame("PlayerModel")`, `SetUnit("player")`, `SetAnimation(animID)` (reapplied on
  `OnModelLoaded`), replay through `OnAnimFinished` if the model has that script. Postures (stance) have no
  animID and show no card. Created on first hover, `ClearModel` when the panel hides; `/panto preview`
  toggles `settings.showPreview`. **Not yet seen in game.**

## Options and localization

- `UI/Settings.lua` registers a vertical-layout category at `PANTOMIME_READY` with **proxy settings** over
  `ns.db.settings` (never `RegisterAddOnSetting`: "reset all data" refills the same table in place with
  `ns.ResetDB`). Never close or touch Blizzard's `SettingsPanel` from addon code (taint).
- Every new player-visible string: add it to `enUS.lua` **and** the six other locales (the locale spec
  fails otherwise). esMX starts from esES with regional words (mouse, Shift, Enter, agregar, eliminar).
  WoW names addons "Accesorios" in Spanish clients.

## Open questions (decided by the in-game `/panto test`)

- `C_ChatInfo.PerformEmote` return: we follow Blizzard's chat code (`true` = restricted) behind
  `ns.PERFORM_EMOTE_RETURNS_RESTRICTED`. **Confirmed in game (build 71139, open world, out of combat):
  it returns `false` when the emote works**, so `false` is not a failure. What `true` looks like is not
  observed yet; restricted tokens stay recorded/dimmed, **not hidden**.
- **Seen in game (build 71346, battleground):** `PerformEmote` from an addon click returned `nil` (documented
  non-nilable) and did nothing: the Midnight addon restrictions (`C_RestrictedActions`, likely
  `Enum.AddOnRestrictionType.PvPMatch`) block it. Performer returns `Result.BLOCKED`, warns once per loading
  screen (type it in chat instead) and stores `debug.lastBlocked` with the active restriction types; check it
  to confirm which one. Typed chat commands should still work there (Blizzard's untainted edit box): not verified.
- **Confirmed:** `PerformEmote` works from a 1 s `C_Timer` out of combat (no hardware event needed there).
  Still open: `/e` text from a timer, and both kinds in combat and in instances. So animation chains
  (Phase 3) send text only with step 1 (inside the press) and stop at the first refused emote.
- `/panto test` echo check: the emotes and the `/e` line showed in chat, but the test reported "no echo"
  for all of them. Since then each test stores the raw `CHAT_MSG_TEXT_EMOTE`/`CHAT_MSG_EMOTE` sender and
  GUID it saw (`debug.tests[n].echoes`, `debug.recentEchoes`) and matches by GUID first; check the
  next SavedVariables before trusting echo-based results.
- Confirmed facts from `/panto debug`: `## Interface: 16001`, `WOW_PROJECT_ID` 18, `MAXEMOTEINDEX` 628,
  257 tokens / 325 commands. `DoEmote` still exists in Forever, but we never call it.
- **Confirmed in game (screenshots, build 71346):** bundled fonts load (`SetFont` returns truthy on success),
  9-slice corners of `SetTextureSliceMargins` render at radius size, and the TGA logo shows as a LibDBIcon
  icon (the Forever Addon Compartment loads `IconTexture` with the same `SetTexture`). Still unseen:
  `SetFont` returning false for a missing font file (the fallback path).

## Tooling

- Lint: `luacheck .` (config `.luacheckrc`). Tests: `busted` (config `.busted`). Format: `stylua .`.
- Local Windows box: StyLua and LuaJIT work (`luajit Tools/syntax_check.lua $(git ls-files "*.lua")`);
  luacheck/busted are not installed (no C compiler for their rocks). CI (`.github/workflows/lint.yml`,
  Ubuntu) runs both. `stylua --check .` doubles as a local parse check.
- The WoW MCP lint (`wow_lua_lint`) only accepts paths inside the game's AddOns folder; it holds a
  junction `Pantomime` → this repo, so lint `…\_forever_\Interface\AddOns\Pantomime\<file>`.
- Addon frames closed through `HideUIPanel` stay open in combat (`CheckProtectedFunctionsAllowed`):
  use `onCloseCallback` / direct `:Hide()` for our own frames.
- Release: push tag `vX.Y.Z` → `BigWigsMods/packager@v2` (CurseForge + Wago). Version comes from
  `@project-version@` in the TOC. CurseForge project ID `1862602` (`## X-Curse-Project-ID`, upload needs the
  `CF_API_KEY` repo secret); Wago ID `rN4rZAKD` (`## X-Wago-ID`, needs the `WAGO_API_TOKEN` secret).
  Interface `16???` maps to the packager's `forever` game type.
