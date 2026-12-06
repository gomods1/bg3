# STATUS

Read this first, then `PLAYTEST.md` (what was exercised with which character and path, what was
not, and which assumptions may break elsewhere) and `KEYS.md` (every shortcut, mod and game,
confirmed or not).

**Session 10 (visual descriptions) is the newest; the gameplay thread still continues from "Next
session: start here (written 2026-09-26, end of session 9)" in the Session 9 section.**

## Next session: start here (written 2026-12-06, story push toward act 2)

User's direction (2026-12-06): push through the rest of the story, fixing what blocks a blind
player on the way, zone by zone, and write things down for the next sessions. The user plays
their own game (QuickSave_105, goblin camp) in parallel and reports problems: don't touch it.
**Where the test game is**: save `111_mountain_pass_reached` (test branch from 103: Tav barbarian,
Gale, Shadowheart, level 3, about half HP after a partial rest with no camp supplies; Barcus freed;
Raphael met). Just arrived at "Paso de montaña"; a big beast nearby (Gale: "admire it from afar");
two level-4 gnolls 40 m east of the jump landing on the Risen Road side (save 110).
Plan, in order:
1. Mountain Pass -> Rosymorn Monastery -> Githyanki creche, then on to the Shadow-Cursed Lands
   (act 2). Find camp supplies first (half rests leave the party weak). Save at every new zone.
2. Act 2 needs **light and darkness** (the shadow curse hurts without light): research per-point
   light/obscurity (only Darkness.Obscurity per character is known), add it to Explore/Scanner
   and the move cursor before going far in.
3. Open problems found this session (below): slow approach to targets ("Buscando...", 60-85 s),
   characters missing from Nearby while on a moving thing (Barcus on the sail), Explore's 30 m
   reach (jumps now listed; long routes still cut into 30 m hops).
4. Ideas not built: discovered sub-region names as destinations (DB_Subregion; only those the
   map has revealed); a road/route-following hint toward a far bearing.
Harness for playing: `python tools/pick.py "<entry text>" [wait-for] [timeout]` (PowerShell tool:
needs the game window), `game.py lua-file tools/console/options.lua` (the open list),
`lua-server "KEY='MountainPass'" + tools/console/region_dir.lua` (bearing to a story region),
`tools/reach_regions.py KEY...` (which regions the engine can route to; slow),
`tools/console/gap.lua` (where two walkable areas come nearest: jump candidates).

## 2026-12-06 (latest): jumps in Explore, Mountain Pass reached

- **Explore lists jumps** (Game/Jumps, Exploration/Explore section "Saltos"): gaps the engine's
  routes cannot cross onto real ground (>= 80 walkable cells within 12 m) that cannot be walked
  to, e.g. "Salto de 5 metros hacia el Suroeste, desde 1 metro de aquí, andando no se llega".
  Enter walks to the edge, arms the game's Jump and opens the place cursor on the landing; Enter
  there jumps. Search ~0.5 s for 40 m. Why: north of the windmill the village side and the Risen
  Road (Waukeen's Rest, the Mountain Pass) are joined only by a 5 m gap (found with
  tools/console/gap.lua; the engine reached neither side's far regions); Tav's Jump crossed it
  ("posible" at 7.7 m: Projectile_Jump TargetRadius 4.5 plus Strength); companions jumped after
  him. Verified the list in game; the Enter flow (walk + arm + cursor) is **not yet heard**.
- Then by Explore directions (NW 37, SW 46, W 30) to "Nuevo lugar en el mapa: Paso de montaña".
  On the way the buried-treasure notice worked ("Tav ha encontrado algo enterrado ...").

## 2026-12-06 (later): story push from save 103 toward act 2 (test branch, saves 108-109)

Played by keyboard through the mod from the chapel ruins: Help on downed Shadowheart, partial
long rest (no supplies), waypoint to the Blighted Village, the village well (Investigation check
failed: a wishing well, not a way down), the windmill scene (Fezzerk scared off as a True Soul,
brake lever pulled, Barcus Wroot freed and talked to, +165 XP), Raphael's House of Hope.
Fixed on the way:
- **Downed member blocks camp and travel**: the game only said "No puedes hacer un viaje rápido";
  the long rest and waypoint commands now say who is down and that Help or a heal gets them up
  (Combat/Vitals.TravelBlock). Verified: the rest worked once Shadowheart was helped up.
- **Scene descriptions named absent companions** ("Wyll lo fulmina con la mirada" in Raphael's
  house; Wyll never recruited): clauses naming an origin companion not within 40 m are left out
  (Describe/Presence, Game/Origins; tests/lua/presence_test.lua). Verified live.
- Harness: `tools/pick.py "<text>" [wait-for] [timeout]` (choose a list entry by text + Enter),
  `tools/console/options.lua` (the open list), `region_dir.lua`, `los_to.lua`.
Found, not fixed:
- **No way to head for a place with no marker** (the main quest "Encuentra una forma de llegar a
  las Torres de Alzaluna" has none). Story sub-regions are known (DB_Subregion: "Paso de montaña"
  148 m NW of the windmill), but from the plateau north of the windmill the engine finds no route
  toward it, nor toward Waukeen's Rest or the Risen Road (NearestReachable ended within 14 m of
  the party); Explore's routes reach 30 m at most; the "Pasaje" 43 m W, 13 m down: "no se ha
  encontrado camino". A sighted player follows roads on the map. Needs design: longer Explore
  routes, roads, or region names as destinations once discovered.
- **Slow approach**: 85 s from Enter on Barcus (11 m) to his dialogue ("Buscando..." phase);
  the brake lever, 24 m: ~60 s.
- Barcus was missing from Nearby while the sail turned; listed once the windmill stopped.

## 2026-12-06: terrain scanner and cover map in fights (user: "un mapa de coberturas o un escáner del terreno en vez de una ayuda")

Facts, never advice (Combat/TerrainFacts, Combat/Scanner, Game/Terrain; server channel
Sightlines), verified at the goblin camp fight (Gale, Tav vs Stimk, Teghun, a tracker, Booyahg):
- **Mod menu > Combate > "Escanear el terreno"**: the places the controlled character can walk to
  this turn, by section: Aquí; Fuera de la vista de todos; Fuera del alcance cuerpo a cuerpo;
  Terreno elevado; Menos expuestos ("Ninguno a tu alcance este turno" when empty). Each: distance,
  direction, height, "Lo ven 2 de 4: Stimk, Teghun", "Llegan cuerpo a cuerpo: ...", high/low
  ground, attack of opportunity on leaving, "bajo techo", cost from the game's own route. Enter =
  the move cursor there (game preview), Enter again walks. 130 places in ~280 ms, spread over
  frames.
- **Move cursor in a fight** (config `combat.cursorTerrain`, default on): after the game's preview
  each point adds who sees it, who reaches it in melee, high/low ground: a cover map to explore
  with the arrows.
- What the game gives (researched): high ground = ExtraData HighGroundThreshold 2.3 m, +2/-2 to
  attack rolls; no cover bonus (obstacles block shots); line of sight = physics ray between AI-bound
  tops (260/272 pairs agree with Osiris HasLineOfSight; the rest beyond 24 m, sight range); rays
  only on the server (the client UI thread races physics). Enemies' movement from ActionResources.
  Darkness only per character (Darkness.Obscurity), not per point: not used yet. The path request
  has a hidden `CoverManager` (AI cover): unexplored.
- Fixed in Place: hidden ground ("el suelo ahí no se ve") was dropped when the cursor opened and the
  preview of whatever was under the cursor (a balustrade above an arcade: "4 m" for an 8.5 m walk)
  was read as the target's; Enter there would have walked onto the balustrade. Now said, Enter
  refuses, and on opening/confirming the camera turns toward the point, then tries the tactical
  view (put back on close). Paths.Find got `closeEnough` (the engine stops routes 0.5-3.5 m short).
