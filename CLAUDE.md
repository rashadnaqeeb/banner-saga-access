# Banner Saga Access

Commit directly to `main`; no branches.

Screen-reader accessibility mod for **The Banner Saga 1, 2 and 3** (Stoic, Steam
apps 237990, 281640, 485460). One source tree builds a mod for each game.
Target platforms: macOS and Windows (each game is the same Adobe AIR build on both).

## Game facts
- **Engine**: Stoic's own engine, **ActionScript 3 on Adobe AIR** (captive runtime,
  AIR namespace 29). All of a game's code is one SWF: `app.game-saga1.air.swf`
  (`saga2`, `saga3`). The three share most of the engine; games 2 and 3 add
  wave battles, talents, heroic titles and Survival Mode (their classes are in
  game 1's code too, unused), and game 3 adds the Eternal Arena, the Valka
  Spear, ability choices and respec.
- **macOS install**: `~/Library/Application Support/Steam/steamapps/common/tbs/The Banner Saga.app/Contents/Resources`
  (the AIR application directory; `tbs2/The Banner Saga 2.app`,
  `tbs3/The Banner Saga 3.app`). Loose data in `tbs/assets` (zlib-compressed AMF3
  `.json.z` files, PNGs, FMOD banks). `ZenoSaga1.app` next to it is Stoic's editor.
- **Windows install**: `steamapps\common\tbs\win32` is the AIR application
  directory (`The Banner Saga.exe`, a 32-bit captive runtime, the SWF and
  `META-INF`); loose data in `tbs\assets`. Games 2 and 3 match
  (`tbs2\win32\The Banner Saga 2.exe`, `tbs3\win32\The Banner Saga 3.exe`; checked). `build.py` tries
  `<folder>\win32`, then `<folder>`, for the Mac's folder names and the store
  names in every Steam library `libraryfolders.vdf` lists. Set
  `BSA_GAME_DIR_1` (2, 3) if detection fails.
- **No signature check**: a modified SWF or `META-INF/AIR/application.xml`
  launches fine (the `hash` file beside the descriptor isn't checked, on the Mac).
- **NativeProcess works** (`extendedDesktop` profile), which is how speech gets out.
- Main class `GameMainDesktop` → `GameApplicationDesktopAir` → `GuiApplication`;
  its constructor touches `stage`, so it must be constructed with the stage
  already there (see the boot loader below).
- Useful systems seen so far: a console-port gamepad focus system (`GuiGpNav`,
  `GuiGpNavButton`, `LayoutGpNavInfo`, `KeyboardGpDevice`), conversations
  (`engine.saga.convo.ConvoCursor`, `engine.convo.view.ConvoView`), and a dev
  shell (`game.cfg.GameConfigShellCmdManager`). Starling is on (`starling=1`).

## Decompiled reference (gitignored, never commit it)
`tbs-decompiled/`:
- `game-saga1/scripts/` (`game-saga2`, `game-saga3`) — FFDec export of each game
  (~3100 classes, clean).
- `stubs1/` + `game-stubs1.swc` (2, 3) — compile-only stubs the mod builds against.
- `original/` — pristine copies of the SWF and `application.xml` from first contact.
Regenerate with `python3 -I scripts/build.py stubs [games]` after a game update.

## Architecture
1. **Boot loader** (`boot/BsaBoot.as`, built to `<appdir>/bsa/boot.swf`): the
   game's files are never modified except one line of its application
   descriptor (`META-INF/AIR/application.xml`), whose `<content>` names
   `bsa/boot.swf` instead of `app.game-saga<n>.air.swf`. The loader reads the
   game SWF, drops symbol 0 (the root) from its SymbolClass tags so loading it
   defines the game's classes without starting the game, and `loadBytes` it
   into its own application domain. A display object only has `stage` in its
   constructor when a timeline places it, so `build.py boot` adds a second
   frame to the loader placing a symbol bound to `GameMainDesktop`; the loader
   goes to that frame once the classes exist, and the game starts as it
   normally would. The loader's `loaderInfo` is the main one, so the game's
   uncaught-error handler works as before. One loader serves all three games.
2. **Mod SWF** (`src/`, document class `BannerSagaAccess`): loaded from
   `<appdir>/bsa/BannerSagaAccess.swf` into a **child ApplicationDomain**, so it
   sees all game classes and gets fresh classes of its own on every load.
   **Ctrl+Shift+R reloads the mod** without restarting the game.
3. **Speech helper** (`speech/bsa_speech.c`): tiny C program over Prism, started
   by `bsa.core.Speech` via NativeProcess. Line protocol on stdin: `S<text>`
   speak interrupting, `Q<text>` queue, `X` stop. Exits when stdin closes.
   On macOS Prism only has VoiceOver and AVSpeech built in; other screen readers
   ship Prism plugins at `~/Library/Application Support/<app>/prism/lib*PrismPlugin.dylib`,
   which the helper loads (each plugin ranks itself) before picking the best backend.
   On Windows Prism reaches NVDA, JAWS and the rest itself. `bsa_speech.exe` is
   cross-compiled with MinGW-w64 (Homebrew's `mingw-w64` on the Mac, or gcc on
   Windows) against `prism.dll`, which ships next to it; Prism's other DLLs
   (tolk, SRAL...) are shims and aren't needed. Checked in the VM: "ready NVDA".

### Why stubs
The Royale compiler resolves **none** of the game's definitions when given the
game SWF (or an FFDec `-swf2swc` SWC) as a library, and the decompiled source
doesn't compile as-is (embeds, decompiler `§§` artifacts, domain-memory
opcodes) — but every failure is inside a method body or `[Embed]`.
`scripts/make_stubs.py` keeps declarations and blanks bodies; the result
compiles cleanly into `game-stubs.swc`, used as an external library. At runtime
the mod runs against the real classes.

## Toolchain (all in `tools/`, gitignored; `build.py setup` fetches most)
- **FFDec** 26.4.0 (`tools/ffdec/ffdec-cli.jar`) — decompiles the games for `stubs`.
  Its `flashlib/airglobal.swc` is the AIR API library for compiling.
- **Apache Royale** 0.9.12 SWF compiler (`tools/royale/.../lib/mxmlc.jar`,
  `compc.jar`) — Falcon/ASC2-family AS3 compiler. Installed from npm
  (`npm pack @apache-royale/royale-js-swf@0.9.12`). Harman's AIR SDK isn't needed.
- **Prism** v0.18.3 (`tools/prism/`), dynamic `libprism.dylib` / `prism.dll`.
- Java (Homebrew openjdk) and clang.

## Build & deploy
```
python3 -I scripts/build.py mod [games]       # check strings, compile src/ once per game
python3 -I scripts/build.py install [games]   # mod + copy it and the string tables into the games
python3 -I scripts/build.py deploy [games]    # install + boot loader + speech helper, descriptor -> loader
python3 -I scripts/build.py speech            # build the helpers: build/speech/macos, build/speech/windows
python3 -I scripts/build.py sign              # sign the macOS helper (Developer ID) and notarize it
python3 -I scripts/build.py restore [games]   # descriptor back to the game's own SWF (game runs unmodded)
```
Games are 1, 2 and 3; without any, every installed game (`mod`: every game
with stubs). The same source compiles against each game's own stubs with
`CONFIG::SAGA` set to its number and `CONFIG::saga1` to `CONFIG::saga3` for
conditional blocks: anything only one game's API has goes in a
`CONFIG::saga3 { }` block, and `Game.SAGA` tells the games apart at run
time. Always build all three (`mod`) before committing: an API one game
lacks only fails that game's compile.
Mod-only changes: `build.py install`, then Ctrl+Shift+R in game (or
`devcmd.py reload`); no restart. Every build runs `scripts/check_loc.py`
first and fails on string problems (see Localization). A Steam update that
replaces the descriptor starts the game unmodded until the next deploy. In
the game the mod lives in `<appdir>/bsa/`: `boot.swf`,
`BannerSagaAccess.swf`, the speech helper and Prism, and
`locale/<lang>/ui.json` plus that game's `saga<n>.json`.

## Testing without the keyboard
Always start test runs with `python3 -I scripts/devcmd.py launch [game]` (macOS or
Windows, Steam running; the game defaults to 1, and every later command goes to the game
the launch started): the game opens in a window with its sound off (its own `sound=false`
argument) and the mod's speech goes only to the log (`DevMute`, also across mod
reloads). Dev runs must never reach the user's ears or screen reader. The
game's `saga_start=<happening>` argument changes where New Game starts
(`3_vedrfell` reaches a checkpoint save after one conversation; `bk_tutorial_ludin`,
`bk_tutorial_rook` and `bk_battle` go to battles); pass it on as
`devcmd.py launch saga_start=bk_battle`. The argument only takes effect when
New Game is pressed. Games 2 and 3 have a `bk_<chapter>_<event>` bookmark at
most story beats (`story.py flow <game> bk_` lists them with what they run;
`bk_battle_wave` in game 3 is a wave battle, `bk_20_shatter_death` reaches
the Arberrang tally). New games leave test saves: delete them
in the game's profile picker (New Game, then Delete on the profile, then Yes).
Removing the folders under `save/saga<n>/` isn't enough: the game restores them
from its cloud saves on the next launch. Survival (`save/saga<n>s/`) and the
Eternal Arena (`saga3e`) keep their own profiles. Scores go to the
player's Steam leaderboards when a Survival run ends
(`Action_SurvivalComputeScore`) and when an Eternal Arena challenge battle is
won (`SagaEternalArena.uploadLeaderboardScore`). The game skips both while
`Saga.isAchievementsSuppressed`, which a dev cheat makes true for good: `win`
sets the save's `dev_cheat` variable (`SagaCheat.devCheat`). Never end a
Survival run or win a challenge battle in a save where `var dev_cheat` isn't
true. The Survival end page is reached safely with `win` in a battle of the
run, then `happen survival_game_over` (`happen` refuses unless uploads are
suppressed).
Always end a test run with `devcmd.py quit`, never by killing the game: the
game saves its options with the launch's sound off and windowed size, and quit
puts the player's copy back (or removes them, if the player had none yet). launch refuses while the game is running (it's
the player's), and quit only closes a game launch started.
The runtime never delivers key-downs of D and E, real or made up, only their
key-ups; the Navigator treats a key-up with no key-down as the press, so `key d`
and `key e` work too.

