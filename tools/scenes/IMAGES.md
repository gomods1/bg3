# Visual surfaces other than dialogue timelines: inventory (2026-11-30)

Scope: every picture the game shows that may carry meaning, apart from in-engine dialogue
timelines (cut scenes, the dream guardian, camp scenes, the epilogue party: handled separately).
Facts come from the pak files of build 4.1.1.7398727 (Patch8_HotFix9 + HotFix10). Nothing here
was checked in the running game: every "runtime detection" line is a **hypothesis** until a
playtest confirms it.

PNG copies: `extract/images/<set>/` (gitignored, at most 1280 px wide), made by
`python tools/scenes/extract_images.py [set ...]` (Divine extracts, Pillow 12.3 converts; it decodes
BC1, BC3 and BC7, so texconv was not needed). Raw files are kept in `extract/images/_dds/<pak>/`.
XAML says `.png` in `pack://` URIs; the paks hold `.DDS` under the same name.

Priority = how much a blind player loses without a description (high / medium / low).

## Summary

| Surface | Count | PNGs | Runtime detection | Priority |
|---|---|---|---|---|
| Intro films (Bink 2) | 2 + Larian logo | none (Bink 2 cannot be decoded here) | client game state `Movie`; which film from the moment (see Videos) | high |
| Gazette illustrations (Act 3 and epilogue newspapers) | 63 + 3 layout images | `gazette/` (66) + `gazette/_articles.tsv` | widget `Book`, DC `Edition` > 0, `IllustrationNames[0/1].Line` = file stem | high |
| Loading screen art | 16 paintings + 1 frame overlay | `loading_screens/` (17) | widget `root` (ls.LoadingScreen): `LevelName` + `LoadingState` give the set; which painting of a set is up: unknown | medium |
| Loading tips | 49 (45 keyboard) | text, not images | already read (Game/Loading.lua) | done |
| Illithid powers brain | 1 brain + 26 infection overlays + background | `tadpole_tree/` (28) | widget `TadpolePowersTree`; overlay i shown for `TadpolePowers[i]` of the selected character | medium |
| Book / document backgrounds | 9 | `books/` (9) | widget `Book`, DC `BookType` (None = book, PaperSheet, PaperStack, ScrollA/B, TabletA/B/C, GithDisc) | low-medium |
| Main menu background | 3D scene, not a picture | `main_menu_scenes/` (6 editor thumbnails, only approximate) | main menu widget up; level `SYS_Menuscreen_Act3_B` | medium (once) |
| First-run pictures (gamma logo, content-settings backdrop, splash, logo) | 4 | `first_run/` (4) | widgets `GammaCalibration`, `FirstTimeSetup`, splash, `MainMenu` | low |
| Option previews (graphics settings) | 24 | `options_previews/` (24) | options row `OptionType` (each has its own two text lines already) | low |
| World overview map | 1 + frame | `world_map/` (2) | widget `OverviewMap` (an Early Access leftover) | low |
| NPC portraits | 4477 small icons | not extracted | the character's template | low |
| Photo mode stickers and frames | ~290 | not extracted | PhotoMode widget | low |
| Critical hit splash, dice faces, UI chrome | many | not extracted | decorative; the log already says "critical" | none |

Not in the game (nothing to do): act or chapter cards (acts change through a loading screen),
illustrated ending slides (the ending is in-engine, then gazettes and letters), a death or
game-over picture (a MessageBox with `IsGameOver`; Honour mode uses `HonourGameOverTemplate`,
text only), character creation illustrations (the 3D model plus class/race icons), tarot cards,
an illustrated codex or glossary, tutorial pictures (tutorial windows carry icons only),
achievement pop-ups (the platform's overlay, not the game's UI).

## 1. Loading screens

Widget `root`, data context `ls.LoadingScreen` (Game.pak `Public/Game/GUI/Widgets/LoadingScreen.xaml`).
Files: Game.pak `Public/Game/GUI/Assets/LoadingScreen/` (low-res copies in `AssetsLowRes/`).