- Open: points behind scenery stay unreachable for the cursor (the tactical view left this one at
  the screen's top edge: needs a camera pan); light and darkness; reach weapons (1.5 m for all).

## 2026-12-05: whose turn, whom you control, what is left (user: "not sure what I'm supposed to do")

Goblin camp fight (Tav's sneak attack on Teghun): the log said "Turno: Corazón Sombrío, Tav" and
then every action read "no disponible" while the player controlled Gale out of turn, and Tav's
action was already spent by the opening attack. Now (Combat/Tracker, Words, Actions, Place,
TurnOrder), verified live except where PLAYTEST.md 3.5 says code only:
- Party turn: "Tu turno: A, B, a la vez. Controlas a B." + status; a one-time hint that each ends
  their own turn with Space and F1-F4 / party list switch.
- Once per character and turn, when action and bonus action are both spent: movement left, who
  else in the party still has something, "Espacio termina el turno de X".
- Switching to a party member out of turn: "No es el turno de Gale, sino de ..."; the actions list
  ("Acciones de <name>") and the Move cursor give the same reason.
- **Actions list hides what cannot be used now** (user request; config `combat.hideUnavailable`,
  default true; mod menu Combat toggle `showUnavailable`); an empty list says why.
- Turn order list starts at those acting now, marks "controlado" and "siguiente".

## 2026-12-04 (late night): Ctrl+D details everywhere (user: "details rarely says anything")

Ctrl+D said "No details" for characters in every list, for places and markers, on the HUD and in
the actions list. Now one module (Exploration/Details) answers in all of them, verified in game
at the goblin camp:
- **Characters** (Game/CharacterInfo + Screens/CharacterWords): name and title ("Sharp-Eye
  Raagg, Novice of the Absolute"), race, sex, creature type, size, class or level, HP, AC,
  relation, conditions, worn and held gear, resistances/immunities/vulnerabilities, abilities,
  features, darkvision, weight, the race's description. Party members add resources,
  background and approval ("Approval toward Tav: 14..."). Far characters (the client keeps only
  their visuals: Grat at 41 m) are read on the server (channel CharacterInfo).
- **Things**: name, rarity, value, weight, locked, hit points if breakable, fixed in place,
  weapon/armour numbers, the game's description, a treasure buried under it. A grouped Nearby
  entry ("and 4 more") says where the others are.
- **Spots** (markers, visited places): the quest and its objectives for quest markers (each
  once), the way there (length, ladders, up/down, or no way) for anything 20 m or more away, and
  what is around it (Exploration/Surroundings, split out of Ctrl+L's DescribePlace).
- **HUD**: Ctrl+D = the controlled character. **Actions list**: the spell's numbers and text.
- Also: tests/lua/require_cycles_test.lua (static require graph; it found the cycle this work
  first made), character_words_test.lua; deploy.sync_loose no longer copies the 56,000
  description files each time (`deploy.py --descriptions` to refresh them).
Not tried in game yet: Ctrl+D in combat targeting and the turn order (same code path); an NPC
with resistances (the wording is tested offline only); waypoints (act 1 has no region name).
Committed earlier work on branch `wip/2026-12-04-a11y-audit` (1c088203, not pushed); this
details work is not committed yet.

## 2026-12-04 (night): pickpocketing, world menus checked, crimes heard for real

Played in the user's game (QuickSave_103 copied untouched to `saves/105_user_goblin_camp_quicksave`;
the tests then quick-saved 104 and 105 into that playthrough, backed up as saves 106-107 — the
user's own Continue now loads the test state unless they load QuickSave_103). Walked from the
Sunlit Wetlands to Grat the Trader by the markers list.
- **Pickpocket screen (audit item 1, done, verified):** Screens/Pickpocket + Game/Pickpocket.
  "Pickpocket: Sharp-Eye Raagg", the items; Enter: "70 percent chance, difficulty 7, Dexterity
  plus 1. Enter again to steal it. If the check fails, you are noticed."; Enter: "Rolled 12
  against 7: success, Gold stolen" (save 107). A failed try closed the window; the game's log
  and the crime line said the rest (save 106). Facts in CLAUDE.md "Pickpocketing and world menus".
- **World menu on the wrong character (bug, fixed, verified):** a right click checked on Sharp-Eye
  Aggy opened Tav's menu (Tav had walked under the cursor). ContextMenu.OpenWorld reads the
  menu's target and retries once; Nearby's actions and UseFirst use it.
- World menu entries now say "a crime" (IsLegal false) and why Pickpocket is greyed ("only while
  hidden and right next to them").
- "Hiding, nobody sees you" when sneaking starts unseen (the game's log said nothing then).
- **Crime and confront lines heard from real events** (goblin camp: hiding in view is a crime):
  each witness registers its own crime id, so a line came twice: now gathered (10 s).
- Buried chest point 3 (below) turned out done already: "Looking for <name>" before the turns,
  "Still going to <name>" on a repeated Enter.
Next: the rest of the audit list (concentration and hit-chance reasons; party states). Pickpocket
risks left: valuable items (CanSteal false), noticed while the window is open. For a blind player,
finding a spot no one watches was the hard part (I used a dev probe on facing): a "who is facing
here" readout before hiding would help (Watchers says who sees you only once you hide).

## 2026-12-04: crash under SE v33, fixed by moving UI code to the UI thread (not yet played)

The user's 2026-12-03 sessions ran SE **v33**, not v32 (the log said "SE API v33: UNTESTED"). Two
of the three sessions ended without SE's shutdown line. The third left a minidump: our Tick read a
Noesis element the UI thread had just freed (details in CLAUDE.md, Script Extender facts). New
module Core/Threads: pollers, Timer, realtime waits, net replies, global key actions and the dev
channel now run inside `Ext.UI.Defer`, and net sends go back to the game thread. Offline tests pass
(threads_test.lua covers the deferred path) and the build is deployed. **Not yet verified in game.**
Next: play with the HUD, mod menu, lists, Travel and combat. Watch for anything that stopped
reacting (pollers silent would mean the Defer queue stalled) and for the SE warning, which should
now come only from router keys. Then move the router keys too: claim the key synchronously from Lua
state, run the handler deferred, and re-inject a declined key.

## 2026-12-04 (evening): audit of what only sighted players get, and fixes

User rule (2026-12-04): the game will be played blind, so everything visual must be announced,
"be super thorough". Three read-only audits ran: game widgets vs the mod, story signals in all 21
Osiris logs, and the user's real sessions of 2026-12-03.

**Key finding from the user's sessions:** both real sessions ended in an unintended fight at the
goblin camp's outer checkpoint. In S1 Tav picked up a goblin guard ("Assault_Zero_Damage") and
threw it at a worg; in S2 Gale's main-hand attack hit Worg_001 ("Assault_Monster"). The checkpoint
turned hostile. A sighted player sees the attack cursor on a neutral creature first.

Built today (offline tests 81 pass; in-game checks noted):
- **Crime guard** (Combat/Targeting.CrimeGuard): any action but a pure heal on a living character
  outside the party who is not an enemy (combatant relation or server relation) needs a second
  Enter after "X is not hostile: attacking is a crime and starts a fight". This covers throws,
  including picking a creature up to throw it. Travel.Interact (Nearby's Enter) refuses the click
  when the hover on a character previews an attack (UIData.ActiveSlot set out of combat):
  "reason_would_attack". **Not yet tried on a real neutral.**
- **Story cues** (Server/Discoveries -> Exploration/Discoveries, channel Found):
  - hidden finds from both roll names (`GLO_CONST_HiddenItemCheck`, `GLO_HiddenItemCheck`), with
    traps named as traps;
  - `EntityEvent "StoryReveal"` ("Something hidden is revealed: ...");
  - ambushers revealed (`PROC_RequestRevealAmbush`, gathered: "Gale spots a hidden ambush: ...");
  - crimes (`CrimeIsRegistered`, real crime families only);
  - a guard coming over (`OnCrimeInvestigatorSwitchedState` -> Confronting).

  Listeners register without errors. Wording verified by simulated messages; **no real event
  heard yet.**
- **Downed and death saves** (Combat/Vitals): party VMs' DownedInfo { Active, RollSuccesses,
  RollFailures } (readable, verified). Says "X is down", each save tally, "X is back up".
- **Surprise** (Combat/Tracker): 1.2 s after combat starts, SURPRISED combatants per side.
- **Ambient subtitles** (Exploration/Subtitles): OverheadInfo's gui::DCOverheads CurrentSpeaker /
  CurrentSubtitle (DC verified, empty between lines), shared Core/SaidLines with the narrator's
  barks (one speaks it). Cost ~1 ms per 200 ms poll.
- **Characters coming into view** (Exploration/Arrivals): living, visible (on stage, not invisible
  or sneaking), named characters outside the party within 20 m, new or back after 2 min, grouped
  ("In view: 2 Goblin, Worg, 14 meters, ahead left"). Quiet in combat and dialogue; baseline after
  loads; config notices.arrivals. The 10 characters near the test spot have no name (critters?)
  and are skipped. **Not heard with real arrivals yet.**
- **Passive roll banner in dialogue**: the outcome word ("Succeeded" / "Save Failed", the game's
  handles) before the text.
- **TutorialPopup** (Screens/TutorialPopup): its bound title, description and shortcut, then the
  buttons as the generic reader finds them. **Not seen in game yet.**
- Covered already (checked): approval changes are a banner with Message.Text ("X approves"),
  read by Notices; quest, area, level-up, waypoint banners; barks in the log; turn order; game
  over (MessageBox).
- Engine fixes found while testing: the dev channel ran `Ext.Debug.Reset()` inside a deferred UI
  callback and the game vanished without a report: resets now run on the game thread. Router keys
  are deferred now (Keys.Claims; a declined key is re-injected), verified on the main menu, the
  mod menu and the character panel (I closes it through re-injection).

**Verified in game the same evening** (Nov 30 quicksave "QuickSave_103", Sunlit Wetlands ->
Goblin Camp by the mod's map markers list; "Goblin Camp" itself: no way found, "Raid the Emerald
Grove" walked to 25 m of it):
- Arrivals: "In view: Goblin Warrior, Goblin Sharp-Eye, 18 meters, ahead right, 5 up", "In view:
  Sentinel Olak, Klaw, Warrior Puce, 18 meters, left", then Bao'ek'nuk... in the camp; no flood.
- "New place on the map: Goblin Camp" (PROC_CheckSetRegionMarker) on arrival.
- Crime guard: main-hand attack on Sharp-Eye Mirg (neutral) -> "Sharp-Eye Mirg is not hostile:
  attacking is a crime and starts a fight. Enter again to do it anyway."; Escape: nothing armed,
  no fight.
- **Aim-first previews in Targeting** (Game/Aim, config combat.aimPreview): every target's
  preview comes through the hover override ~0.35 s after its name ("65 percent to hit, 4 to 15
  damage"), then the override is cleared and the real hover goes on (needed for the confirm). An
  off-screen Bao'ek'nuk 19 m away got "60 percent to hit" this way (before: camera moves, 4+ s).
  Enter while the override is on clears it first (AIM_CLEAR_MS) and retries; Close clears it.
  Confirm with the override (a click acting on the aimed target) is still untested.
- Volo's song (goblin camp) came once per line through the shared SaidLines (5-minute window).
- Not seen yet: hidden finds of traps, StoryReveal, ambushes, crimes, confrontations, spotted,
  downed, surprise, subtitles not in the log, TutorialPopup.

**Still open from the audits (in order):**
1. ~~Pickpocket screen~~ done 2026-12-04 (night), see above.
2. Concentration and casting on targets (TargetInfo: ConcentrationSpell, UIData.CastInfo), the
   reasons behind a hit chance (HitChanceDesc.Modifiers/Advantages/Disadvantages names).
3. Party states: InAutomatedDialogueCount ("Gale is in a conversation you can listen to",
   ListenToDialog), summons (Followers), IsReceivingReward.
4. Floating texts (EntityOverheads.Messages: "Immune", "Resisted"...) when not in the log.
5. Cursor information said by itself: surface or cloud under the cursor, encumbrance warning.
6. Being noticed while not sneaking: `PROC_InternSpotPlayers_Spotted_Delayed(npc, group, player)`
   (an NPC has seen you and is coming); `GAMEPLAY_Stealth` roll result 0.
7. Map places revealed (`PROC_CheckSetRegionMarker`), waypoints unlocked (`PROC_UnlockWaypoint`),
   characters appearing/leaving out of sight (`PROC_AppearOutOfSightTo`,
   `PROC_DisappearOutOfSight`), doors unlocked or destroyed.
8. Panels left to Generic: CompanionsPanel (camp roster), Withers' respec, JournalInspiration,
   LearnSpells, Combine, SplitItem, TadpolePowersTree, Henchmen.
9. Side tutorials may repeat after the mod's own context menus (`ShowTutorial(Context_Menu__items_)`
   25-34 times a session): check that Notices does not speak them again each time.

## 2026-12-04 (later): ideas taken from another BG3 accessibility mod, and buried treasure

The other mod is blindadventurer's BG3Access (MIT); a read-only copy was in Downloads. Built
today; checks were done in game at the Sunlit Wetlands save (Tav, Gale, Shadowheart by the
buried mound):
- **Buried treasure (fixed, verified):** the buried chest carries the `OffStage` component
  (server `Osi.IsOnStage` 0). Off-stage things are never listed any more: Nearby, Farther,
  WorldItems and the sonar. 72 of the 94 inventory owners loaded there were off stage, so the
  lists may also have shown other things that were not in the world. A thing with an off-stage
  container under it (Interactables.BuriedUnder) reads "Dirt Mound, buried treasure: dig it up
  with a shovel" (verified).
- **Hidden finds are spoken (Server/Discoveries -> Exploration/Discoveries):** Osiris
  `RollResult("GLO_CONST_HiddenItemCheck", roller, object, 1)` gives "Gale found something
  buried: Dirt Mound, 16 meters, right, 4 up. Dig it up with a shovel..." Verified by calling
  OnFound with the real mound. **Not yet heard from a real roll.**
- **Ready checks:** removed again the same evening. ReadyCheckGlobal is a built-in call SE cannot
  hook, and the question is a message box that the MessageBox handler already reads.
- **Harm out of combat (Exploration/Harm):** party HP polled every 250 ms (0.07 ms a call),
  gathered for 0.5 s. A mod walk is stopped and the line interrupts: "Walk stopped. Tav: minus
  7, 5 of 12 hit points." Offline tests only: **no harm taken in game yet.**
- **Glossary (Game/Glossary, tools/glossary_index.py -> Game/GlossaryIndex.lua, 63 terms):**
  Ctrl+D on spells and items adds the cards of the rule terms their description links
  ("Advantage: ..."). Offline tests only. Typed tags (spells, statuses) are not explained yet.
- **Sound (Native/bridge/src/sound.rs, Core/Sound, assets/sounds):** a cpal mixer in the bridge
  (verified: starts at 48000 Hz stereo F32). The mod menu command "Sound map of nearby things"
  (Exploration/Sonar) plays one cue per nearby thing, nearest first: pan = left/right in the
  camera frame, loudness = distance, pitch = height. It ran with 19 things and no errors. **Not
  heard by a person yet**: the user must say whether the cues, gaps and loudness work. Not
  done yet: wall tones, route-result cues, continuous beacons.
- **Aim without the mouse (Game/Aim, experimental, dev channel only):** verified that the
  PickingHelper override makes the game hover Gale (its hover card showed) with the pointer
  elsewhere. Next: wire it into Targeting for previews of off-screen targets, and test whether a
  click acts on the aimed target.
- **Not done:** room segmentation (their a11y-world-rooms.lua, a zlib port, pure Lua; it needs
  a sampled AI grid and tuning in game) and the quest helper (offline quest/trigger indexes,
  spoiler rules). Both are worth doing; both are large.

**Buried chests: was an open bug (user, 2026-12-04), all three points are fixed (point 3 was
found done on 2026-12-04 night).** Sunlit Wetlands, 2026-12-03: Nearby listed
"Wooden Chest, 2 meters" as an ordinary container. It was buried under a Dirt Mound
(`S_FOR_BuriedMound_03_09910e93-…`). The game's hidden-item roll was "GLO_CONST_HiddenItemCheck":
Tav failed, Gale passed ("That might be worth a look"). The mod never said the chest was buried.
Enter walked there, and then every click hit the mound ("reason_on_object (Dirt Mound)"). Later
tries, 2-4 m away, kept aiming at the underground chest with **no speech at all**: the player
pressed again, which restarted the attempt, and gave up. To do:
1. In game, find what marks a buried item. Candidates: the chest below the walkable height
   (Paths heights) with a mound above it, the mound's stats/tags, the story's `BuriedMound` DBs.
2. List it as "<chest>, buried under <mound>: dig with a shovel". Enter goes to the mound and opens
   its actions menu ("Use" digs when the party has a shovel).
3. A target that is close but cannot be aimed at must say why, and a repeated Enter must not
   silently restart the attempt.
Also say the hidden-item roll itself ("Gale noticed something", with what and where when known):
today only the Survival check line and the companion's remark are spoken.

## Session 10 (2026-11-30): visual descriptions (outside the roadmap, user request)

The game updated to 4.1.1.7631656 (Patch8_HotFix10); SE v32 still loads (gate: "untested").
Built and verified (details: CLAUDE.md "Visual descriptions", PLAYTEST.md rows):
- Describe/ (Data, Describer, Scenes, Video), Server/Scenes, the "Escenas" review buffer, mod
  menu commands describeAgain / describe, config `describe.*`.
- Loading screen paintings: 16 described (es/en), verified in game. Gazette (63) and illithid
  brain pictures described in images.json; **their screens are not hooked yet** (Book widget
  `IllustrationNames`, TadpolePowersTree).
- Scene descriptions: **all 4,090 cinematic dialogs written** (Message Batches, 3 batches, 4,264
  requests, 0 errored; es + en; 21,143 described nodes, 5,770 timed tracks). Checker
  `python tools/scenes/check_descriptions.py`: 0 errors, ~1,160 fit warnings (beats longer than
  their gap at a conservative 15 characters/s). Heard in game with the final data: Gale's opening
  in the chapel ruins; the brine pool scene on the nautiloid (pilot data).
- An ordinary book reads as before after the gazette hook ("Nota rancia").
- Films: both tracks heard in time in the game (Part1 18 entries, Part2 48); Escape stops them;
  the second film is recognised after character creation (bug found and fixed in the game).
- Illithid powers brain (B) described with how many areas are infected: verified.
- A story cinematic triggered by play (the nautiloid's brine pool): opening line and timed beats
  on time. Descriptions written for the first 13 nautiloid scenes (~$0.54). Book pictures (gazette) hooked, act 3 only: untested.
- Save 104_nautiloid_start_descriptions: a new game right after the second film.
- Describe this place (Ctrl+L, Exploration/DescribePlace): every named world item around
  (IsItem, not in an inventory, never a trap) grouped by kind from its stats id, lights,
  indoors/outdoors by rays upward, people, bodies, surfaces, ground, ways out. Verified indoors
  and outdoors. Nearby compared with the full item search: it misses only scenery with no use
  (benches, breakable tables), so Nearby was left as it is.
- Translations of the descriptions into 13 languages: Message Batch submitted
  (tools/scenes/translate_descriptions.py; names as {{n<k>}} tokens, Descriptions/names.json).
- Translations collected: 13 languages (es-419 fr de it pl ru uk tr pt-BR zh-Hans zh-Hant ja ko),
  0 strings missing; names filled from the game's text at runtime (verified: "Gale te tend la
  main.", "Galeがあなたに手を差し出す。"; a wrong name pick, Gale -> "Vendaval" the wind, was
  found in game and fixed in names.json: `translate_descriptions.py names`).
- Code review (subagent, read-only) then fixes, each checked offline and in the game:
  Router tells the handlers under the mod menu when a screen replaces the stack (menu + F5:
  no errors); Inventory.Use checks the item's uuid, not only its old index (note read from the
  pack); item kinds moved to the pure Exploration/PlaceKinds with tests on real stats ids (found
  a potion shelf read as a potion, a wine pitcher as tableware: fixed); engine reads of today's
  code moved into Game/ (Interactables.WorldItems, Paths.Shelter/SurfacesAround,
  Entities.CharactersNear shared with Where am I, Player.ActiveTadpolePowers); missing singular
  forms in pl/ru/uk/tr. Outputs of Ctrl+L, Where am I and the brain unchanged in the game.
  **Left for game-tested sessions** (they touch verified behaviour across many modules): Place's
  PREVIEW_SETTLE_MS on WaitForRealtime (fires at ~465 ms, Targeting's at 350); the 5 copies of
  "find a top-level widget" (Ui.TopWidget); the raw mouse messages in 8 places (Bridge.MouseMove/
  Click); Hud ReadAll vs status (story timers missing on Ctrl+R); ~30 WaitForRealtime waits
  (233 ms steps); Server/Scenes' own throttle vs Poll; Travel.follow (330 lines).
Next: hear a translated scene in another game language; the open gameplay items of session 9 (13 languages fall back to
English now); hook the gazette and tadpole pictures; hear a film track and a silent cinematic.

## Session 9 (2026-09-26): open items, then the teahouse

- **Item 1 (jumps on routes) — the teahouse was never a jump.** The engine's route exists (1088
  checkpoints, 270 m east and down the village's hill, along the river); the default
  `SearchHorizon` (32000 nodes) stopped the search. Paths.Find now asks for 256000: failures cost
  48-59 ms (the search ends when reachable ground runs out). The goblin camp and Halsin's marker
  were "unreachable" from the village for the same reason. Found with a flood fill of the AI grid
  (dev probe: both ends one walkable area) and routes planned from points along it
  (`SourceAdjusted`). The trip then reached the Sunlit Wetlands and the teahouse by markers.
  A general jump search is still unbuilt: no place needing a jump is known yet (the grid probe
  found only water pockets near the teahouse).
- **Camera squeezed against scenery**: beside a boulder the camera sat 2.4 m from Tav (the screen
  all rock, every ground click refused, the trip gave up). Camera.Distance / Camera.Unblock: a trip
  step with the camera under 6 m zooms out (PgDn) and turns it a quarter at a time; verified the
  zoom keys (600 ms of PgUp 13.1 -> 4.3 m, PgDn back to 13.1) and the turn (2.4 -> 13.1 m).
  The retried trip got past that spot (not re-heard at the same boulder).
- **Why an action is unavailable** (item 7, Arcane Recovery): the actions list now says why
  ("Furia: corazón de oso, acción adicional, no disponible, solo en combate"; "Ferocidad
  imparable, ... no disponible, solo en furia"; missing resources "sin Espacio de conjuro").
  From the spell's Requirements (Combat, Not), RequirementConditions (HasStatus('X') / status
  groups like SG_Rage) and the slot's CostSummary (Value = left, MaxValue = cost). Arcane Recovery
  costs an ArcaneRecoveryPoint (refilled by a long rest only) and refuses combat: the game's rule.
- **Self as a target out of combat**: Lesser Restoration listed the caster ("Corazón Sombrío,
  tú") and cast on her through the portrait command (Combat.TargetArmedAction falls back to the
  party member's portrait VM). Verified on Shadowheart.
- Campaign: the brothers' scene on the road (Ethel exposed, "Salva a Mayrina"), an Investigation
  roll (failed), the teahouse talk (Ethel's eye deal declined). A hidden spike trap on the way
  gave Gale and Shadowheart "Herida abierta" -> "En descomposición" -> "Carne podrida"
  (HAG_FLESHROT: vulnerable to all damage; SG_Disease, not cured by rest): Shadowheart prepared
  Lesser Restoration from the spell book and cured both. Saves 97-99.
- **Feats in level up (M6)**: the level up lists "Dote: ninguno"; Enter opens the game's 41
  feats (Ctrl+D describes; unavailable ones say why: "no disponible: Competencia con [1]" — the
  game's requirement text keeps an unfilled [1]); choosing one adds its own rows: ability points
  ("Puntos de característica, 0 de 1": Right/Left on "Fuerza 17" -> "Fuerza 18, más 1 ... completo"),
  feat skills (Skilled: the game preselects 3; skills the character has read "con competencia"),
  feat passives (Elemental Adept: "Versado en un elemento: ácido elegido ... completo"). Verified
  on a throwaway branch (900 XP given to Tav from the dev console, then save 99 reloaded): Atleta
  with Strength, Accept -> "Tav: ha alcanzado el nivel 4", Strength 18. **Not working: feat spells**
  (Magic Initiate): the rows are read ("Trucos, 0 de 2"), but the game's "Cambiar conjuro" toggle
  ignores SetProperty(IsChecked) and a mouse click, and its spell grid sits in a third column
  beyond a 16:10 screen; showing the grid by hand made its buttons exist off screen. Open.
  Level 4 in the real campaign is 854 XP away.
- Harness: `wait-log` waits for a NEW line and takes a regex (it matched the whole file, and
  `\|` literally); backup numbers past 99 parse.

- Later in session 9 (saves 100-103): Ethel attacked in the teahouse (save 100 first): she is 104/112
  HP, invisible, and summons four redcaps: far beyond a level-3 party; reloaded, left for later.
  Then fast travel to the Roadside Cliffs, the chapel ruins ("Explora las ruinas"): bandit bodies
  outside looted (Taman: thieves' tools, trap kit), the outer door and an inner door picked
  (Sleight of Hand checks read and rolled), Andorn killed, then five bandits (Mari, Barton, Cefrey,
  Torgga, Haseid) in 8 rounds by keyboard (Gale and Shadowheart downed once each, Help revived
  them). Fixed on the way: "Has usado: ." now reads the banner ("Has usado: Herramientas de
  ladrón"); Escape in targeting after a failed aim no longer opens the game menu (the cursor is
  parked before the cancel: a hover preview reads as armed); in combat, when the cursor cannot
  reach a target the mod now asks for a second Enter before the game's command (it walked
  Shadowheart past Haseid into an opportunity attack; **the second-Enter path is untested**);
  a party member at 0 HP out of combat is a target again (Help on Shadowheart).

### Next session: start here (written 2026-09-26, end of session 9)
Where the game is: save `103_chapel_bandits_won` (+ looting afterwards, not saved): the chapel
ruins' bandit hideout (inside coordinates around -172, 20, -301), party level 3 (1946 XP in total, 1046 of the 1800 that level 3 needs: about 750 to level 4), rested by a short rest.
I was walking to the last locked door of the hideout (server: DOOR_Single_Dungeon_Abbey, 28 m
from the loot chests, IsLocked 1, **not Known**, and it is missing from Nearby's door filter at
that distance — check whether Nearby/Doors leave out doors that are not Known: that would break
the "nothing left out" rule). Tav now has thieves' tools; pick it, then find "un acceso a las
ruinas" (the quest's current objective); two wall levers stand 4 m up on a balcony by the first
inner door (unknown purpose; save before pulling). An inactive explosive mine (OffStage) is near
the entrance.
Open items, in order:
1. Verify the second-Enter safety (targeting in combat, cursor cannot reach) and the Escape fix
   again in a fight. Aiming is still slow: 65 s to aim at a downed Gale lying flat, then missed;
   25 s and a miss on Haseid (item 2 of the old list).
2. The Move place cursor said "no está en pantalla" for points toward an enemy 14 m away (the
   camera did not follow): make the place cursor turn/center the camera.
3. In combat the preview "camina antes 9 metros, quedan 0 ... No te queda suficiente movimiento"
   came with 9 of 9 movement left: probably a longer path capped at 9; say so better.
4. Feat spells (Magic Initiate) in level up: see above. Level 4 is near.
5. Ethel's teahouse: come back at level 4-5 (she flees into her lair behind the fireplace's
   sliding walls; Mayrina there). Old list items 3-8 below still apply (trade stacks: Shift is the
   game's SplitItemToggle, UIData.SplitItemData + ApplySplitCommand in SplitItem.xaml, untested).
Harness notes: don't chain Space presses to end turns (each Space pair ends one character's
turn and moves to the next; a loop ended Gale's and Shadowheart's turns unused); `game.py back`
before modact; after "Coger todo" the container closes itself (no Escape).

## Session 8 (2026-09-26): review and groundwork, no story progress

A review pass over the code (the user asked for improvements before the next steps), then the
changes it led to. Nothing in the test game moved; saves 96 and 66 were loaded for checks.
- **Offline tests**: `python tools/test_lua.py` runs `tests/lua/*_test.lua` in Lua 5.4 through
  lupa (pip, PyPI) with a stub of the SE API: 38 cases for Strings (plural rules of ru/pl/fr/ja,
  lists, sentences, numbers, fallbacks), Text, Keys (both layers, claimed releases), Poll, Recent,
  Words.Status, and one that compiles every module (a syntax error no longer waits for the game).
- **Core/Poll**: the six Tick pollers (router, tracker, narrator, notices, stealth, story timers)
  share one subscriber with per-poller intervals and cost statistics (`BG3Access.Poll.Report()`
  on the dev channel). Measured on the Blighted Village HUD over 20 s: all six together about
  5 ms per second (notices the largest at 1.5 ms per call every 250 ms). Nothing to optimise.
- **Core/Recent** replaces three hand-rolled "said within N ms" maps in the narrator (log
  repeats, barks, out-of-combat repeats). Behaviour change: a bark that keeps coming back inside
  its 5-minute window now stays quiet as long as it keeps coming (before, it was said again
  5 minutes after its first time).
- **Party list** (mod menu "Miembros del grupo", Combat/Party): the party in F1-F4 order with
  HP, statuses, distance, "acting now" in combat; Enter takes control (Player.Select), Ctrl+D the
  full status. Verified with three members (save 96); F-key positions match the list.
- **Switch said at once**: a change of the controlled character right after a key the mod let
  through (Keys.Observer) or after the mod's own selection (Player.OnSelect) skips the 0.8 s quiet
  wait (Tracker.ExpectSwitch). Measured: F2 -> "Ahora Gale" within the press, F1 -> 0.3 s.
- **Targeting**: the list ranks enemies, other characters, the party, then objects (the worg pens
  entrance listed 104 targets, Birka the brawler 13th behind candles); it opens with the cursor on
  the target confirmed last in the same fight (built, untested: Birka could not be aimed at from
  the entrance, the fight was not started).
- **Notices**: banners in the 5 s after any loading screen only set the baseline (a save from
  another game read "Diario actualizado, Escapa del nautiloide" on load; verified gone on the next
  load).
- Text.Clean trims spaces around line breaks. Setup/Commands: `outOfCombat()` helper.
- Observed, not fixed: Escape in a targeting list whose action the game had already dropped
  (after a failed aim) said "Cancelado" and the game menu opened as well (the mod's Escape should
  have been swallowed; check whether the game acts on the key before SE's hook).
- Harness: the Bash tool of this session runs sandboxed and cannot see the game window
  (`game.py press` says "no game window"); PowerShell can. Lua/log commands work from both.

### Next session: start here
Unchanged from session 7: jumping on routes first (see below). Then verify in a fight: the party
list in combat, the targeting order, the last-target start.

## Current state (session 7, 2026-09-25)

Latest save: `96_village_sw_teahouse_gap` (the party fully rested at the Blighted Village's
south-west edge; the quest reward window, "Mensajes en pantalla" and many combat fixes are in; the
teahouse is not reachable by any route found). Earlier in the session:
Where the test game was mid-session: act 1, the "Templo profanado" under the Shattered Sanctum: Priestess
Gut is dead (killed by Tav alone in her chapel, looted), Tav escaped through her quarters;
Shadowheart and Gale are up in the Sanctum by the hanging cage; the goblin camp is not hostile
in this branch. Left: Dror Ragzlin, Minthara, the prisoner Liam. Saves: `67_session7_start`
(Blighted Village path, from 63) ... `73_worg_pens_won`, `74_halsin_talked`, `75_camp_rested`,
`76_minthara_talked`, `77_torture_room_won`, `78_gut_chapel`, `79/80` (branch: Tav dies later),
`81_gut_chapel_rested`, `82_gut_setup`, `83_gut_killed_rested`, `84_gut_escaped`,
`85_rested_before_halsin`, `86_chapel_door_fight`, `87_temple_retreat` (latest: the party in the
Templo profanado after retreating, nearly dead).
Session 7 so far:
- **The "resources" message** the user asked about: "No tienes suficientes recursos: Acción" is
  the game's cursor label for the main-hand attack it previews while the cursor rests on an enemy
  in combat (no dialog; nothing to dismiss; Escape opened the game menu instead). The mod's
  targeting left the cursor on its last target, so the label stuck and the HUD even took the
  hover for an armed attack (it opened targeting by itself after spells). Fixed: the cursor is
  parked on the minimap before any armed action is followed (Activate.Park; verified: label gone,
  a real attack still confirmed and killed Sarnoso); the mod's preview reads the label with its
  "[1]" filled ("No tienes suficientes recursos: Acción", from the shown text).
- Combat start/end is no longer said around the game menu, the map and other HUD-hiding screens.
- Items: Ctrl+D on inventory, equipment, loot and trade items gives the weapon's damage dice and
  type, versatile dice, properties, weapon class and whether the character is proficient, the
  weapon actions it unlocks, armour class, enchantment, weight (Game/ItemStats). The character
  panel names whose it is and follows [ ] / F1-F4 to another party member. The empty light
  source slot (no name in the game) is left out. Item moved to Gale ("Enviar a"), learning a
  scroll read ("Aprender conjuro (Necesitas 50 de oro...), no disponible").
- Barks: the same line is not repeated within 5 minutes (Volo's song looped every minute).
- Passages: a use that moved nobody falls back to the thing's menu "Usar" (the worg pens'
  entrance: the plain click got "No puedes llegar", the menu's Usar went round and in).
- Dev: `source tools/mod.sh` (modcmd, modsel, modlist), `press rbracket`.
- **The worg pens fight won by keyboard** (6 rounds, 8 enemies, Halsin allied; details in
  PLAYTEST session 7), then Halsin's talk, a long rest with Withers and the Dream Visitor.
  Fixed on the way: damage to things named right, the game's refusal reason on a failed confirm,
  a spoken notice while the camera turns to aim, equipping in combat confirmed first (it spends
  the action), an opportunity-attack warning before walking to a thing in combat, context menu
  actions confirmed ("Hecho: Enviar a: Gale"), area banners not repeated.
- Open: Magic Missile at 4 darts on two far goblins fired 2 (blocked?); aiming at targets on
  ledges is slow (hover points, camera turn, tactical view: up to 16 s).
- Then Minthara's talk, the torture room fight (won), Priestess Gut killed twice (the first
  branch lost Tav to the goblins outside her door; the second escaped through her quarters).
  Fixed on the way: the picking check (darts went to the enemy behind the chosen one), a door
  clicked shut after opening, markers' double arrival, a new armed action not followed, cancels
  checked, a close target looked at from the side, actions' availability read live, items that
  grant spells and passives described. Two fights at once work (each follows the selected
  character).
- Then (saves 85-87): an 8-enemy fight at Gut's door, lost and retreated from; fixed on the way:
  hover searches no longer overlap (wrong target, minute-long previews), confirms aim first,
  Escape over a reaction declines it, the hotbar's "cannot act" messages are spoken ("No se
  puede controlar: derribado"), trips open a shut door on the only way. Party in the Templo
  profanado at 4/1/5 HP, supplies nearly out.
- Then (saves 88-91): partial rests, food bought from Grat with the loot (supplies now said per
  item), the party regrouped, down the "Raíces nudosas" (ladder climbs down fixed: step back,
  tactical camera), Scratch befriended. Latest: `91_scratch_befriended` in the forest below the
  Blighted Village; Auntie Ethel 119 m away with no route (jumps on routes still missing).
- Then (saves 92-93): the grove reached by exploring north from the Roadside Cliffs (its gate
  opens as the party comes), Auntie Ethel met (she was in the grove), Arabella's quest completed.
  Latest: `93_arabella_done` in the Emerald Grove. Left in act 1: Dror Ragzlin and Minthara (the
  Sanctum is partly hostile after Gut), Auntie Ethel's house, the refugees' quest.

## State at the start of session 7 (session 6, 2026-09-25)

Where the test game is: act 1, Blighted Village, on the forest path below the ogres' platform
(Tav, Shadowheart, Gale, level 3; the ogres friendly after an Intimidation check). Latest saves:
`60_dug_chest`, `61_throws`, `62_marks`, `63_marks_persist`. Session 6 added: world context menus
(Acciones on things and characters: dig, pick up, examine), examining characters, whole throws,
following actions the game arms by its own keys, relations, stealth, marks, signpost memory,
the farther list as the complement of Nearby, scene waits during trips (details below and in
PLAYTEST.md). The three items of the earlier session goal (level-up spell choices, the reaction
pop-up, grouped combat log for big fights) were done and verified in session 5.

## State at the end of session 5 (2026-09-24)

Game 4.1.1.7398727, Script Extender v32 (release channel), Prism 0.18.2, NVDA. Game language Spanish.
Nothing from sessions 2 to 5 is committed yet (commit when the user asks).
Where the test game is: act 1, inside the Emerald Grove (the druids let the party pass: "Kagha
quiere verte"), near the "Salva a los refugiados" objective; Tav at 1 HP. Saves (`game.py saves`):
`12_grove_gate_won_laezel_caged` ... `17_grove_after_stop_walking`; older ones back to the nautiloid.

The three items of the session goal are done and verified in play:
- Level-up spell choices: Gale's level 2 spells picked in the game's own grid by verified clicks
  (Magic Missile, Shield), read as lists with each spell's details (Screens/LevelUp, SpellChoiceList).
- Reactions: the game's reaction pop-up read and answered (Shield used when a goblin hit Gale at
  the grove gate; "don't react" also verified); per-reaction settings in the mod menu.
- Big fights: the combat log is grouped per actor's turn (8 enemies plus allies at the grove gate).

Session 5: pathfinding checked (the engine's routes are enough, see CLAUDE.md "Exploration
facts"); travel fixes (targets snapped to walkable ground, a shut door named, ledge clicks refused,
scenes on the way end a trip silently, progress along the route, far fallback clicks, four camera
views, stuck camera nudged); Stop walking; duplicate map markers merged; **Places** (mod menu): the
named sub-areas the party has entered, remembered in the save, walk there (verified both ways in
the grove); **trading** (quick trade with Arron: buy, sell, refusals); map marker walks reach
traders the client has not loaded yet. **Player installer** (install/, `python tools/package.py`):
finds the game, gets the Script Extender from GitHub, copies files, registers the mod, desktop
shortcut without the launcher, self-test, manifest-based uninstall; verified on the real game from
a fresh profile (the release build read the EULA). **Books** read as paragraphs. **Dice roll
bonuses** (Guidance added by a verified click; totals wait for the bonus dice). Story played with
the mod: Kagha and Arabella, Shadowheart's talk, Nettie's whole scene (save 27: find Halsin).
Fixed on the way: a new answer set replacing another is announced (a number key had chosen from an
unheard list), "No option N", tutorial markup cleaned, heal results joined to the action line.
**The mod speaks Spanish** (game language detected; `Strings/es.lua`; English stays the fallback;
config `speech.language`). `tools/check_strings.py` found a shadowed key ("place_here").
**Travel never walks into dangerous surfaces** (fire killed Tav once on a route; routes are now
checked tile by tile against the walker's own surface influences). Undetected traps are no longer
listed. The "!" (wants to talk) is announced. Loading hints are read.
Latest (session 5, saves 36-40): the party walked from the Risen Road to the Blighted Village and
the goblin camp gate by heading for the quest marker ("walking to the nearest point"), talked past
both goblin posts (checks with Guidance), and reached level 3 by keyboard (Wildheart barbarian with
the bear heart, cleric, wizard spells by first letter). Fixed on the way: the needed die with
bonus dice, a total read too early, tutorial Enter, a click on a corpse, the stuck level-up intro.
Then: upcasting (Left/Right on a spell in the actions list: Magic Missile armed at level 2),
Gale's spells prepared in the spellbook, a long rest from the goblin camp (the Dream Visitor), the
Shattered Sanctum entered through its oak doors, companions talked to in under a second (a near
target that cannot be clicked is looked at first). Throw: its first step works for light items
only (heavy ones are not pickable in throw mode). Saves 36-44.
After that (saves 45-50): dialogue lines spoken when the game says them (not in bursts); rolls
fixed (reroll offered only with inspiration, "anything but a 1", Enter during the dice queued);
barks setting (all / party / none); Where am I (area, ground, camera facing, open directions,
people); Nearby groups repeated scenery ("Vela ... y 19 más") and Ctrl+D reads an item's value,
weight and description (asked of the server); walks take passages ("Entrada al cubil de
huargos") and ladders from the top, and never "use" a ladder or passage as an obstacle; a
companion's long remark no longer ends a walk; a 9-round fight in the worg pens by keyboard
(reactions, upcasts, downed and revived, death saves, game over and loading) — lost, save 50 is
before it.
Then: Travel split into Travel (the trip loop), TravelClicks (route to clicks) and TravelWaits;
only doors are used "on the way" (a shelf was opened as an obstacle); the party's chain changes
(the game's G key) are spoken; "far from you" after a walk verified; the mod's words in all 15 of
the game's languages (translation agents; tools/check_strings.py 0 errors; every table compiled
in the game's Lua; French heard); credits, the mod manager's first page, back to the main menu;
the XAML index includes the Gustav/GustavX/Patch8 pages.
Then (saves 53-57, Blighted Village): the Move cursor walks there outside combat; loot: Enter takes
one item, Space takes all; in the character panel, "Acciones: <item>" (mod menu) opens the game's
own context menu for the item as a list (send to camp, to a companion, drop, examine...: the
bucket went to Gale); the Examine window is read. Then (saves 58-60): things in Nearby/Markers have "Acciones" too (the
game's world context menu by a verified right click; a step back when the thing is underfoot):
the shovel picked up, a dirt mound dug, a chest came up (owned: the game refuses it in plain
sight); side tutorials no longer repeat; locked containers are named. Session 6: examining
characters (Acciones > Examinar on anyone in Nearby: class, subclass, race, background, HP, AC,
abilities, traits, approval), one sheet reader shared with the character panel (Game/Characters.Sheet,
Screens/SheetWords); context menus flipped at the screen's edge are clicked right. Whole throws
(save 61): an action the game arms itself (X, number keys, an item's "Lanzar") gets the mod's
targeting (Screens/Hud follows it); step 1 lists only what can be lifted (Game/Throwing), step 2
where; place clicks are checked and repeated once (a lost click). The farther list now holds
everything Nearby leaves out; trips wait out a remark that starts just after a failed click;
signposts are remembered when read from a list (Server/Signposts; not yet heard). The player's
own marks ("Marcar este lugar", "Tus marcas": Server/Marks) stand in for custom map markers.
Stealth: "Quién te ve" and announcements while sneaking (Exploration/Stealth, Game/Watchers).
Grouped speech: several log lines about one character merge ("Tav: ha recogido 1 Olla, 1
Provisiones"); area banners are not doubled; walks stuck within 5 m of a point end "as close as
the ways go". Level-up spell choices re-verified from save 38 (Gale: Misty Step, Scorching
Ray); a replay of the worg pens fight could not be started (targets out of cursor reach, see
PLAYTEST); a stealth spotting was heard for real ("Te ven: Guerrero goblin, ..." then the
goblin: "¿Tienes algo que ocultar?"). The worg pens fight replayed (save 66): reaction pop-ups
read and answered twice, the grouped log over five rounds with 7 enemies; fixes: repeated log
lines dropped, no following of an armed action that cannot be used. Next: examining characters, the world context
menu (right click on people), throw with a light object.
Later in session 5: **ways round dangerous surfaces** planned by the mod on the game's own AI
grid (Game/SafeRoute: walls, slopes, steps and burning tiles read tile by tile), verified going
105 m round a fire that closed a gully; signposts read by walking to them (Enter); detours; doors waited for while opening; character
creation name typing (Screens/TextEntry); saving (new save and overwrite, from the game menu);
game menu buttons by verified clicks; "[IE_...]" placeholders as key names; mouse-worded tutorials
get the keyboard way; the prologue replayed in Spanish with a new character (saves 32-33: "Mira",
helm fight). The main Tav game is saves 30-31 (Risen Road / chapel).
Character creation spell choices verified (wizard). Game menu: titled, Load by a verified click;
message boxes fall back to their command when the game ignores the injected key. The dev setup was restored afterwards
(`python tools/deploy.py`, dev config and profile files from before the test). The .pak was not rebuilt while the game ran: run `python tools/deploy.py` before a
player test (dev runs use the loose files). Next: more destinations (people of the area beyond the
loaded range; the map described), ROADMAP M4.

### Works in the running game (verified; details and limits in PLAYTEST.md)

Foundation
- Native bridge (version.dll proxy): Prism speech, Lua->native channel, mouse, watchdog (speaks
  when the Lua half never starts, e.g. after a crash left ModCrashSanityCheck), speech recovery
  (re-checks for a screen reader every 5 s while on SAPI; the menu's "Find the screen reader
  again" forces it). Clicks: an X1 press before each click (the game swallows the first press
  after keyboard input).
- Lua structure (CLAUDE.md "Architecture"): Core (Config file, keyed Strings, named key actions,
  Help, build Gate), Game (the only layer naming engine things), Screens (router registry,
  ListScreen with nested lists, Controls), Exploration, Combat, Net (client<->server channels),
  Server (read-only Osiris queries).
- Mod menu (Ctrl+M): every mod command, filtered to what is available now; direct keys only
  Ctrl+R (read screen) and Ctrl+D (details); any command can be bound in config.json.
- Localizable strings (Core/Strings): phrases, lists, sentences, numbers, plural forms per language.

Menus
- First-run screens, main menu (availability from the VM), difficulty, options (every tab and row
  type, key bindings read), message boxes (with check box), tutorial popups, loot (Take all),
  character creation gameplay part (choices, point buy, racial bonuses, skills, summary, random,
  finish), videos announced, saving announced.

In game
- Dialogue reader: every line with speaker, options with their tags ("Bárbaro, Fuerza check: ..."),
  Ctrl+D for a tag's meaning, answer with Enter or number keys; lines are not re-read when the
  conversation comes back after the dice roll or a tutorial.
- Dice roll screen (skill checks): check, difficulty, bonus, the number the die needs; Enter rolls;
  "Rolled 14. Total 17. Success."; Enter continues.
- History (mod menu): review buffers Events, Combat log, Dialogue.
- Story timers (the minimap countdown) announced each turn; notification banners (quests...);
  area names and "Where am I"; journal (quests, objectives, story); level up available.
- Character panel (I): inventory (use/equip by Enter), equipment (unequip), character sheet.
- Level up: features, hit points, new actions and resources, Accept; subclass list; **spell
  choices** (the game's spell panel opened by its tab, each spell with the game's title and full
  details, chosen or taken back by verified clicks on the game's own buttons: Gale 1 -> 2 done by
  keyboard); the game chains the next character's level up and the screen follows.
- "Farther things" (40-150 m) to pick destinations in the open world.
- Nearby list (game highlight + doors with state) and map markers/objectives, both with "go there
  and use it" through Travel: verified clicks along the engine's route, doors opened on the way,
  ladders climbed (click on the ladder), camera turned along the route, stops when a screen opens.
- Move (mod menu): the place cursor with nothing armed; Enter walks there (in combat the game's
  preview says the meters).
- Combat: start and turns announced with resources, turn order, status, actions list, targeting
  with the game's preview (hit %, damage, walk, attack of opportunity) and confirmation through the
  game's own command (no mouse), combat log narrated (both sides). The first fight (3 imps) was
  won by keyboard only. Shouts (Rage) confirmed on the character. Place cursor for Jump, area and
  ground-targeted actions (verified: Jump, Fire Bolt at the ground, Cleave), with who the area
  catches. Items: potions drunk, scrolls armed. Statuses with turns in status and turn order.
  Movement in combat (Move; "move toward" a Nearby entry or marker: the Move cursor at the
  farthest point this turn reaches). Objects within 3 m used by a click in combat. End-turn
  confirmation. Party switch announced. Spells: slots in status lines, spell levels, healing and
  saving-throw previews (Healing Word cast on Lae'zel). The helm fight was played to the
  transponder by keyboard.
- (session 4) Combat log grouped per actor's turn (config combat.log "grouped"/"full"): results
  per target, kills and downed first, the enemy's tail before the next turn line. Reaction prompt:
  what happened (the game's own text with the roll), each reaction with its description, use it or
  "don't react". Targets off screen: the camera is centred on them first. The game's refusal
  reasons are read ("¡Un obstáculo bloquea el paso!"). Walk-first ranged spells confirmed by a
  verified click; a command that does nothing is reported. The grave robbers' fight (4 enemies,
  10 rounds) was won by keyboard.
- Spell book (mod menu): class spells with state, prepare / unprepare. Reactions settings (mod
  menu): always / ask / never per reaction and party member.
- The goblin attack at the grove gate (8 enemies, allies): grouped narration, Magic Missile's three
  darts, Shield as a reaction. Reaching it needed a travel point typed in the dev console: no list
  offered the gate (see Known gaps: exploration).
- Targeting out of combat and objects that can be attacked (Lae'zel's cage freed by Fire Bolt).
- Rests (mod menu): short rest; long rest with the game's questions, travel to camp and the
  supplies screen (verified: full rest in camp, the night scene played). Nearby lists party
  members (a click on a companion talks to them: Gale's camp conversation).

### Rules from the user (also in CLAUDE.md and memory)
- Nothing a sighted player can reach may be hidden from the lists just because the game's
  highlight skips it; hidden-until-found objects are to be researched, not guessed.
- No magic movement: characters move and act only as a player would (verified clicks, the game's
  own commands and keys); pathfinding only decides where to click and describes routes.
- Blind players cannot use a mouse: every action needs a keyboard path; prefer game commands.
- Skip cinematics during development.
- Document thoroughly what was tested with which character and path (PLAYTEST.md).

### Known gaps (short list; the full list is PLAYTEST.md sections 3 and 4)
- Character creation: spell/cantrip and passive selectors, name, appearance, guardian.
- Combat: Throw (pick the object first), upcasting, several reactions at once, stale damage in previews
  of non-damage actions, targets the cursor cannot reach at all.
- Spells: the level-up "prepare" tab is not read (the spell book command does the same job).
- Dialogue: roll failure / inspiration re-roll / bonuses (Guidance) untested; race/deity tags.
- Exploration: Nearby = the game's highlight + doors + every other usable thing and non-party
  character within 25 m (user rule: nothing reachable may be left out because the highlight skips
  it). Open: how the game marks objects hidden until found (perception checks, secret doors,
  traps) so they are announced the way the game reveals them. Also: where am I, jumps on routes,
  stealth, traps.
- Trading, camp chest and leaving camp, map screen, save/load screens; inventory: other
  characters, drop/split/move items, weapon details.
- Side tutorials and notification toasts are not read.
- Review buffers (template_rpg 11) not built.
- The bridge cannot tell Lua that a click was refused (game not in the foreground).
- Localization: no second language table yet, the game language is not detected (M8).
- Installer, README, uninstall.

## Next session: start here (user, 2026-09-25)

The user asked to begin the next session with these open items, jumping first. Test game: save
`96_village_sw_teahouse_gap` (party rested at the Blighted Village's south-west edge).

1. **Jumps on routes.** Trips cannot reach places a player gets to by jumping (or by ways the
   pathfinder does not plan): Auntie Ethel's teahouse ("Tetería" objective) had no route from
   the Blighted Village, the Roadside Cliffs or the forest below the village (PLAYTEST session 7).
   What is known (CLAUDE.md "Exploration facts"): routes can be planned from any point by
   setting the path's `SourceAdjusted`/`SourceOriginal`, so a jump search is possible: points
   reachable from the character, landings within the character's jump distance from which the
   target is reachable, then walk there and use the character's own Jump (the Place cursor, as
   verified for Jump in combat). First find out how a sighted player reaches the teahouse (a
   path, a jump, a region that connects only once loaded), then build it and retest that trip.
2. **Slow aiming** at targets on ledges (10-16 s: body heights, box points, camera turn, tactical
   view in turn). Now announced ("Girando la cámara...") but should be faster (e.g. try the
   tactical view earlier, fewer points per view).
3. **Combat movement and use**: a Move toward something could end farther than its preview
   said; walk-and-use with one click when the preview allows (built, not heard); the
   opportunity-attack warning before a use (built, not heard); moves warn of dangerous
   surfaces (built, not heard).
4. **Stacks in trade**: a stack (Provisiones x3, 300 gold) can only be bought whole; find how the
   game buys part of a stack (split dialog / barter) and offer it.
5. **Unhandled or generic screens**: the tadpole powers screen (TadpolePowersTree, opened by
   itself once during end-turn presses: find out why); message boxes now titled "Mensaje";
   optional quest reward choices (built, not met).
6. **Still to hear in play** (PLAYTEST session 7 "Not yet heard"): the passage fallback (menu
   "Usar" when a passage click moves nobody), the "Has usado: <item>" fill, the talk-click retry.
7. Game questions seen, not explained: Magic Missile at 4 darts on two far goblins fired 2;
   Arcane Recovery unavailable after a short rest; Tav's ranged attack once unavailable.
8. Campaign: act 1 left: Dror Ragzlin and Minthara (the Sanctum is partly hostile after Gut; a
   fight at her door was lost), Auntie Ethel's house, the refugees' quest; level 4 at 1800 XP
   (Tav 796) brings feats and ability improvements, not built yet (M6).

## Older backlog (sessions 4-5)

0. **The world map, accessibly (user, 2026-09-24).** (Progress: the Explore command walks in a
   compass direction; the chapel -> grove gate trip now works by player means with it. Left: the
   map screen itself read by the mod, custom markers, faster travel.) Reaching the grove gate this session needed a
   travel point typed in the dev console: not something a player can do, and it does not count as
   a tested path. Build a proper way to read and use the map (its markers, areas, points of
   interest, the way there) and then retest that exact trip by the player's means: from the
   chapel entrance (save 08_chapel_rested) to the Emerald Grove gate, past Lae'zel's cage.

1. Exploration: research hidden-until-found objects (perception checks: compare an entity before
   and after the game reveals it), where am I, jumps on routes (Jump as the character's action),
   grouping long Nearby lists.
2. Act 1 (done: level ups, a 4-enemy fight with grouped log and reactions, rests and camp,
   Gale's camp talk): leaving camp / waypoints (fast travel), looting the grave robbers, Astarion,
   the goblin fight at the grove gate (many enemies and allies), the first trader.
3. Character creation with other classes (PLAYTEST.md section 5): spell and passive selectors,
   name entry, appearance presets, guardian; then a caster in combat (slots, upcast).
4. Notifications and side tutorials.
5. Character creation's spell and cantrip selectors (Game/SpellChoices is shared),
   then feats, ability improvements, passives. Then trading (M6), then act 1 blindfold chunks
   (M7).
6. Installer (`install/install.ps1`) + uninstall, README.