Never send keystrokes to the desktop (osascript/System Events): the game is
usually not frontmost and the keys land in whatever app the user is in.
Drive the mod with the dev command file instead:
```
python3 -I scripts/devcmd.py next next press "wait 1500" dump
```
Commands: `next`, `prev`, `tab`, `shifttab`, `home`, `end`, `left`, `right`,
`press`, `space`, `delete`, `escape`, `where`, `dump` (buttons and text on screen),
`tree` (display list, 4 levels), `reload`, the battle actions in `Action`
(`endturn`, `ground`, ...), `win` (kills every enemy; in a wave battle, the
wave), `kill` (one enemy), `rank <hero id> <n>`, `party <hero ids>`,
`var <name> [value]` (logs a saga variable, or sets it), `happen <id>` (runs a
happening; only once a dev cheat has suppressed uploads), `update` (asks GitHub
for the latest release), `update <version>` (plays that answer), `key <name>` (a real key event
inside the game through the mod's and the game's handlers, e.g. `key escape`, `key ctrl+m`,
or `key slash #` for what the key types in another layout), `hold <name>` (the same, repeating),
`wait <ms>`. It prints the new
`bsa.log` lines, including every spoken line (`say:`). Commands queued after
`reload` are dropped; send them in a second call.

## Source layout (src/), modelled on wotr-access
- `BannerSagaAccess.as`: the module entry (wotr's ModuleMain). Boots Game,
  Loc, Speech, the Navigator and dev commands; `bsaShutdown` undoes every
  hook so a hot reload leaves nothing doubled.
- `bsa/core/`: `Log`, `Speech` (the helper process), `Game` (the game's
  wrapper, config and locale), `Text` (whitespace and HTML cleanup),
  `Settings` (the player's mod settings, in `bsa_settings.json` next to
  `bsa.log`), `UpdateCheck` (the mod's version, and once per launch whether
  GitHub's latest release is newer; muted dev runs and reloads never ask).
- `bsa/loc/Loc`: every spoken string (see Localization).
- `bsa/content/`: what the mod knows about each game's story: `Content`
  (the running game's lists) over `Saga1`, `Saga2` and `Saga3` (videos,
  roads, in-engine scenes, unique and shared places).
- `bsa/input/`: `Action` (navigation action ids, also the dev command
  names), `Keymap` (which key is which action, and the fixed navigation
  keys), `Keys` (the keys the player can change, modelled on Stormwatcher:
  defaults, clashes, saving) and `KeyNames` (what keys are called).
- `bsa/ui/`: the navigation framework: `Control`, `Role`, `Group`,
  `Announce` (how a control is spoken), `Navigator`, `UiScan` (finding the
  game's buttons and text on the display list).
- `bsa/screens/`: `Screen` (base), `ScreenManager` (every screen is
  registered here; picks the active one), `PanelScreen`, `GenericScreen` and
  the bespoke screens. `ModMenuScreen` (Ctrl+M) and `HelpScreen` (F1) sit
  over everything; the Navigator opens them. `KeyCaptureScreen` and
  `ChoiceScreen` are prompts over the mod menu's Keys list (`Screen.prompt`). F1 lists the screen's
  `help()` sections, then the list keys that apply to the focused control
  (unless `listKeys` is false), then the keys that work everywhere: a
  screen with keys of its own adds them in `help()`. Dev commands `help`
  and `modmenu` toggle them.
- `bsa/battle/`: battles, modelled on soc-access. `Battle` (live game state and
  what the player may do), `Grid` (the straightened board, reach, threats),
  `Cursor` (the tile and how it's spoken), `Scanner`, `Orders` (everything the
  player can tell a unit to do), `Units` (names and numbers), `Narrator`
  (events, by comparing polls, plus the log).
- `bsa/dev/`: `DevCommands` (the command file), `DevDump` (log dumps),
  `DevMute` (silent test runs).

## Navigation framework, modelled on wotr-access
- `Screen`: one per game screen. `isActive()` is polled (highest `priority`
  first); `build()` is immediate mode, declaring `Group`s of `Control`s fresh
  from live game state every call. `back()` handles Escape (false lets the
  game have it). A screen can pick where it opens with `initialFocus`, start
  afresh each time (`remembersFocus`), and be announced again when what it
  shows is replaced (`instance`).
- `Control`: id (identity across rebuilds, usually the game object), `Role`,
  live label/value/selected/enabled, activate (Enter), remove (Delete), adjust (Left/Right),
  tooltip (always spoken last), `leaves` (activating it takes the player
  elsewhere, so when it vanishes focus moves to a neighbour silently). `Control.fromButton` reads role and state from a
  `ButtonWithIndex`: `isToggle` + `canToggleUp` = checkbox, `isToggle` alone =
  radio button, `buttonTooltipText` = description. `Control.close` is a
  panel's X button, labelled with the game's "close".
- `Role`: button, checkbox, radio button, slider, edit, link, text; each
  speaks its word from the string table (`role.<key>`), text speaks none.
- `Navigator`: polls every 6 frames (also ticking `Loc`), keeps focus by id,
  remembers focus per screen key, opens a screen on its selected option or
  first available control, announces each focus change once via `Announce`
  ("group, label, role, value, selected, unavailable, n of m, description").
  Keys (`Keymap`): Up/Down within a group (no wrap), Tab/Shift+Tab between
  groups, Home/End, Left/Right adjust, Enter, Delete or Backspace, Escape,
  and Space in dialogs (the game would press the first button). Text boxes
  (`Role.EDIT`): Enter gives the box keyboard focus; while it has it, every
  key goes to it except Enter, Escape and Tab.
- Screens: `PanelScreen` (a game panel found by class on the top layer; Escape
  presses `button_close`), `GenericScreen` (fallback: the panel's text, then
  buttons grouped by parent; logs `generic: <layer>` so screens still missing
  one can be found; the goal is to retire it), and bespoke `StartScreen`,
  `OptionsScreen`, `AudioOptionsScreen`, `LanguageScreen`, `CreditsScreen`,
  `HeraldryScreen`, `SaveProfileScreen`, `SaveLoadScreen`, `DialogScreen` (every
  message box: reads title and message, then the first button),
  `LoadingScreen`, `FlashScreen` (story slides, chapter titles), `BattleScreen`,
  `BattleAttackScreen`, `BattleUnitScreen`, `BattleResultScreen`,
  `BattleEndScreen` (the quiet gap before results), `TutorialScreen`, plus
  Difficulty via `PanelScreen`. Games 2 and 3: `NewGameScreen` (import a
  save, pick the hero), `SurvivalStartScreen`, `SurvivalWinScreen` (the run's
  scores), `LeaderboardsScreen` (Survival's and the Eternal Arena's),
  `TallyScreen` (game 3's darkness tally: lines are spoken once their count
  stops changing), `ArenaStartScreen` and `ArenaSetupScreen` (game 3).
- Story: `ConvoScreen` (full conversations and travel pop-ups, both a
  `GuiConvoBase`), `SceneScreen` (towns, camps, travel: the landscape's
  clickables, `talkie_<id>` Talk icons, the travel bar), `MapScreen` and
  `MapInfoScreen`, `MarketScreen`, and the Heroes tent: `HeroesScreen` (also the
  pre-battle party screen, `AssembleHeroesPage`), `HeroDetailsScreen` (with its
  item picker), `AbilitiesScreen`, `BioScreen`, `PromotionScreen`.
  `bsa.story.CaravanWatch` speaks caravan changes (day, renown, supplies,
  people, morale) from the saga's variables, outside battles.
- Mouse wording in the game's hints and dialogs is replaced through
  `bsa.loc.Reword` (TUTORIAL and GUI tokens, `tutorial.<token>` strings).
  The mod's own strings are as short as they can be, with the key fact first
  (speech is linear): "50 left", not "now 50". Game text is never edited
  without a strong reason.
  Reword only what contradicts the mod's keys, keeping the game's own text
  and flavour everywhere else; never trim the game's text for length. A hint
  teaches a key once: don't repeat a key an earlier hint already taught, or
  what the hint just before it said, and don't explain what the mod's own
  readout already says ("tiles say their cost").

### Story scenes
- A scene's places are `LandscapeSpriteDef` clickables
  (`view.landscapeView.clickableDefs`, enabled per `isClickableEnabled`),
  clicked with `controller.landscapeController.performLandscapeClick`. Their
  names are painted into the art: the CLICK string table has most
  ("click_mead_house"), matched against the id's words with underscores
  ignored, then shorter endings and ids that end the same way. `talk_*`
  sprites are only anchors for Talk icons.
- Map locations are named by the LORE table (`<id>_name`); the caravan's
  marker is `Saga.getMapSplinePoint` on the caravan's map spline, plus the
  spline layer's offset, the same space as the locations' rects plus their
  layer's offset.
- Scene descriptions (`bsa.story`): the game's `bsa.content` class says when
  each `cine.<key>` string is said. Videos are timed from playback start
  (`VideoScreen`): the page is READY again with a `Video` child once
  NetStream.Play.Start has come; a video with subtitles puts its own
  `config.ccs.subtitle.sequence` up then, whose `elapsed` is used. Many game 2
  and 3 videos have no subtitles, or subtitles named unlike the video.
  In-engine scenes are timed from an action starting in a happening:
  `CineLog` stands in for `Saga.slog`, which every action reports its start
  to (instant ones too), and `Cinema` starts the matching beats; timed lines
  are dropped when the scene changes. `saga.sceneUrl` is null while a scene
  loads. Speech bubbles are read by `SceneScreen` and `Narrator`, not here.
  Dev launches pass `vid=false`; add `vid=true` to test videos.
- Subtitles (`bsa.story.Subtitles`): the game draws them as bitmaps
  (`GameSubtitlesAdapter`), so they're read from `config.ccs.subtitle`
  (`current` is the translated line), in videos and voiced scene narration
  alike. Every voice is English: they're read only in other languages, and
  only while the game's subtitle option is on (the game turns it on itself
  outside English). Supertitles (a few place names over videos) aren't read;
  the descriptions say them. Dev launches take `locale=<id>`.
- Conversations: F2 starts with who stands where (`ConvoScreen.staging`, after
  `ConvoView`): the convo's marks 1 and 3 face marks 2 and 4; the camera
  faces the speaker's side (`cursor.cameraMarkFacing` if a camera is set,
  else the speaker's mark), mark 1 or 2 at the left or right and 3 or 4 in
  the middle, the other side seen from behind. Shift+F2 describes
  `cursor.speaker`'s portrait.
- F2 on a screen about a hero (`Screen.subject`: Heroes tent, hero details,
  a unit's details in battle) says their portrait (`hero.<id>`), else their
  kind (`unit.<class>`: dredge types, human and varl fighters). Portraits and
  sprites are `.clips` files (zlib): clips of frames whose sheets are zlib
  ARGB (or PNG), with child clips placed per frame; see
  `engine.anim.def.AnimClipDef/AnimFrames/AnimFrame.readBytes`. A hero's
  portrait is its cast `appearance`, else its class's
  `appearances[appearance_index]` in `common/character/character_classes`.
- F2 (`ScreenManager.description`) otherwise says what's showing looks like: the
  conversation's backdrop (`backdrop.<stage id>`, from `convo.sceneUrl`),
  else the battlefield (`battlefield.<scene id>`, from the board's own scene:
  `saga.sceneUrl` isn't updated for battle scenes), else the place
  (`place.<scene id>`: towns, villages, godstones, camps, the map), else the
  road's line for where the caravan is. Unique places (towns, godstones) and
  battlefields are also said by themselves, once a launch (they come back
  after every battle); scenes the game shares between many places (camps,
  generic villages, the forest, snow and hall battlefields, the training
  tent: `Scenery.SHARED`) only on F2. The serpent's stage that opens chapter 5 is
  said every time (`Scenery.AUTO`). Written from renders of the
  scene layers (`landscape.layers[].layerSprites`: bmp at offset, scale);
  `click_*` art is a highlight mask, and layers a scene's setup happening
  turns off (`ENABLE_LAYER` with prereqs) aren't there on arrival.
- Travel scenes (`bsa.story.Road`, `Content.ROADS`): lines are tied to distance
  along the road (`saga.travelLocator.travel_position`), not time. Passed
  lines are said once per game loaded; nothing while another screen covers
  the road. Arriving mid-road (a load, leaving camp or a town) says where
  the caravan is: a landmark whose stop (`close_*`) is still ahead, else the
  stretch's "region" line. Leaving a town, the game puts the caravan at its
  `depart_*` location, so a new stretch starts between the stop and that.
  Roads run left to right (wld_ridgehorn, wld_grofheim*) or right to left
  (the rest); the road's own locations (`close_*`, `depart_*`, `vo_*`,
  `pop_*`) give distances: decode the scene's `landscape.travel(s).locations`.
  The road is a Catmull-Rom spline through `splinex`: position 0 is its
  second point (the first and last only shape the curve). A view at a
  position puts the camera on that point and shifts each layer by
  `x * (1 - speed)` for parallax.
- Some places change look as the story goes: `Scenery.text` picks a variant
  key by saga variable (game 2's camp darkens with `map_s2`; game 3's late
  chapters by `curr_chapter`).
- The promote banner's plus button only folds it away; promoting is
  `GuiPromoteBanner.doPress(false)` (the respec banner the same).
- Talents (games 2 and 3) are `GuiCharacterStats._guiTalents`, opened by a
  stat's `_buttonStat`; heroic titles are `GuiHeroicTitles` with a one-time
  `GuiHeroicTitleTutorial`. Survival's recruit and funeral buttons are on
  `GuiPgDetails`; `IEntityDef.isSurvivalRecruitable` and `isSurvivalDead`.
- Party edits go through `GuiRoster.addPartyCharacter` (append with `null`,
  swap with a member) and `removePartyCharacter`, which show the game's
  dialogs; the class limit is `entityClass.getPartyTagLimit` per
  `partyTagDisplay`.

### Battles
- The cursor is the mod's own and is never limited to the movement range; the
  game's state changes only on an order.
- North is the game's y - 1 (top right of the screen), east its x + 1.
- Scripted tutorials (`SceneControllerConfig.restrictInput`) advance on any
  interact or waypoint event, so never fire one the tutorial doesn't allow
  (`Battle.mayChoose`, `markedTile`). Their mouse wording is replaced by
  `tutorial.<token>` strings (`bsa.loc.Reword`).
- The Narrator says an ability and everything it sets off as one summary
  once `abilityManager.numIncompleteAbilities` is back to 0 (the game's turns
  wait for that too): hits are counted from strength and armor
  `StatEvent.BASE_CHANGE` (damage lowers `base`), responses and deflections
  are counted, and units keep their pre-chain state until it closes.
- Waves (games 2 and 3): `Battle.waves` (`BattleWaves`); between waves the
  fsm passes through `BattleStateWave_*` and `BattleStateWaveRedeploy_*`
  states, which `Battle.running` counts as battle so no results screen is
  announced. The next wave's side comes from its deployment area
  (`previewNextWave().bucket.deploymentId`). Fight and Flee are the
  `IBattleStateWaveRedeploy_Prepare` state's; swaps go through
  `bhpRedeployHelper`.
- Timed turns (Survival): `BaseBattleState.timeoutMs` and `timeoutRemainingMs`.
- The Valka Spear (game 3) is the horn's slot: `artifactHelper is
  ValkaSpearHelper`, ability `abl_valka_spear`.
- `BattleAbility.getStatChange` is a trial run that sets `board.fake`; only call
  it when `Battle.canAct`, and ignore everything seen while `fake` is set.
- Screens can take keys first (`action`, `perform`), move focus
  (`focusRequest`), keep unused keys from the game (`keepsKeys`; its arrows and
  Space act on the battle), stay quiet (`announces`) and queue (`queues`). The first
  thing said after a key press always interrupts (`Speech.keyPressed`).

## Localization (hard rule)
**No English in the code.** Everything the mod speaks comes from `bsa.loc.Loc`:
- `Loc.t(key, vars)`: the mod's own strings, `assets/locale/<lang>/ui.json`,
  a flat `{"key": "text with {vars}"}`, merged with the running game's
  `saga<n>.json` (its scene, place, battlefield, portrait and video
  descriptions). A key only some games' tables have can't be written
  literally (check_loc wants a literal key in ui.json or every game's table):
  build it (`"place." + id + "_s2"`). `en` is the complete set and the
  fallback for anything a translation lacks; a translation is just another
  folder (the game's locale ids: `en de es fr it pl pt-br ru cs ko jp zh`).
- Every game language has a complete translation. A new or reworded English
  string needs the same change in all 11 other tables (the build prints how
  many strings each language lacks); use the game's own translations for its
  terms and names (`<game>/assets/common/locale/<lang>/*.json.z`, read with
  `scripts/amf.py`).
- Never write a changeable key's name in a string: `{key:jump}` is filled by
  `Loc.t` with the key the player has for that `Action`. Fixed keys (arrows,
  Enter, Space...) are written out. A new changeable action needs a default in
  `Keys` and a `bind.<action>` name in every language.
- Key codes for punctuation depend on the keyboard layout, and AIR only says
  what a key types when it's pressed: `KeyNames` remembers each key's
  character as it's seen (`layout` in `bsa_settings.json`) and uses the US
  name until then.
- `Loc.game(token)`: the game's own GUI strings, already translated into all
  its languages. Prefer these when the game has the word (`close`,
  `credits`, `heraldry`, `language`, `news`, `opt_subtitles`,
  `search_crests`, the crest category tokens). Stoic names text objects by
  token after a `$` (`button$close`, `text$options`); `UiScan.nameLabel`
  translates those. The game's English table is
  `assets/common/locale/en/strings.json.z` (zlib + AMF3).
- `Loc.list` / `Loc.andList` join parts with the table's separators; never
  join spoken parts with a literal ", ".
- The language follows the game's and switches live when it changes.
- Game content (button text, tooltips, news) is already localized by the
  game: pass it through, never re-translate.
- Exempt: log lines and `bsa/dev`. Mark any other deliberate exception with
  a trailing `// loc-ok: why` comment.
`scripts/check_loc.py` (run by every build) fails on a used key missing from
`en`, an unused key, a translation key `en` lacks, a string literal that looks
like words, and literal text in a spoken position (`Speech.say("...")`,
`new Group("...")`, `cond ? "on" : "off"`).

### Writing descriptions
- Know where in the story a description comes first: `scripts/story.py`
  (`flow`, `convo`, `part`) reads the happenings and conversations, and
  `scripts/assets.py` renders scenes, road views and portraits
  (`scripts/clips.py` decodes `.clips`). A character named in a description
  is described briefly the first time they appear in the story, by name
  after that.
- Each game's descriptions are in its own `saga<n>.json`; its content class
  names the scene keys, which check_loc checks exist.

### Conventions
- Never expose the game's paging (prev/next page buttons, chit pagers): list
  everything as one group and page the game behind the scenes when an item
  is chosen (`LanguageScreen`), or act on the data directly (`StartScreen`'s
  news entries). Leave out widget chrome such as toggles and unread counts.
- Descriptions are always appended to the announcement; there's no separate
  key for them.

### Game bugs to work around
- The game takes the keyboard for a gamepad (`KeyboardGpDevice`): any key it
  sees switches it to gamepad mode (`PlatformInput.lastInputGp`), which hides
  Close, Exit and Options buttons on about 20 screens and words tutorials for
  the gamepad. `bsa.core.MouseMode` switches it straight back unless a real
  gamepad did it.
- Buttons that act on release (`setUpFunction`: the save list and market items)
  ignore `press()` when the mouse has moved since it last went down on them.
  Call what their handler calls (`SaveLoadScreen.choose`).
- The profile picker shows its previous contents until the cloud check it runs
  on opening ends (`SaveProfileScreen.checking`).
- "Restart from Beginning" in the save list starts at once, with no
  confirmation; don't let focus land on it by itself.
- Heraldry: paging the crest grid quickly leaks `GuiSagaHeraldry.loading_count`
  (tiles cleared mid-load are never counted as finished) and stalls all later
  image loads. Don't page it; select crests directly via `selectedLoader`.
- `HeraldryLoader` fires COMPLETE after each of its two images; listeners that
  remove themselves on the first one see no heraldry yet. Wait until
  `loader.heraldry` is set.
- Not a bug, a trap: a crest's categories are tag bits on `crestDef.tags`
  (else `HeraldryDef.tags`); `HeraldryDef.tagsArray` is empty at runtime.
  Decode with `HeraldrySystem.makeTagsArray`.

## UI model
- Buttons: every game button implements `engine.gui.IGuiGpNavButton`
  (`press()`, `enabled`, `setHovering`), mostly via `game.gui.ButtonWithIndex`
  (169 subclasses). Labels: `IGuiButton.buttonText`, else the button's text
  fields, else its instance name (`button$close`).
- Screens are layered as children of `game.view.GameWrapper`: `ScenePage`
  (holds `SagaStartPage`), `alerts`, `dialogs` (`DialogLayer`), `console`, then
  overlay pages like `SagaOptionsPage`. The active layer is a visible dialog,
  else the last visible layer with buttons (`UiScan.activeLayer`).

## Releases (Loadstone)
All three games
are one Loadstone mod, `banner-saga-access`, released as one GitHub release
of this repo (Loadstone reads a repo's latest release, so three mods could
not share it).
- `loadstone-packages/banner-saga.json` is one game package for the trilogy:
  `detect.steam` lists the three apps (tbs 237990, tbs2 281640, tbs3 485460),
  so each installed game is its own copy, with its own `${steam.appId}` for
  Launch. `userData` is `${gameDir}`: the mod writes only into the game folder.
- `loadstone-packages/banner-saga-access.json` routes the release zip by which
  game the copy's folder holds (`fileExists` on `The Banner Saga N.app` on
  macOS, `win32/app.game-sagaN.air.swf` on Windows, with the folder itself as
  a fallback) and `preserve`s the game's `application.xml`, so uninstall puts
  the original back.
- `VERSION` holds the mod's version and is compiled into it. Raise it before a
  release; the release's tag must be `v` + that version, or players hear about
  an update forever.
- `build.py dist` builds all three games and writes
  `build/dist/BannerSagaAccess-X.Y.Z.zip` (`saga<n>/bsa/`: the boot loader,
  the mod and its strings; `speech/macos|windows/`: the helper) and its
  `loadstone-release.json`, with Loadstone checked out beside this repo.
- The macOS helper ships signed with the Developer ID and notarized, so it
  runs after a browser download without clearing the quarantine flag:
  `build.py sign` after every `build.py speech` (dist refuses an unsigned
  one). It signs both files with the hardened runtime; `bsa_speech` also
  gets `speech/entitlements.plist` (`disable-library-validation`), without
  which it can't load screen readers' Prism plugins signed by other teams.
  A bare executable or dylib can't be stapled; Gatekeeper checks online.
- The mod is MIT (`LICENSE`); dist puts it and Prism's licenses (MPL-2.0)
  at the zip's root, outside what Loadstone installs.
- Test an install without touching the games: a fake folder holding only
  `tbs2/The Banner Saga 2.app/Contents/Resources/app.game-saga2.air.swf`, then
  `loadstone install banner-saga-access --scope loadstone-packages --game-dir
  <fake>/tbs2 --state-dir <scratch> --local-release build/dist/loadstone-release.json --yes`
  (and `uninstall ... --game banner-saga`).
- The install points each descriptor's `<content>` at `bsa/boot.swf` with
  `edit-xml` steps (`application/initialWindow/content`; the macOS glob
  `The Banner Saga*.app` skips the ZenoSaga editor apps), and `preserve`
  puts the descriptors back on uninstall. `edit-xml` needs manifestVersion 4:
  Rashad's Access Mods 0.2.1 and later (upstream PR bradjrenshaw/loadstone#9
  isn't merged yet), so `build.py dist` needs a Loadstone checkout that has
  it (the fork's `edit-xml` or `rashads-mods-0.2.1` branch).
- To release: `build.py dist`, then a GitHub release `v<version>`
  with the zip and `loadstone-release.json`. Listed in `loadstone-registry`
  (`loadstone-packages/banner-saga-access.json`). Detection of all three
  copies at once is only tested through the CLI's --game-dir, and the
  Windows layout of the install only by hand.

## Running the game (macOS)
- Launch: `open steam://rungameid/237990` (281640, 485460; Steam must be running).
- Quitting: the game cancels every quit request (Cmd+Q, SIGTERM, its own Quit
  button) and calls `NativeApplication.exit` itself 0.5 s later
  (`GameEntryDesktopAir.exitingHandler`), so AppleScript `quit` reports "User
  cancelled" even though the game closes. One early test instance ran that exit
  code and stayed alive anyway (cause unknown); `kill -9` clears it. If Steam's
  launch seems to do nothing, an old instance is still running.

## Logs
- Mod: `~/Library/Application Support/TheBannerSaga/Local Store/bsa.log`
  (`TheBannerSaga2`, `TheBannerSaga3`; `[boot]` lines from the boot loader,
  `[info]`/`[error]` from the mod).
- Game: `.../Local Store/gamelog/A-0.log.txt` (rotates to A-1 ...).
- Launcher stdout: `~/Library/Application Support/TheBannerSaga/launcher.log`.
- Windows equivalents: `%APPDATA%\TheBannerSaga\Local Store\` (`TheBannerSaga2`, `TheBannerSaga3`).

## Running the game (Windows)
- Checked in the VM with all three games: a deploy, launch to the main menu (speech
  "ready NVDA") and dev commands all work. `devcmd.py launch` runs
  `win32\The Banner Saga.exe` (2, 3) with `SteamAppId` set; `quit` sends the window
  a close (`taskkill` without `/F`), which the game exits on by itself.

## Open items
- Hooks beyond boot: the game's code is never patched. Prefer polling and the
  game's own events from the mod; if real method hooks are ever needed, the
  boot loader could rewrite the game SWF's bytecode in memory before loading it.