| File | Size, format | Used in |
|---|---|---|
| loadScreen_BGartwork_1, 2, 8 | 1920x1080 BC1 | act 3 set only |
| loadScreen_BGartwork_3, 5, 7, 9, 11, 12 | 1920x1080 BC1 | act 1, act 2 and act 3 sets |
| loadScreen_BGartwork_6, 10 | 1920x1080 BC1 | act 2 and act 3 sets |
| loadScreen_BGartwork_4 | 1920x1080 BC1 | act 2 and act 3 sets; alone for the Githyanki creche (`CRE_Main_A`) |
| loadScreen_BGartwork_13 | 1920x1080 BC1 | alone: `LoadingState` Tutorial (the nautiloid start) |
| loadScreen_BGartwork_14 | 1920x1080 BC1 | alone ("KeyArt"): CharacterCreation, MultiplayerLobby |
| loadScreen_BGartwork_15 | 1920x1080 BC1 | alone: `LoadingState` Initial (first load after launch) |
| loadScreen_BGartwork_16 | 3840x2160 BC7 | act 3 set only (a Baldur's Gate street seen through an arch) |
| loadScreen_BG | 3840x2160 BC3 | frame/vignette laid over every painting (no content) |

How the game picks (XAML triggers):
- `LevelName` `WLD_Main_A` (act 1): sequence 3, 5, 7, 9, 11, 12.
- `SCL_Main_A` (act 2, Shadow-Cursed Lands): 3, 4, 5, 6, 7, 9, 10, 11, 12.
- `BGO_Main_A`, `CTY_Main_A` (act 3) and **every other level** (default template): 1-12 and 16.
- `CRE_Main_A`: single image 4. `LoadingState` Initial / Tutorial / CharacterCreation /
  MultiplayerLobby: single image 15 / 13 / 14 / 14 (Initial and Tutorial override the level).
- A sequence is an `ls:LSImageSequence` ("randomly cycle"): fade in 0.8 s, hold **20 s**, fade
  out 0.8 s. So short loads show one painting, long loads several.

Runtime detection: the mod already reads this DC (`Game/Loading.lua`): `LevelName`,
`LoadingState`, `LoadingHints[]`, `VisibileHintIndex`, `Progress`. That names the set and, for the
single-image cases, the exact painting. **Unresolved**: which painting of a sequence is up.
Hypothesis to test: walk the visual tree under the element named `LoadingImages` to the `Image`
the sequence control created and read its `Source` (set locally by the control, so `GetProperty`
may return it, unlike bound values); else describe the set ("one of six act 1 paintings").

Tips: `Public/Game/Hints/Hints.lsx` (Game.pak): 49 `Hint` nodes (HintKey such as HINT_CAM_HOME,
`Description` loca handle, `Keyboard` 45, `Controller` 36, `HintDuration` 5). The DC carries them.

## 2. Pre-rendered videos (Gustav_Video.pak)

Header bytes read from the extracted files (Bink 2 signature `KB2j`; fields after the signature:
size, frames, largest frame, frames, width, height, fps numerator, fps denominator, flags, audio tracks).

| File | Frames | Resolution | fps | Duration | Audio tracks in file | When |
|---|---|---|---|---|---|---|
| `Video/Splash_Logo_Larian.bk2` | 171 | 4096x2304 | 25 | 6.8 s | 0 | game start, before the first loading screen (Lua starts during that loading screen, so probably too early for the mod) |
| `Mods/Gustav/Localization/English/Video/GUS_CGI01_Part1.bk2` | 3306 | 3840x1634 | 30 | 1 min 50 s | 0 | New Game, before character creation (name only in bg3.exe: hard-coded) |
| `Mods/Gustav/Localization/English/Video/GUS_CGI01_Part2.bk2` | 7335 | 3840x1634 | 30 | 4 min 4.5 s | 0 | after character creation, into the nautiloid: story `Start.txt` `DB_CharacterCreationTransitionInfo("TUT_Avernus_C", "GUS_CGI01_Part2")` |

- Only English copies exist (no Spanish folder): the films are the same in every language.
- No audio track inside the files: the sound is a Wwise event (bg3.exe strings `Engine_CGI_Start`,
  `Engine_CGI_Finish`; sound banks `Public/Game/Content/Assets/Sounds/Video/[PAK]_Video_Init`,
  `Public/Shared/Content/Assets/Sounds/Cinematic/[PAK]_Cinematic_Video`).
- **Subtitles: none found.** No .srt-like file, loca key or lsx names these films in any pak or
  in Localization/Spanish/Spanish.pak. The UI state `Movie` (Public/Game/GUI/StateMachine.xaml,
  pushed by `GE.OnMovieShow`, removed by `GE.OnMovieHide`) holds only `AlwaysOnTopOverlay` and
  `ScreenFade`, no text widget. bg3.exe has `CurrentSubtitle` / `ShowSubtitles`, but the XAML binds
  `CurrentSubtitle` only in OverheadInfo (overhead speech). Whether the films contain speech is
  not verified (audio lives in Wwise banks).
- Other movies: `PROC_StartMovie("Credits")` (Act3c_END_GodsAndMonsters) is the scrolling
  credits widget (`Credits`, text `Public/Game/Credits/credits.txt` in HotFix10), not a film.
  `TeleportPartiesWithMovie` in level swaps always passes an empty movie. One dialogue node sets
  `CustomMovie` "ga-hosts" (PLA_ZhentDungeon_AD_ZhentShipmentAgents), with no such file: dead data.
  EA_Hacks `GameEndWithMovie("BG3-End-Of-EA-Update")`: Early Access leftover.
- Runtime detection (hypothesis): SE's client game state becomes `Movie` (`ClientGameState`
  enum in SE, `Ext.Events.GameStateChanged` ToState); also every widget but the two overlays is
  hidden. Part1 = the first `Movie` state after New Game from the main menu; Part2 = the one right
  after character creation finishes.
- **Unresolved**: frames for a description. Bink 2 is not in ffmpeg; RAD's own Bink tools
  (radgametools.com, proprietary) or a screen recording of the game are the ways to get frames.
  The extracted .bk2 copies were deleted (1.7 GB); re-extract with Divine from Gustav_Video.pak.

## 3. Gazette illustrations (Baldur's Mouth Gazette, act 3 and epilogue)

Files: Game.pak `Public/Game/GUI/Assets/Book/GazetteIllustrations/` 63 images (BC7, about
484x376; the one viewed, tav_ceremony, is a black-and-white ink drawing), plus `gazette_bg1_v2` (the newspaper page),
`gazette_img_top_01` / `gazette_img_bottom_01` (placeholders shown when an issue has no picture).
Template: `GazetteTemplate` in `Public/Game/GUI/Library/BookTemplates.xaml`, inside the `Book`
widget (`Mods/MainUI/GUI/Pages/Book.xaml`; console override in Patch8_HotFix9).

Runtime detection: widget `Book` (ContextName "Book"); DC `Edition` 0 = ordinary book, else a
gazette issue number. Pictures: `IllustrationNames[0].Line` (top) and `[1].Line` (bottom) are the
file stems (path `Assets/Book/GazetteIllustrations/` + stem). Texts: `Entries[0].Text` main
article, `Entries[2]`, `Entries[3]` article titles, more entries further down.

Which picture goes with which article: the story builds issues with `AddIllustrationToCustomBook`.
Tables: `DB_Act3_GLO_Gazette_Illustrations(article, image)` (Act3_GLO_Gazette.txt, 70 rows),
`DB_EPI_Epilogue_FollowUpGazetteImages` and `...WyllImages` (Act3c_EPI_Gazettes.txt, HotFix10).
`extract/images/gazette/_articles.tsv` lists 89 image/article pairs with the article's Spanish
and English headline (from the loca), as context for whoever describes the pictures.
Oddities: `Gazette_Epilogue_Ironhand_D` is referenced but has no file (the placeholder shows);
`Gazette_Epilogue_FoundryBlast`, `_IronThrone_A/B`, `_Ironhand_F2`, `city_earthquake`,
`lorroakan_power_inks` exist but no story table names them (maybe from book data or unused).

## 4. Illithid powers (tadpole tree)

Widget `TadpolePowersTree` (`TadpolePowersTree.xaml`, templates `TadpoleTemplates.xaml`).
Files: Game.pak `Public/Game/GUI/Assets/TadpoleTree/`: `Default_Brain` (2428x3008 BC7, the
brain drawing), `IllithidAbstract_BG` (background), `Infected_001`..`026` (overlays: the
infection spreading over brain regions). The overlays' ItemsControl is bound to
`CurrentPlayer.SelectedCharacter.PlayerCharacterProperties.TadpolePowers`; overlay i comes from
the item's AlternationIndex (order is not 1..26: index 6 shows Infected_016, index 16 shows
Infected_026). The meaning is "how much of the brain is taken": the count of powers is enough
for speech; a one-line description of the brain picture covers the rest.

## 5. Other surfaces

| Surface | Widget / XAML | Image (Game.pak `Public/Game/GUI/Assets/`) | Note |
|---|---|---|---|
| Books, letters, notes | `Book`, `BookType` | `Book/Book_BG_B1`, `paper_Sheet`, `paper_Stack`, `scroll_A_bg`, `scroll_B_bg`, `tablet_A/B/C_bg`, `gith_disc_bg` | backgrounds say what the document is (a stone tablet, a gith disc); text is in the DC |
| Main menu background | MainMenu.xaml shows only `MainMenu/menu_logo_2` | none | the backdrop is a 3D level: `MenuLevelName` `SYS_Menuscreen_Act3_B` (GustavDev meta.lsx overrides Gustav's `SYS_Menuscreen_Act1_A`); lobby `SYS_Menuscreen_Camp_A`; levels Act3_A and Vista_A exist too. A game screenshot beats the editor thumbnails in `main_menu_scenes/` |
| Gamma calibration (first run, options) | `GammaCalibration` | `Options/gammaCalibration` | the picture to adjust against |
| Explicit content / first-time setup | `FirstTimeSetup` (SensitiveSettings.xaml) | `Options/sensitiveBG` | backdrop |
| Splash "press any key" | SplashScreen.xaml | `MainMenu/splashMsg_d` | frame of the prompt |
| Overview map | `OverviewMap` | `Map/BG3_Worldmap_A` (4096x2048), `Map/worldMap_bg` | its only text says the region is not in Early Access: leftover |
| Local map, minimap | `ls:LSWorldMap` (JournalMap, Minimap) | none | rendered from the level at runtime; no picture file |
| Option previews | OptionTemplates_Shared.xaml, `OptionType` triggers | `Options/SettingsPreview/*` (24) | each already has two text lines |
| Honour mode result | `ProofOfHonour` | gradients, party portraits rendered live | text: campaign time and end |
| Credits | `Credits` (DCCredits) | `Credits/logo_*` (6 middleware logos) | text |
| Critical hit | CriticalHitAnimation.xaml | `CriticalHit/splats`, d20 | decorative |
| NPC portraits | many widgets | Gustav_Textures.pak `Mods/Gustav*/GUI/Assets/Portraits/` (4477, ~15 KB, named by template UUID and race) | low value |
| Photo mode | PhotoMode.xaml | Game.pak `Mods/PhotoMode/GUI/Assets/Stickers/Full`, `DecorFrames` | decorative, player's own pictures |

## Not resolved

- Which painting of a loading-screen sequence is on screen (hypothesis above, untested).
- Frames of the Bink 2 films (needs RAD tools or a recording) and whether they carry speech.
- The Larian splash probably plays before the mod's Lua exists.
- The six unreferenced gazette pictures: where (if anywhere) they are used.
