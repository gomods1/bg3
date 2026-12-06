# PLAYTEST

Coverage map and session log (template_rpg 23). `SCREENS.md` lists what exists; this file records
**what was actually exercised, with which character, choices and game path**, what was never
exercised, and which assumptions could break on other characters, classes, branches or areas.

Rule: a row is "verified" only with a speech-log excerpt (and a screenshot when layout matters)
from the running game. Everything else is "untested", even when the code exists.

Game 4.1.1.7398727 (Patch 8 hotfix 9), Script Extender v32, NVDA, game language Spanish,
2560x1600 borderless, keyboard/mouse UI (no controller connected).

---

## 1. Test character and path so far (the only one)

| Item | Value |
|---|---|
| Difficulty | Balanced ("Modo Equilibrado"), not Honour, not Custom |
| Origin | Custom ("Personalizado"), not an origin companion, not the Dark Urge |
| Race / subrace | High Elf (Elfo / Alto elfo). Tiefling selected and reverted during tests |
| Class | Barbarian (level 1): no subclass, no spells, no deity at level 1 |
| Background | Acolyte (Acólito) |
| Abilities | default point buy (STR 17 DEX 13 CON 15 INT 8 WIS 12 CHA 10), racial +2 STR / +1 CON |
| Skills | class picks: Intimidation + Athletics (defaults); background: Religion, Insight; race: Perception |
| Name / appearance / voice | defaults (name "Tav"); appearance, voice, guardian: **never opened** |
| Path | new game -> nautiloid pod -> loot mind flayer corpse and chest -> through the Esfínter door -> "Ruta de escape" objective -> Lae'zel conversation -> first fight (3 imps) -> (session 3) "Puente de mando" objective: up two ladders ("Malla arterial"), through an Esfínter -> Shadowheart's pod: Strength check (barbarian answer), freed -> Shadowheart conversation (answers 1) -> she joins -> bridge (Commander Zhalk fight, 15-turn countdown): kills by keyboard, Healing Word, Dash/Disengage, the party walked 47 m with "move toward" and used the transponder in round 6 -> crash -> act 1 beach ("Playa arrasada") -> Shadowheart rejoins |
| Party | Tav + Lae'zel (joined through the conversation) + Shadowheart (session 3); on the beach: Tav + Shadowheart |

Consequences: every class feature, spell list, subclass, deity, origin lock, companion, area and
dialogue other than the above is untested. See section 4 for what to try next and why.

---

## 2. Save library (`saves/`, outside the game folder)

| Folder | State | Use |
|---|---|---|
| `01_nautiloid_start` | Tav (above) wakes in the pod; exploration HUD; tutorials on | exploration, Nearby, Travel, markers, first dialogue |
| `02_nautiloid_first_fight` | first fight just started (Tav + Lae'zel vs 3 imps), combat tutorial dismissed | combat (actions, targeting, narration, turn order) |
| `03_nautiloid_after_first_fight` | the 3 imps dead, exploration, at the fight's spot | travel to the bridge (ladders), Shadowheart's pod |
| `04_nautiloid_shadowheart_freed` | pod room: Shadowheart just freed (Strength check done), her conversation not started | companion dialogue, the route to the bridge |
| `05_beach_act1_start` | act 1: Tav alone on the beach after the crash, Shadowheart asleep 18 m away | act 1 exploration, companions, notifications |
| `profile-backups/2026-09-24-after-first-run` | player profile after the first-run screens (session 1) | restore first-run state |

To use a save: copy its `Tav-...` folder into
`%LOCALAPPDATA%\Larian Studios\Baldur's Gate 3\PlayerProfiles\Public\Savegames\Story\`, then Load
game (or Continue when it is the newest). In the fight, F8 (quick load) resets to the fight start.
Needed next (section 5): a cleric or wizard at character creation, a caster in a fight, a
dialogue with a skill check, a trader, a level-up, the camp.

---

## 3. Coverage map

Status words: **verified** (exercised, speech checked), **partial** (main path verified, listed
variants not), **built, untested**, **not built**.

### 3.1 Screens and menus

| Screen | Status | Verified | Not exercised / risks |
|---|---|---|---|
| First-run: EULA, explicit content, gamma, splash | verified | read, option change and restore, Accept/Continue by keyboard; after the Lua restructure too | Privacy/ToS buttons (open a browser?); gamma "Restablecer" (reset) was pressed once, harmless |
| Main menu | verified | buttons, Continue (appears once saves exist), Load unavailable without saves, New game, Options, Quit confirm | Multiplayer, Mods manager, Credits, Larian account (online: out of scope, must at least be announced) |
| Difficulty | partial | preset announced on Left/Right, Start | Custom preset settings panel, Honour mode confirmation, "More info" popup |
| Options | partial | every tab; lists, tick boxes, sliders, list buttons, headers, key bindings read, Ctrl+D descriptions, Back, Reset (not confirmed) | rebinding keys (RequestKeybindingChange flow), Apply/confirm dialog after video changes, controller tab (hidden without a controller), EditBox rows (none met), values that need restart |
| Main menu extras (session 5) | verified | back to the main menu from the game menu ("¿Seguro que quieres volver al menú principal?" Sí), the splash, the main menu's nine buttons; the mod manager's first page read ("Administrador de mods. ¡Esto es el Administrador de mods! ... Acepto las Condiciones... and." — the "and" is on screen too, untranslated) and closed with Cerrar (verified click); Credits as a list of 2403 lines ("Directed by: SWEN VINCKE"), Escape closes | the mod manager after accepting its terms (not done: an online service), profile select |
| Message boxes | partial | (session 5, goblin camp, save 43) the long rest question "¿Quieres dar el día por terminado?" answered Sí by keyboard: camp, the Dream Visitor scene (3 answers, then 2), sleep, full hit points, the camp tutorials (Enter now continues, then Finish); quit confirmation, tutorials prompt with check box; (session 4) the long-rest questions: their "Sí" command ran with no effect, the game's own key (the action's BoundEvent: UIAccept = Enter, UICancel = Escape) works, and is now used first | text input boxes (save name), timed boxes (RequestedTimer), boxes with 3+ actions |
| Character creation | partial (see 3.2) | gameplay part for the character in section 1 | everything in 3.2 marked untested |
| Tutorial popups (ModalTutorial) | verified | (session 5) Enter before choosing anything presses the first button (Continue, else Finish): it said "nothing selected" over the skill-check tutorial at the Blighted Village; map, combat, skill-check tutorials: title + text, Finish. One-step tutorials offer "Continuar" too (the game's NextStep CanExecute is true on the last step): pressing it says "This is the last page" and steps back | a real multi-step tutorial (Continue with a changing text) |
| Dice roll (ActiveRoll, skill checks) | verified | Shadowheart's pod, Strength DC 10: "Fuerza check. Difficulty 10. Your bonus plus 3. The die must show 7 or more. Enter rolls." -> "Rolled 14. Total 17. Success. Enter continues." -> back to the dialogue | failure, rolling again with inspiration (menu command built, untested), adding bonuses (Guidance, Bardic Inspiration: AddModifierCommand, not built), advantage (two dice: RolledNumber2), passive rolls (PassiveRoll widget), rolls outside dialogue (lockpicking, traps) |
| Side tutorials ("Tu turno" panel, NotificationWidget SideTutorials) | verified | (session 5, Blighted Village) spoken as they appear: "Oculto. Si atacas a los enemigos cuando estás oculto, los pillarás por sorpresa y tendrás ventaja en combate." (KBDescription handle); earlier: seen on screen, closes by itself; (session 4) a generic reader speaks every handle / context-string field of a new `UIData.UnifiedTutorials` entry and logs all its fields to the bridge log ("side tutorial: ...") | the real field names (read the bridge log when one appears), duplicates with the modal tutorials |
| Notifications (banner: quest updated/done, XP, items...) | built, partial (session 4: "Diario actualizado, Libera a Lae'zel."; a template message "[1] actualizaciones nuevas..." now fills [1] from Amount or drops it) | UIData.Notification read (Type Quest_Done, Title "Completadas", Message "Escapa del nautiloide"); the announcer baselines at start and speaks each new banner | a banner announced live (the only one met was present at start); "Diario actualizado" banners; XP/level-up/item types; DialogueNotifications (empty so far) |
| Story timer (minimap countdown) | verified | helm fight: "¡Alcanza el transpondedor antes de que el nautiloide se estrelle! 15 turns left." then each round "14 turns left"...; also in the status command | counter timers (CurrentCount/TotalCount: code path untested) |
| Area name (minimap) | verified | "Where am I": "Playa arrasada"; area changes announced ("Area: ...") | the change announcement itself not met yet (only one area) |
| Character panel (I) | partial | (session 5) "Examinar" from an item's actions opens the Examine window, now read as a list: "Examinar: Poción de curación. Poción de curación, 2. Cura y elimina el estado «en llamas». Una pócima para curar pequeños cortes y moratones. valor 20, 0,1 kg." (characters: hit points, armour class, resistances, statuses: built, not yet opened on a character — T over a hovered goblin and a right click on it opened nothing); (save 55) item actions: on the bucket, the mod menu's "Acciones: Cubo" right-clicked its cell (verified hover) and read the game's context menu as a list ("Soltar objeto. Lanzar. Añadir al acceso rápido. Objetos. Personalizado. Añadir a la mercancía. Enviar al campamento. Enviar a. Corazón Sombrío. Gale. Examinar."); G then Enter on "Gale" clicked that entry (verified): the bucket went to Gale's inventory; the menu's entries arrive a few frames after it opens (the list waits for them); Tav on the beach: Inventory (8 items with count, value, "new"), equip the hat by Enter (UseGameObject) -> "Sombrero innoble equipped", Equipment (14 slots with names from the game) and unequip by Enter, Character sheet (name, class, level, XP 251 of 300, AC 13, abilities with modifiers and saving-throw proficiency, notable traits) | other characters' panels, drinking/reading from the inventory, dropping, splitting, moving items between characters, the camp chest, weapons' damage in the list, comparisons, the side tutorial shown over it (not read) |
| Level up | partial | (session 6, save 38 restored -> 64) **re-verified**: "Pueden subir de nivel: Tav, Corazón Sombrío, Gale" on load; Subir de nivel (mod menu) chained all three; Gale: "Conjuros, 0 de 2 elegidos", Aceptar unavailable; the list of 40 spells; P -> "Paso brumoso", Enter -> "Paso brumoso elegido. Conjuros, 1 de 2 elegidos."; R, Down -> "Rayo abrasador", Ctrl+D read its details, Enter -> "2 de 2 elegidos, completo"; Aceptar -> "Gale: ha alcanzado el nivel 3."; his spellbook then held Target_MistyStep and Projectile_ScorchingRay; (session 5, saves 38-40) **party 2->3 by keyboard, twice (the second time replayed from save 38)**: Tav's subclass list (Berserker, Gigante, Corazón salvaje, Magia salvaje; Ctrl+D descriptions) -> Corazón salvaje; its **animal heart** ("Corazón bestial, 0 of 1 chosen": 5 hearts, Ctrl+D descriptions with values: "tu distancia de salto aumenta en 4,5 metros") -> Corazón de oso (TogglePassive; Accept was unavailable until then); the chosen heart then reads as a feature; Shadowheart's spell slots read from the game's own lines ("Espacios de conjuro de nivel 2 desbloqueados"); Gale's 40 spells browsed by first letter (R, P), Rayo abrasador and Paso brumoso chosen. Found and fixed: Enter on a tutorial said "nothing selected"; letter jumps (see KEYS); the chained third level up (Gale) once stayed in its intro for minutes (LevelUpStep Started, grid unclickable: every probe missed) -> closing and reopening it worked; now every click waits for IntroComplete ("waiting until the level up screen takes choices") and reopens the level up after 30 s (the replay's chain ended normally: **the reopen path itself is untested**); Tav barbarian 1->2: "Level up, Tav, 1 to 2. Hit points 14 to 23. New feature: Sentir el peligro. New feature: Ataque temerario. New action: Ataque temerario." Accept by verified click -> "Tav ha alcanzado el nivel 2."; the game then opened Shadowheart's (cleric) in the same widget: re-read ("Nuevo recurso: Canalizar divinidad", actions), accepted. (session 4) **Gale wizard 1->2 by keyboard**: "Subclase: Evocación" section (9 schools listed, Ctrl+D descriptions; not changed), "Conjuros, 0 of 2 chosen" opens the game's spell panel (tab selected by IsSelected) and a list of the 17 learnable spells with the game's titles ("Proyectil mágico, Conjuro de evocación niv. 1") and Ctrl+D details (cost, range, save, the description with values: "Hechizar persona ... range 18 meters. Sabiduría saving throw. Hechizas a un humanoide..."); Enter chose / took back spells by verified grid click, each checked on the VM ("Escudo chosen. Conjuros, 2 of 2 chosen, complete."); Accept -> "Gale ha alcanzado el nivel 2." | subclass change (SelectedSubClass SetProperty: CC path, not run in level up), feats (level 4), ability improvements, passives (fighting style...), skills/expertise, multiclass, spell replacement tab, cantrip selectors, race spell selectors, the "prepare spells" tab (**Gale's new Magic Missile and Shield are not prepared: not on the hotbar**), other resolutions/aspect ratios for the grid hints (self-correcting, untested), long spell lists that scroll |
| Waypoints (menu) | partial | in camp: "Abandonar el campamento" (GoToWaypoint: back to the chapel entrance); outside: "Campamento", "Acantilados del camino" | fast travel to another waypoint, waypoints in other regions/acts, travelling in a place where the game forbids it |
| Rests and camp | verified | Short rest (menu, the game's command): healed the party. Long rest (menu, the game's CampTravel): "¿Quieres dar el día por terminado?" (message box, Sí through the game's Enter), travel to camp, the camp tutorial, "Alguien del campamento quiere hablar contigo..." (No: talked to Gale through Nearby, which now lists party members; then Sí), the supplies screen (Descanso largo: "Suministros de campamento: 40 of 40, Restaura todos los puntos de golpe...", the three Provisiones, Selección automática by a verified click, "Descanso completo"), the night scene with a Wisdom check, autosave, everyone at full health | not enough supplies (partial rest), choosing which food to use (IsSelected on the list items works; the game picks from the selected), camp chest, leaving camp (the camp's own exit, the map), companions' approval, other camp events |
| Spell book (menu) | verified (wizard) | Gale outside combat: "Mago, 4 of 5 prepared", 12 entries (cantrips, level 1 spells with state, Arcane Recovery); Magic Missile and Shield prepared by Enter (ToggleCharacterAction), Witch Bolt unprepared; a full book refused with the reason before asking the game | a cleric's book (all class spells, prepare any), sorcerers/bards (known spells: nothing to prepare), multiclass books, in combat (the game refuses: said as "not allowed now"), Ctrl+D details on class actions |
| Reactions settings (menu) | verified | party members with their reactions; Tav's attack of opportunity cycled ask / never / always with Left/Right, read back when the game applied it | reactions of other classes (Shield, Hellish Rebuke...), Ctrl+D descriptions (read from the VM, not heard yet) |
| Farther things (menu) | verified | beach: 12 destinations 61-128 m (Puerta antigua, Bolsa de Gale, Antiguo círculo de sellos, Escalera, Trampilla...); travelled 96 m to Gale's bag | what lies beyond the loaded range (about 150 m) |
| Journal (menu) | verified | categories with counts, the main quest, its objective and story step | quest updates while playing (IsUpdated), subquests, completed quests' texts, "show on map" |
| Loot / container | partial | (session 5, Blighted Village, save 53) a barrel opened from Nearby (the walk went round a wall); Space said "nothing selected": it is now the game's take-all ("Tav: ha recogido 1 Olla."); Enter on an item takes that one (TakeItemCommand.ActionCommand with the item, what a double click does: "Tav: ha recogido 1 Provisiones", the list then reads "Vacío"); mind flayer corpse, "Cofre cartilaginoso", the beach backpack reached through Nearby (containers): items with value, description, Take all ("Tav ha recogido 1 Sombrero innoble.") | taking one item (TakeItemCommand needs a multi-binding), stolen items, containers inside containers, trade context, multiple containers at once |
| Dialogue | partial | Lae'zel on the nautiloid: every line with speaker, options, answer by Enter and by number keys, Ctrl+R; (session 5, save 25) Shadowheart's companion menu: a new answer set that replaces another with no spoken line ("Cambiar de tema") is announced again ("4 options"; before the fix a number key then chose "Debemos separarnos" from a list nobody heard, and the game's own "Lo cierto es que no. Quédate conmigo" undid it); a number with no option says "No option 9"; Kagha's scene with class and skill tags ("Bárbaro, Intimidación check") | see 3.4 |
| Map (JournalMap, key M) | partial | (session 5) a marker walk that succeeds (see Travel); the grove's location marker (29 m under the ground) is reachable now (snapped to walkable ground); duplicate markers merged (five "Arboleda Esmeralda"); (session 4) the map tab as lists: where am I, "Markers, 4" (quest markers named after their quest when unnamed: "Pídele ayuda a la sanadora Nettie, objective, North, 126 meters", with compass direction and distance, north up as on the map), "Waypoints, 2" (Enter = fast travel); Enter on a marker closes the map (the game's Escape) and walks there: Nettie's marker gave "no way there was found" (inside the grove, gate still closed: expected) | a marker walk that succeeds from the map, the other tabs (quests, inspiration, dialogue, tutorials: generic), custom markers (placing one), the map's area names (regions have GUIDs only), markers on other levels |
| Saving overlay | verified (announced) | "Saving" | the save screen (not built) |
| Load game (menu command, widget LoadGame) | verified | "QuickSave_8, Naturaleza, 24/9/2026 14:27, played 5 h 17 min" (18 saves, newest first); Enter selected it (SelectedSave) and loaded with the game's Enter (SE blocks DCSavegames commands) | the "unsaved progress" warning box, loading from the main menu, cloud/crossplay rows, deleting saves (SE blocks it) |
| Videos | verified | intro and post-creation cinematic: "Video. Escape skips it." (no widget visible, settles 1.5 s) | videos that cannot be skipped |
| Film descriptions | verified | (2026-11-30, new games, Balanced, random character) Part1: all 18 entries spoken in time, 0.1-99.5 s after the film was seen; Part2 (48 entries, opening recaptured): its own track after character creation (fixed: the HUD flashes between creation and the film, so the film is chosen by the last real screen); Escape on either film stopped the track at once | Part2 heard to its end (only its first minute was); the track while a screen reader is slower than ~15 characters/s |
| Loading screen paintings | verified | (2026-11-30) first load: painting 15 described; act 1 quick load in the chapel ruins: the LSImageSequence's Source named painting 12 (the valley), described before the tips | rotation to the next painting on a long load, act 2/3 sets, creche; the tutorial load said painting 13 (verified); the load into character creation (0.7 s) said only its tip, no painting (left so: a picture shown for under a second is not worth a long description over the screen that follows) |
| Book pictures (gazette) | partial | ordinary books unchanged after the hook (2026-11-30, chapel ruins: "Nota rancia" from the inventory read as before, title and 2 paragraphs, no picture lines). The nautiloid's "Tablilla de runas" opened no Book widget (click or "Leer (Tav)"). Gazette issues: act 3 only | a gazette issue |
| Describe this place (Ctrl+L) | verified | (2026-11-30) chapel ruins' refectory: "Interior, bajo techo. Luces: Brasero: 2, Vela: 3... Muebles y objetos grandes: Banco de granito: 3, Mesa: 2... 5 cuerpos. En el suelo: sangre. Sobre piedra. Salidas: ..."; Sunlit Wetlands: "Parcialmente a cubierto" (trees over some of the 5 sky rays), herbs as plants, no traps (Disarmable items are never described: undiscovered ones are invisible). Ctrl+L pressed during a hot reload reached the game (an Inspiration screen opened) | caves, Underdark, camp, a city street, night |
| Illithid powers brain | verified | (2026-11-30, nautiloid start, save 104) B: "TadpolePowersTree", then the brain described and "Ninguna zona del cerebro está infectada todavía." (all 26 powers are listed; only State Active count) | a character with powers taken |
| Scene descriptions | verified | (2026-11-30, chapel ruins, game 4.1.1.7631656) talking to Gale (context menu "Hablar"): the server's dialog manager reported Gale_InParty2_Nested_TopicalGreetings then Gale_InParty2 and each node; "Gale extiende la mano hacia ti." spoken as his "¿Puedo?" node started (artifact topic; declined by Persuasion, nothing given, not saved) | (2026-11-30, nautiloid start, new game) the brine pool ("Criadero", walked to with Nearby): "_start" said just before the narrator's first line; option 1 (reach into it): its timed track said "Alargas la mano hacia el depósito." at the node's start and "El recipiente estalla..." 2,405 ms later (track: 2.4 s), then the game knocked Tav down | a long silent cinematic in play (CRA_Crash's track was fed to the client in game: its 11 beats came 4.6...67.5 s after the start, each within 0.1 s; some beats were longer than the gap to the next, so the writer now keeps each one inside its gap), alias nodes in the game, camp and romance scenes, multiplayer |
| In-game (HUD only) | verified | router stays silent and claims no keys | |
| Loading screen | verified | "Loading" | loading tips text |

### 3.2 Character creation matrix

Verified only for Custom / High Elf / Barbarian / Acolyte (section 1). The code reads every
Selectable* list generically, so other choices should list, but these paths were never run:

| Variant | Why it matters | Status |
|---|---|---|
| Origin characters (Astarion, Lae'zel, Gale, Shadowheart, Wyll, Karlach) | race/class locked (`IsLockedRace/Class/Body/Appearance`), the section should say "fixed by the origin" | untested |
| The Dark Urge | special origin with its own lock rules and story | untested |
| Subraces other than High Elf / Asmodeus tiefling; races with no subrace | Subrace section shown only when the list is non-empty | untested |
| Half-elf, human, githyanki ... (race skill or cantrip choices) | `AllSkills.RaceProficientSkills` group and race spell selectors (`RaceProgressionDetails.SpellSelectors`) | untested; spell selectors built (shared with the level up), untested here |
| High Elf cantrip ("Truco de alto elfo") | a race cantrip selector exists for this very character, left at its default | built (Screens/SpellChoiceList), untested: the grid hint is the level up's (a guess) |
| Cleric | deity (`SelectableDeities`) and subclass at level 1, spells to prepare | deity/subclass sections built, untested; spell selectors built, untested |
| Warlock, sorcerer (draconic ancestry: `IsDraconicSorcerer`), wizard | subclass at level 1, cantrips and spells | subclass built, untested; spell selectors built, untested |
| Rogue, bard (expertise) | `ExpertiseSkills` group | built, untested |
| Fighter, ranger, paladin, druid, monk | fighting styles / favoured enemy / other passive selectors (`PassiveFeatures`, class passives) | **not built** |
| Name | text input on the appearance page (ChangeCharacterName) | **not built** (default "Tav" used) |
| Appearance, body type, identity, voice | Appearance step; presets and "random appearance" at least | **not built** |
| The guardian ("dream visitor") | second creation (SetCharacterCreationStep Companion) | **not reached**: after "Aventurarse" the game went straight to the cinematic in this run |
| Random character ("Valores aleatorios") | button built | untested |
| Point buy edge cases | 0 points left, max 15 base, min 8 | increase/decrease verified at 0 points left |
| Racial bonus moved onto the same ability as the other bonus | the game may forbid it | untested |

### 3.3 Exploration

| Feature | Status | Verified | Not exercised / risks |
|---|---|---|---|
| Nearby list (menu) | partial | (session 6) a walk back to a mark at the foot of stairs stalled 3.5 m short (every click on the spot picked the step above, where Tav stood) and ended "algo bloquea el paso"; a stall within 5 m of a point now ends "Lo más cerca que llegan los caminos: ... está a 4 metros" (heard); entering the village said "Aldea marchita" and "Zona: Aldea marchita" together: the banner copy is dropped (not heard since: no area crossed); (session 6, save 63) **stealth**: two goblins at the Blighted Village path 2 and 6 m away: before hiding CanSee true for both, after the game's C ("Tav: Esconderse, ha recibido el estado «Ocultación»") false for both: "Quién te ve" -> "Nadie te ve"; C again -> "Te ven: Guerrero goblin, Goblin Ojo Avizor" with the game's "ha perdido el estado: «Ocultación»"; then, sneaking on the path, the goblins spotted Tav: "Te ven: Guerrero goblin, Goblin Ojo Avizor", the game's "ha perdido el estado: «Ocultación»", "Te ven: ... Camorrista Brek" (the first two said again: now only new watchers are added) and the goblin: "¿Tienes algo que ocultar?"; not yet: stealing while hidden; (session 6, save 61) **marks**: "Marcar este lugar" beside the Blighted Village sign -> "Marcado: Bosque, junto a Señal"; walked 7 m away with Move ("Caminando", "Llegada"); "Tus marcas": "Bosque, junto a Señal, 7 metros, detrás, 3 más arriba", Enter walked back (a click landed on Shadowheart and selected her; Travel selected Tav again), Delete (SDL name "DEL") removed it; a mark made, quick-saved (save 63), quick-loaded: still listed; (session 6, save 61) the Blighted Village sign (28 m away, 8.6 m below the ogres' platform) was in neither list: now in "Cosas más lejanas" ("Señal, 28 metros, a la derecha, 9 más abajo"); the walk there stalled twice without a word: the ogres' ambient talk ("Fank: ¿Gallina?") opened a Dialogue for 11 s 230 ms after the clicks it spoiled had failed; trips now look again 1 s after a failure and wait a passing remark out (the second walk got there: 25 m down the stairs, many clicks refused as hidden, camera turns, "Zona: Bosque"); the sign itself hangs behind a stone pillar: the cursor finds it ("Señal 6/6") but two clicks did nothing (unreachable from this side?), so the signpost memory is untested; Nearby named a live "Guerrero goblin" 2 m away without saying hostile or not: characters now get "enemigo" / "aliado" from the server (Osiris IsEnemy / IsAlly toward the controlled character); here everyone outside the party read neutral (goblins, ogres: nothing added; companions: ally); an enemy out of combat is not yet heard; (session 6, Blighted Village, save 60) **Examine a character**: Gale's "Acciones" read "Hablar, Desagrupar, Hurtar (no disponible), Atacar: (Ataque con la mano hábil), Lanzar (no disponible), Examinar"; Examinar opened the Examine window, read as "Gale, Mago (Evocación) nivel 3. Raza: Humano. Trasfondo: Erudito. 20 de 20 puntos de golpe. Clase de armadura 11", abilities, traits, "Aprobación hacia Tav: 12. La relación es neutral...", "Voracidad arcana"; Chock the ogre (walked to from 8 m; its menu opened flipped left at the screen's right side and the click still landed first try): "Chock, nivel 4. Raza: Ogro. 59 de 59 puntos de golpe...", traits; before the fix, choosing an entry left the sub-list with a cancel key that opened the game menu; (session 5, Blighted Village, saves 58-60) **Acciones on an entry** (mod menu): the shovel on the ground: "Acciones: Pala. Recoger. Recoger y añadir a la mercancía. Empezar a cavar (Tav), no disponible. Lanzar. Examinar."; Enter on Recoger: "Tav: ha recogido 1 Pala."; the dirt mound 1 m ahead (under Tav's body: the hover failed) now steps back first, then "Usar (Tav)": "Tav: Cavar.", a wooden chest came up and is listed ("Cofre de madera, 2 metros, delante, sin registrar, robar"); Enter on it twice: the narrator refuses it (owned, the owner watching: "No está destinado al uso común..."), the side tutorial "Delitos" read once (it was read twice before: its MustHide flag changed its key); containers now say "cerrado con llave" when locked (server IsLocked, asked each time a list opens; not yet heard on a locked one); (session 5, sanctum, save 47) the "all" view groups repeated scenery: "Vela, 6 metros, detrás a la derecha, y 19 más", "Brasero con pie ... y 5 más" (the "other" view still lists each); Ctrl+D on an item: "valor 2. No se sabe a ciencia cierta si los hermosos dibujos de estas setas..." (the template's description and value, asked of the server when the list opens); nautiloid: corpse, chest (states "empty", "not searched"), Esfínter door with open/closed; (session 3) with direction from the camera ("Mochila, 4 meters, left, not searched"; "Incubadora ilícida, 4 meters, ahead, 2 up") and, per the user's rule, the usable things the highlight leaves out (pod room: 23 entries: pods, tanks, incubators, seals, dead cultists) | using a scenery entry (Travel.Interact on chairs/tanks: untested); **objects hidden until found (perception, secret doors, traps) are listed too: how the client marks them is an open question**; very long lists (no grouping yet). Notes: the game's highlight covers a radius, not only the screen (pod room: 6 entries, 4 of them off screen), but leaves out scenery (brain tanks, chairs, tablets: 23 UseAction items within 30 m, none highlighted) and far things (the pods 42 m away); a scenery list would need a rule to keep undetected hidden things out (not solved); stealing flag, traps, very long lists; **hidden (secret) doors may be listed before they are found** (IsDoor only) |
| Loading screen hints | verified | (session 5) a hint read raw event names ("Usa CameraToggleMouseRotate + CameraRotateMouseLeft..."): events bound only to the mouse now get the mouse input's name ("botón central del ratón + ratón a la derecha"); (quick load on the Risen Road) "Cargando", then each hint as it rotates ("Puedes arrastrar objetos del mundo...", "Las superficies con telarañas..."); Ctrl+R repeats the current one | the first load of a new game, level transitions, a hint that is said just as the loading ends |
| Wants to talk ("!") | verified | (save 24, after Kagha's scene) "Corazón Sombrío quiere hablar", "Gale quiere hablar" announced (also right after loading, since the mark stays); Nearby: "Gale, 2 metros, detrás, miembro del grupo, quiere hablar" | camp requests ("GLO_Camp_RequiredTalk"), NPCs with a "!", the mark going away after the talk (not re-announced) |
| Explore terrain words | verified | (save 31, chapel terrace) each direction says the ground: "Norte, 34 metros transitables, piedra y mármol", "Sureste, sin camino, arena y agua profunda" (the beach below the wall), "Oeste, 40 metros transitables, tierra y piedra" (tile materials sampled every 3 m to 30 m) | roads told apart from open ground (not a material of their own: gravel and dirt), interiors, the Underdark |
| Dangerous surfaces on routes | verified | (session 5, saves 35-36) **way round verified**: Tav in a dead-end gully (196,343) whose only exit north was a fire patch wall to wall; Enter on the signpost 90 m away: the first grid plan started at the route's last safe point and walked Tav back up the gully (fixed: the plan starts at the walker); then the walk went 105 m round the patch (249 m in all), 10 verified clicks, no burns, arrived and read the sign; (session 5, saves 31, 34-35) Explore north-west from the Risen Road waypoint killed Tav a second time: the clicks were safe but the walk from one to the next crossed a burning patch (mapped afterwards: x 194-198, z 345-348); save 31 restored; the same walk now stops at the patch's edge, "Noroeste: no se pudo activar, hay fuego en el camino" (a step aside was tried), then west went round it safely; (session 5, saves 29-31) detours: with fire ahead and nothing clickable before it, the walk steps aside (points 5-12 m off with a safe route, nearest the target): on the wreck it stepped aside without burns but found no way round; the no-progress end now names the surface; a mound 100 m away near the chapel was reached safely ("Necesito una pala": this save line never bought the shovel); (session 5, saves 29-30) a trip to a dirt mound 89 m away crossed the burning nautiloid wreck: Tav (1 HP) caught fire and died (the reason for this check; save 29 restored); the same trip now stops 11 m in, on safe ground, "hay fuego en el camino" | clouds, surfaces that appear during a walk (checked each step), Move in combat over surfaces, a character immune to fire (its own influences decide) |
| Traps (lists) | partial | (session 5, save 29, Risen Road) 15 spike traps within 150 m, all invisible on the server: none listed in Farther any more (before, Explore had said "3 Trampa de pinchos" in range); a trap category and "trap" word in Nearby; Enter refuses ("... es una trampa: el mod no camina hasta ella") | a detected trap (listed?), disarming, a route that crosses a trap, gas vents and other trap kinds |
| Installer (install.bat) | verified | (session 5) fake game folder: install, reinstall, uninstall -RemoveScriptExtender (files and modsettings.lsx exactly as before), fresh profile (default modsettings.lsx written), foreign binersion.dll refused, desktop shortcut made and removed; real game, profile emptied (no modsettings.lsx, config.lsf): install.bat, Steam start opened Larian's launcher (closed), bing3.exe --skip-launcher: "BG3 Access loaded", the EULA read with Ctrl+R (release build) | the desktop shortcut on the real game (made after that test), a GOG copy, a Steam library on another drive, no Steam at all, install over an older BG3 Access, a machine without internet (SE download), antivirus blocking the bridge, JAWS reading the console |
| Story: the grove (session 5, saves 23-27) | verified | Tav, from the grove gate: the stone door ("Puerta de piedra", a portal item in Nearby) into the druids' hall; Kagha's scene (Arabella freed with Intimidation + Guidance); Shadowheart's companion talk; the Nettie marker walk (roots climbed as a ladder, "Aposentos de los druidas"); Nettie's scene: following her ("Te sigo") needed a walk through the open "Losa de piedra" into the workshop (nothing tells a blind player where "por aquí" is: open item), Intimidation with advantage (two dice, Guidance as a status: "Rolled 19. The other die: 11. Bonus plus 3. Total 22"), the wyvern poison received, "find Halsin" | a Persuasion/Medicine/History path, failing a check, Nettie's fight, an NPC who leads the party somewhere (escort) |
| Save game (game menu) | verified | (session 5, new game "Mira") Guardar partida -> the save screen (Nueva partida guardada by a verified click, hint measured) -> the popup -> Guardar: "Guardando", "¡Guardado completado!"; the save screen lists this character's saves ("..., Intro la sobrescribe"); Enter on one: "Sobrescribir archivo guardado. Botones: Sí, No." (its runtime-string text reads as "[1]" and is left out), Sí: saved; (Tav, save "Capilla") the popup's "Descripción: el que da el juego", typed "Capilla", Guardar: the load list shows "Capilla, Naturaleza, 24/9/2026 19:57" first (lists are now sorted by the saves' time: manual saves have SaveID -1 and came last) | saving in Honour mode, other characters' saves (only the current playthrough is listed), descriptions with accents |
| Game menu (Escape) and message boxes | verified | (session 5) title "Menú del juego" (was the widget name "GameMenu"); "Cargar partida" by a verified click (hints measured, it sends a CustomEvent string) opened the load list inside character creation, QuickSave_27 loaded; "Menú principal" and its "¿Seguro...?" (Sí); the tutorials question at the start of character creation ignored the injected Enter: the box now runs the action's command when it is still up 700 ms later (verified by hand, then coded) | Multijugador, Dificultad, Opciones from the game menu (hints unverified), save from the game menu |
| Character creation name | verified | (session 5, new game) "Nombre: el que da el juego"; Enter: "Escribiendo Nombre: vacío..."; typed M i r x, Backspace ("x borrado"), a; Enter: "Nombre: Mira"; the game's name box showed "Mira" (Naming page screenshot) and the game started with "Ahora Mira" | accents and ñ (not typed: keyboard layout unknown to Lua), names with spaces, an origin character (CanEditName false: the item is not offered) |
| Tutorial keyboard hints | partial | the 8 tutorials worded for the mouse found in TutorialUnifiedEntry (Spanish texts with "clic", "botón", "arrastra"); the title handle of "Terminar el turno" maps to "Ending your Turn" and its hint "Con el teclado: Espacio termina el turno; ..." | heard live after a tutorial (each shows once; next new game) |
| Game text placeholders | verified | "pulsa [IE_QuickSave]" in a loading hint is now "pulsa F5" (Loca.Text, Vm.ContextText) | other [IE_*] events, controller glyphs |
| Character creation spell choices | verified | (session 5, new game, custom high elf wizard) "Trucos, 3 de 3 elegidos", "Conjuros, 6 de 6 elegidos" and the high elf cantrip as sections; the lists with school and level ("Grasa, Conjuro de conjuración niv. 1, elegido"); Mano de mago taken back and Salpicadura ácida chosen, Ola atronadora taken back and Risa horrible de Tasha (item 21 of 23) chosen: every verified click on the first probe | clerics and druids (prepared spells, domain spells), warlock, sorcerer, the ranger's and other choices in the same panel, a full list that scrolls |
| Dice roll bonuses | verified | (session 5, save 45, sanctum) a failed check offered "roll again with inspiration" with 0 points (the command's CanExecute was true; the game's button needs InspirationPoints > 0): now offered only with points; DC 2 said "the die must show 1 or more": now "anything but a 1 succeeds" (natural 1 fails, natural 20 succeeds); Enter right after the spoken result did nothing (the dice still rolling): it now waits for the ready state; (session 5, save 37, Blighted Village gate) after adding Guidance the mod said "the die must show 13" (the game's TargetNumber ignores bonus dice): now "the die must show 9 to 12 or more, depending on the bonus dice"; the result with two dice and Guidance: "Sacas 14. El otro dado: 14. Guía: 2. Bonificador más 4. Total 18. Éxito" (about 20 s after the roll: the bonus die animation); at the goblin camp gate a plain +2 check said "Total 14" (ResultNumber lagged the die): the total now waits for die + bonus; (session 5, save 24, Tav's "Bárbaro, Intimidación" check against Kagha, DC 15) the setup names the bonuses ("Bonuses you can add: Guía from Corazón Sombrío, 1d4. Control M adds one"); Add Guía (mod menu) clicked Shadowheart's Guidance in the game's bonus list (third probe; hint corrected); "Guía added. Bonus plus 3 to plus 6"; result waits for the bonus die: "Rolled 18. Guía: 4. Total 24. Success"; Arabella freed | taking a bonus back (RemoveModifierCommand, untested), several bonuses from several companions (grid positions per portrait), Bardic Inspiration, rerolling with inspiration (no inspiration point yet), advantage from a boost, a failed check |
| Books (screen) | verified | (session 5, save 22, Tav in El Hueco) "Aventuras ilustradas de Balduran" reached with Travel.Interact (a click on it opens it): title, 15 paragraphs from BookFullText, Escape closed | books with illustrations or several entries (Entries, IllustrationNames were empty), recipes, letters found in containers, a book read from the inventory, spell scrolls learned from a book |
| Trade (screen) | verified | (session 5, save 20, Tav with Arron in the grove, reached by the map marker walk and "¿Qué vendes?") gold line, Buy list (53 goods with trade prices), Sell lists per party member (coins left out), sold "Sombrero innoble" (gold 7 -> 9), bought "Seta de huevo de dragón" ("Bought ..., 4 gold left"), a 13-gold hat refused with both prices, Ctrl+D description, Escape back and closed | barter mode (offers, balance, persuasion), wares (marking, Vender mercancía), buy-back, stacks (buying one of many), the trader running out of gold, stolen goods, trading as another party member (CurrentTradingCharacter), trade opened from a companion |
| Places (menu) | verified | (session 5, saves 18-19, Tav) "El Hueco, you are here", "Estanque sagrado, South-west, 35 meters"; Enter walked El Hueco -> Estanque sagrado (down the stairs under the stone arch) and back, "Arrived" as soon as the game named the place; the list survived F5/F8 | other levels (only the current level's places are listed), places in other acts, a place whose entry point is no longer reachable, a place renamed by the story (PROC_Subregion_Rename), several triggers with one name |
| Prologue replay (session 5, new game "Mira", saves 32-33) | verified | in Spanish: imps fight by keyboard (targets with previews, kills, "Diablillo: Virote de fuego. Lae'zel: falla", end-turn confirmation per character), the walk to the bridge (two "Malla arterial" ladders, doors), the helm fight's grouped narration ("Azotamentes: Explosión mental sobre Comandante Zhalk. Comandante Zhalk: 24 de daño psíquico, ..."), the story timer, Move toward the transponder with the attack-of-opportunity warning. Fixed: markers list now puts objectives first (Map.TypeRank, shared with the world map) and names "CharacterEnemy" markers "enemigo"; an ambient bark ended a walk silently (now: a dialogue that closes within 8 s without answers lets the walk go on; untested) | the transponder reached in this replay (done in session 3) |
| Travel (Enter in lists) | partial | (session 5, worg pens, save 51) the party unchained with the game's G key stayed behind: "Lejos de ti: Gale a 22 metros, Corazón Sombrío a 22 metros" after the walk (G again chained them; they followed); a walk "opened" a shelf beside the way as an obstacle: now only doors are used on the way (the walk back passed the shelf); (session 5, sanctum -> worg pens, save 49) a ladder over a wall: climbed up, then the route led down its far side: from the top the clicks aimed at the ladder hit Travel's own "use it on the way" (fixed: ladders are never obstacles), then Gale stood on its top (fixed: another camera view, aim high: "Bajando por Escalera de hierro"); the "Entrada al cubil de huargos" passage (a non-ladder portal) taken with a click; 268 m walk arrived; (session 5, save 47) a companion's remark that took 16 s ended a walk (the wait for remarks was 8 s; now 30 s: a conversation that needs the player still ends it when its answers come up); after a walk, "Lejos de ti: Gale a 40 metros" for party members more than 20 m away (built, not heard yet); (session 5, sanctum, save 44) talking to Gale ("quiere hablar", 2 m behind Tav) took 100 s: the click on him failed silently, then walks toward a companion who follows and camera turns, until a click landed; now a target within 8 m that cannot be clicked is looked at first (camera turned toward it), then clicked: Shadowheart and Gale conversations started in 0.6 s (both were already visible: the turn itself is untested); (session 5, new game "Mira", nautiloid replay) the first Esfínter: opened, then shut by a second click made before it finished opening, "algo bloquea el paso" -> trips now wait until a door they used reads open (up to 3 s); "hay fuego en el camino" while Mira stood beside a burning patch; exempting the route's starting stretch set her on fire (8 damage, spoken) on the way to Lae'zel's scene: now only a character standing on the surface may walk out through it; (session 5, save 29) Explore west from the Risen Road waypoint: twice "Ahora Gale" mid-walk (a click landed on Gale walking under the cursor, or on her overhead tag); ground clicks now keep a margin around companions (checked again at click time) and the trip selects the walker again with the game's SelectCharacter (Player.Select, verified: Gale -> Tav); the next walk had no switch; "Trampa de pinchos" (spike traps) came into range: whether routes avoid traps is untested; (session 5, saves 13-19) route progress measured along the engine's route (a winding route walked 8 m without getting closer in a straight line and gave up before); when the start of the route is hidden (the stone arch over the grove stairs), points up to 25 m along the route are tried; the camera tries four views (along the route, both sides, behind: Tav behind a rock in El Hueco); a stuck camera is nudged with W before Home; a click on the ground hit the strange ox walking into the cursor (its scene started: known risk); map marker walk from the grove entrance down the stairs to "Salva a los refugiados" (Tav): arrived; clicks on a ledge beside the stairs are refused now (the engine's route to the picked ground must end on it); the druids' scenes on the stairs (Arabella, then Jeorna: "No busco problemas" -> "Kagha quiere verte") end the trip silently; "Entrada a las ruinas" from inside the grove: "Verja levadiza reparada is closed on the way" (the portcullis shut after the gate fight); the grove stairs loop (before the ledge fix) ended with "the way does not get any closer" after 4 clicks; Stop walking (menu, the first item during a walk to Arron): "Stopped", the trip ended at its next step with nothing more said (the character finishes the step already clicked: no game key stops a walk); (session 4) an autosave on the way no longer ends a trip (the save overlay is not a blocking screen); lists put living characters before the dead (a dozen bodies after the gate fight); from the map: the grove gate -> inside the grove ("Area: Arboleda Esmeralda", "El Hueco") toward Nettie's marker, slow on the stairs down (3-4 m per click);  looting a body lying under the character (Warryn in the rubble, 0.5 m): every aim point hit Tav, so the trip steps 2.5 m toward the camera (a verified ground click) and clicks again: the loot opened ("Warryn. 5 items", Coger todo); a target found under the cursor on the way is clicked as the interaction; 14 m to the chest; 51 m from the pod to "Nos" through a door; objective marker walk; (session 3) from the imp fight to "Puente de mando": two ladders climbed by clicking them ("Climbing Malla arterial"), a closed Esfínter opened on the way, camera turned when no route point could be aimed at; Shadowheart's pod and Shadowheart reached with Interact | jumps and other portals (still "needs a jump or a climb"), water, narrow ledges, elevators, level transitions, party follow behaviour, stealth while walking, traps on the way, walking in combat with Travel (use Move instead) |
| Move (place cursor, nothing armed) | partial | (session 5, worg pens, save 52) outside combat: the cursor reads "6 hacia delante, 5 a la derecha, a 7,8 metros. el suelo ahí no se ve, posible"; Enter used to click there once (Tav walked 1.7 m): now it walks to the point with Travel ("Caminando" ... "Llegada", 8 m, arrived); in combat (Lae'zel): preview "uses 4 meters of movement, 1 left", Enter walked 4.4 m | outside combat (a click-to-move; should work like Travel's clicks), difficult terrain, surfaces (the preview's SurfaceMessage is read, never met), jumping gaps |
| Doors | partial | door on the route opened and announced ("Opening Esfínter on the way"); state from the server | toggling a door from the list did not verify on the open sphincter (click point); locked doors (lockpick, keys), trapped doors |
| Walking toward an unreachable marker | verified | (session 5, saves 36-38) "Campamento goblin" quest marker 240 m away, no route (closed gates; ErrorCause 1): "Ningún camino llega hasta allí; buscando el punto más cercano" (2.1 s of route probes spread over frames), "Caminando al punto más cercano, a 96 metros"; the walk passed dead travellers (a click landed on a body and opened its loot: clicks now wait for a steady pick) and reached the Blighted Village, whose goblin ambush dialogue took over (Intimidation with advantage + Guidance: let through); the next walk toward the same marker reached the goblin camp gate (Sentinel Olak, Intimidation: let through) | the same from the world map screen (same code path, WorldMap.goTo), Places |
| Map markers / objectives (menu) | partial | "Ruta de escape" objective, a marked character | custom markers, waypoints, markers on other levels/areas, several quests |
| Camera turning | verified | turns along the route / toward a target with Q/E | tactical camera (O), camera near walls |
| Where am I (menu) | verified | (session 5, sanctum, save 45) "Santuario destrozado. Sobre piedra. La cámara mira al Norte. Se puede caminar 6 metros hacia Norte, Noreste, Este, Sureste, Sur. Cerca: Guerrero Nrog, Guerrera Trinzas, Gruz Ojo Avizor y 3 más." (open directions: straight routes of 15 m, else 6 m indoors) | outdoors, an area with nobody around |
| World cursor, scan | not built | | |
| Stealth, traps, perception | not built | | |
| Camp, rest, fast travel, waypoints | not built | | |

### 3.4 Dialogue

| Case | Status |
|---|---|
| Lines with speaker, narrator lines, player lines (LineType Avatar) | verified (Lae'zel) |
| Options, answer by Enter, by number keys | verified; (session 4) answers now go through the answer's own SelectAnswerCommand: the 6th of Lae'zel's answers ("Marcharte"), scrolled out of the game's list, ignored both its number key and the injected key before; number keys 1-9 are the mod's in dialogue |
| Answer tags (skill checks, class/race tags, [leave], attack) | verified for class and roll tags (Shadowheart's pod): "3. Bárbaro, Fuerza check: Persevera..."; Ctrl+D reads the tag's tooltip. Race, deity, [leave]/attack tags not met |
| Dice roll screen (skill checks, inspiration, bonuses) | verified for a plain check (see 3.1 Dice roll) |
| Unavailable options (`Enabled` false) | untested |
| Companion reactions ("X approves") | not built, not seen |
| Group dialogue / speaker selection / "listen" mode | untested |
| Cinematic dialogue without options, automated dialogue | the pod scene played before the reader existed; untested since |
| Dialogue during combat, dialogue ending in combat | ending in combat: seen (Lae'zel -> imp fight) |
| Trade from dialogue | untested |
| Barks setting | partial | (session 5, sanctum) Volo's song in the goblin camp was a line every few seconds over everything; the mod menu's "Comentarios" command cycles all / the party's only / none (speech.barks, saved) | hearing the difference in a crowded place, the events history holding the muted barks |
| Dialogue lines timing | verified | (session 5, sanctum, saves 44-45) History gets a whole exchange at once (the Dream Visitor's last five lines in one burst; Trinzas' two lines voiced 11 s apart arrived together); the reader now follows the current line (ActiveDialogue.BodyText) and speaks each History line when it is said (measured: 0.4 s after it showed), the player's own answer just before the reply, and whatever is left when the options come up | a cinematic with no BodyText, lines the game skips (Space) |
| Dialogue history buffer | verified: History command, Dialogue buffer (cleared when another conversation starts). Re-entering a conversation after the dice roll no longer re-reads its old lines |
| Companion joining | verified (Shadowheart: lines, options, XP lines) |

### 3.5 Combat

| Feature | Status | Verified | Not exercised / risks |
|---|---|---|---|
| Combat start / end, whose turn | partial | "Combat: 3 enemies", "Turn: Tav, Lae'zel" with resources, "Turn: Diablillo", "Combat over" (now said after the last log lines) | surprise rounds, joining fights, allies/neutrals in combat, fleeing |
| Combat log after a level change | fixed | the game refilled the log after the nautiloid's loading screen and the old fight was read again; now the log is only counted during loading and 5 s after | other level changes |
| Combat log narration | partial ((session 6) several lines about one character merged, checked with synthetic units in the game's Lua: "Tav: ha recogido 1 Olla, 1 Provisiones, 3 Oro.", "Tav, Gale: ha recibido el estado «Alentado».", "Tav: ha recogido 1 Olla, ha perdido el estado «Ocultación». Gale: ha recogido 1 Pala." (one shared word, "ha", is not enough), "Tav: gains 2 gold, loses 1 gold."; a skeleton looted with Space gave one line only, so no live merge yet; gate fight: 8 enemies with 6 allies, 10+ rounds: one line per actor's turn, allies included; "Osgo, Huargo, Camorrista goblin: ha recibido el estado «Grito de guerra temerario»"; Grease saves and knock-downs said with the goblin's action) | our attacks (used, damage, killed, XP), enemy turns (attack, miss, "Virote de fuego" spell, fire damage), rounds, healing ("Han curado a Tav un total de 10 puntos de golpe."), statuses gained/lost; an identical line logged twice in a row is said once. (session 4, grave robbers fight, 4 enemies, 10 rounds) **grouped mode** (config combat.log, default): one line per actor's turn, results per target: "Warryn: Ataque a distancia. Tav: 2 de daño perforante.", "Corazón Sombrío: Llama sagrada on Taman. Taman: ha fallado una tirada de salvación contra Llama sagrada, 7 de daño radiante." with the kill said first ("Tav ha matado a Quelenna. Tav: ..."), downed first ("Gimblebock ha dejado en estado «moribundo» a Corazón Sombrío. ..."), reactions ("Gimblebock ha usado Ataque de oportunidad" as an action), self statuses without repeating the name ("Tav: Correr. ha recibido el estado «Correr»."); the enemy's tail is said before the next turn line (Tracker flushes); an enemy's own Dash ending after its turn is kept in the buffer only | a very large fight (the gate, 6+ goblins with allies), "full" mode after the change (old path), an actor acting twice with a pause >1.5 s is said as two lines ("Warryn: Saltar." then "Warryn: Ataque a distancia."), allies' turns (neutral/ally relations), concentration lost, dying party member's death saves ("Corazón Sombrío ha fallado una tirada de salvación de Tirada de salvación contra muerte." is said as the game writes it) |
| Mod menu (Ctrl+M): the commands available now | verified | in combat: Actions, Turn order, Status, Nearby, Markers, Read screen, Details, Help, speech items (11); over the Actions list, "Read the screen" read the list underneath and gave it back | over game screens (options, dialogue, loot): which commands show there; screen-specific commands (`handler:Commands()`) not used by any screen yet |
| Jumps in Explore (2026-12-06) | partial | Risen Road side after the jump north of the windmill (save 110): "Saltos" section listed 3-4 jumps within 40 m ("Salto de 5 metros hacia el Suroeste, desde 1 metro de aquí, andando no se llega"); the first jump itself was done by Actions > Saltar with the place cursor on the landing (7.7 m "posible", Tav landed; Gale and Shadowheart jumped after him) | Enter on a listed jump (walk to the edge, arm, cursor): not heard yet; jumps up (TargetCeiling 0.8 m); fall damage on drops (MAX_DROP 4 m); jumps in combat |
| Downed member blocks travel; absent companions in scenes (2026-12-06) | verified | chapel ruins (save 103): long rest refused while Shadowheart lay downed, worked after Help; Raphael's House of Hope: "Wyll lo fulmina con la mirada" filtered out live (Wyll not recruited) | the travel hint text heard by a user; scenes at camp with companions standing 25-40 m away |
| Terrain scanner and cover map (2026-12-06) | verified | goblin camp fight (Tav attacked Teghun from QuickSave_105; Gale controlled, round 1): scan "Lo ven 3 de 4: Stimk, Rastreador Desanimado, Teghun" for Gale's spot = the game's HasLineOfSight exactly (Booyahg 18 m: no); Enter on "3 metros, delante a la derecha ... Lo ven 2 de 4: Stimk, Teghun" -> move cursor "posible, gasta 3 metros, quedan 6", Enter walked; the game then agreed (Stimk, Teghun see Gale; tracker, Booyahg do not); empty sections said; move cursor arrows: "1 a la izquierda ... Lo ven 3 de 4 ... Llegan cuerpo a cuerpo: Stimk, Teghun" per cell; a place hidden behind an arcade: "el suelo ahí no se ve", Enter refuses (camera turn and tactical view tried) | high ground and "bajo techo" never met in this camp; danger cells; a big fight's scan time; reach weapons; darkness; spots the camera cannot show (need a pan) |
| Shared party turn, out-of-turn, spent turn (2026-12-05) | verified (announcements and lists; switch line not yet) | goblin camp, Tav (Barbarian) + Shadowheart sharing round 1 after Tav's sneak attack on Teghun, Gale later: "Tu turno: Corazón Sombrío, Tav, a la vez. Controlas a Tav. <status>. Cada uno termina su turno con Espacio; F1 a F4 o Miembros del grupo cambian de personaje." (hint once a session); "Tav no tiene acción ni acción adicional. Le quedan 3 metros de movimiento. Corazón Sombrío aún tiene: Acción adicional. Espacio termina el turno de Tav." (after 1.5 s settled); actions list titled "Acciones de Tav", with unusable actions hidden (config combat.hideUnavailable, default on; mod menu Combate "Acciones no disponibles: ocultas/visibles"): "Ahora no se puede usar nada; 24 acciones ocultas. Tav no tiene acción ni acción adicional..."; turn order now starts at those acting ("controlado", "actuando ahora", "siguiente" on Booyahg) | switching to Gale out of turn (status + "No es el turno de Gale, sino de ...") and the Move cursor refusing out of turn: code only; the hidden list during an animation (CanUse false for all) reads "nothing can be used now"; an ally (non-party) sharing the turn line |
| Turn order, status (menu) | verified | HP, relation, distance, "acting now"; resources and movement; statuses with turns left ("Furia 9 turns", "Amenazado") | concentration, statuses without a duration shown differently by the game |
| Party member switch | verified | F2/F1 and the game's own switch after Space: "Lae'zel, 12 of 12 hit points. ..." in combat; not repeated when the turn line already says it. (session 8, Blighted Village, save 96) outside combat: F2 -> "Ahora Gale" spoken within the key press itself (before: 0.8 s quiet wait + poll), F1 -> "Ahora Tav" 0.3 s after; the **party list** (mod menu "Miembros del grupo"): "1: Tav, controlado, 32 de 32 puntos de golpe", "2: Gale, 20 de 20 puntos de golpe, 2 metros, detrás, Voracidad arcana", "3: Corazón Sombrío, ..."; Ctrl+D read Gale's full status line; Enter on Corazón Sombrío -> "Ahora Corazón Sombrío" 0.2 s later, Entities.Controlled() was her; the positions match the F-keys (F2 = Gale = entry 2) | the party list in combat (Player.Select during a fight; "acting now" flag); with a split party |
| End-turn confirmation | verified | Space with "Acción" or "Acción adicional" left asks once; Space again within 4 s ends the turn | movement left is not asked about (by design) |
| Spells (Shadowheart, cleric) | partial | slots in status and turn lines ("level 1 spell slots 1 of 2"), spell level in the actions list ("Palabra de curación, level 1 spell, bonus action"); Healing Word on Lae'zel: preview "heals 4 to 7", healed 5, slot spent; Sacred Flame preview "Destreza saving throw, 1 to 8 damage" (not cast: out of range) | upcasting (SpellUpcast variants: not offered yet), concentration, spells with an area, reactions (Shield...), ritual casting |
| Actions list (menu) | partial | Tav (Barbarian) and Lae'zel (Fighter) hotbars read; Dash and Disengage used by keyboard; unavailable state; items with count ("Poción de curación, 2 left, bonus action"); the potion drunk at once (Lae'zel, healed 10); the scroll of revivify armed (place cursor: its type is Teleportation); raging Tav: the scroll unavailable (as the game says) | throwing a potion at someone, other item kinds (grenades, arrows), passives excluded, hotbar pages beyond the keyboard bars, spells with slots/upcast |
| Spellbook (prepare spells) | verified | (session 5, save 40) Gale after level 3: "Mago, 6 de 6 preparados", 14 entries with the game's titles and "preparado"/"sin preparar"; Enter took back Rayo de hechicería and Dormir and prepared Rayo abrasador and Paso brumoso ("preparado, Mago, 6 de 6 preparados"); both then on the hotbar (actions list) | a cleric's (Shadowheart's) preparation, always-prepared domain spells, rituals |
| Throw (actions list) | verified | (session 6, Blighted Village, saves 60-61) **whole throws**: the fork from the inventory ("Acciones: Tenedor" > Lanzar): the game armed Throw with the fork as its object and the mod followed with "Objetivo para Lanzar: Tenedor" (62 targets, then "Un lugar en el suelo"); the place cursor 3 m ahead read "posible, de 6 a 17 de daño"; Enter's first click was lost (a second one threw it: "Tav ha tirado: Tenedor."), so Place now checks and clicks once more: the pot then went at the first Enter ("Tav ha tirado: Olla."); the game's X key: "Objetivo para Lanzar", Enter on a chair -> "Objetivo para Lanzar: Silla desvencijada" (step 2), a place under a beam read "¡El objetivo está bloqueado!", one 3 m behind "posible": "Tav ha destruido: Silla desvencijada" (Chock: "¡Basta ya!", no fight); step 1 now lists only what Tav can lift (36 of 58: chairs, barrels, crates, benches, books, the dug-up chest; not the ogres, companions — the game: "Pesa demasiado, no se puede lanzar" — nor the table, shelf, desk — "El objetivo no puede moverse por la fuerza", server IsMovable 0 — nor 50 kg book piles). Earlier: (session 5, camp, save 43) "Lanzar" arms; the first step lists 116 things in reach (items and creatures, with hit points): a candle 14 m away was hovered and the game's preview read ("no es posible, ¡El objetivo está demasiado lejos!"); chairs were not: in throw mode the game's picking returns the terrain there (heavy objects are not pickable; its cursor text says "Pesa demasiado, no se puede lanzar"), so "the cursor could not reach"; a covered target now makes the camera turn too; at the goblin camp the list order changed under the cursor (the party moved) | throwing at a creature (hostility), throwing in combat (action cost), the weight limit between 34 and 75 kg (hypothesis Strength x 2), throwing a character (a light one) |
| Reaction settings (menu) | verified | (session 5, save 45) "Reacciones. Tav, 2 reacciones. Corazón Sombrío, 1. Gale, 3"; Tav's list "Ataque de oportunidad, siempre. Ataque temerario, preguntar"; Right -> "nunca", Left -> "preguntar"; Ctrl+D the description | the "ask" prompt in a fight after a change |
| Worg pens fight (session 5, save 49, lost) | verified | (session 6, save 66: **replayed**. With the game's tactical camera (O) the targets could be aimed at: "Tres ... 55 por ciento de acertar", Tav killed it and the fight began, "Combate: 7 enemigos"; five rounds by keyboard: Shadowheart's Guiding Bolt on Zurk (16), Gale's Fire Bolt killed him (his summoned spider vanished), Rage, Magic Missile three darts on Vrak ("1 de 3 objetivos elegidos" ... "Gale ha matado a Carnicero Vrak"); **reaction pop-ups** twice: "¿Reacción? Ataca a un enemigo que se esté alejando de tu alcance. Ataque de oportunidad, Gale, Reacción; No reaccionar" (used: "Gale: Ataque de oportunidad ... falla") and one on Tav's missed attack ("Tav necesita 13 ... Ha sacado 12"); the **grouped log** over the enemy rounds ("Carnicero Vrak ha destruido: Botella de grasa ... Gale: ha superado una tirada de salvación contra el estado: Derribado", "Pulgoso ha recibido el estado «En llamas» ... después Mordisco. Tav: 3 de daño perforante"); the game logs some lines twice with another between ("Asalto de combate 3." twice): repeats within 1.5 s are now dropped (not heard again after); the game arms the main-hand attack by itself after a spell, even with no action left: the HUD no longer follows an armed action that cannot be used; a screen during a cast no longer reopens targeting. Gale and Shadowheart went down (fire from the grease); stopped in round 5 with the game menu open.) (session 6, save 50 restored -> 65: a replay to hear reactions and the grouped log again did not start: out of combat every target in the dark pens, 7 to 19 m away (a worg, the butcher on the stairs, Zurk, the bear behind the gate), refused the cursor; the camera turn toward one swung into a pillar that filled the screen; the game's tactical camera (O) widened the view but the cursor still landed on the gate. Open: aiming in tight interiors (try the tactical camera or zoom before giving up). Also found: a quick save during targeting closed the list with the attack still armed: targeting now reopens after such a screen (verified with F5).) 9 rounds by keyboard against the worg trainer, butcher, worgs, a summoned spider and three archers, Halsin (bear) on our side: Reckless Attack as a reaction (twice, both hits), Shield as Gale's reaction (listed at slot level 1 and 2), Guiding Bolt at level 2 (preview "de 5 a 30 de daño"), Magic Missile at level 2 (four darts: "Sarnoso: 1 de 4 objetivos elegidos" ... 11 damage), Healing Word at level 2 ("cura de 5 a 11"), potions as bonus actions, Gale downed three times and revived ("sin puntos de golpe, Moribundo" in the target list; "ha perdido el estado: «Moribundo»"), death saves narrated ("Tav: ha superado una Tirada de salvación contra muerte"), grease exploding into fire narrated, the game over box read ("Fin de la partida. El grupo ha sido derrotado... Botones: Menú principal, Cargar partida") and a save loaded from it. Seen: Gale blinded could target nothing ("¡El objetivo está demasiado lejos!", the game's rule); a tutorial that popped during Tav's walk to a target (attack of opportunity) left the attack undone; the end-turn confirmation expects the second Space within 4 s | a fight won from this point, a character dying for good |
| Upcasting (actions list) | verified in combat (see the worg pens fight) | (session 5, save 40, out of combat) Gale's "Proyectil mágico, nivel 1, quedan 4 espacios, acción"; Right: "nivel 2, quedan 2 espacios" (Right again stays); Enter armed Projectile_MagicMissile at slot level 2 (UIData.ActiveTask.Upcast.SlotLevel 2) and opened targeting; Escape cancelled | casting it (the dart count of the level 2 variant in targeting), a level with no slots left, spells whose variant changes the area |
| Targeting (Target-type actions) | verified for melee, ranged spells, heals, Help, objects | preview (hit %, damage, walk, AoO) by hover; confirm by `TargetGameobjectCommand` (no mouse): Tav and Lae'zel killed imps by keyboard (Tav walked 8 m first, as previewed); the controlled character is in the list ("you"; attacking Tav as Lae'zel: "not possible"); downed party members stay in the list. (session 4) **off-screen targets**: the camera is centred on the target (SetCameraOnGameObject) before the hover (Taman 19 m away); the game's own reason is read ("not possible, ¡Un obstáculo bloquea el paso!", "No te queda suficiente movimiento.", "El objetivo no puede ser uno mismo."); Enter on a not-possible target says the preview instead of closing; a walk-first target is confirmed with a verified click (Fire Bolt on Quelenna 25 m away: Gale walked 8 m and cast; the portrait command had dropped the spell); Help on downed Shadowheart (walked 1 m); Healing Word on oneself by the command; a command that does nothing (Sacred Flame on Warryn on a ledge, "No hay ningún objetivo") is reported ("the game did not react") (session 4, Lae'zel's cage) **out of combat and objects**: the list also has the characters around and objects that can be attacked (destructibles with hit points: "Base debilitada, 5 of 5 hit points, 11 meters"); Gale's Fire Bolt on it (verified click; one click was lost, the retry dropped the cage and freed Lae'zel); a lost confirm click is now retried once; (gate fight) **several-target spells**: Magic Missile's darts one Enter each on a verified click ("Rastreador goblin: 1 of 3 targets chosen. Enter adds another..."), the third cast it; a "Cast now with n of 3 targets" item appears after the first (ForceCastCommand, untested) | the click on oneself is never used (it once walked Shadowheart into an attack of opportunity); long object lists (every breakable crate and pot within 25 m); attacking a neutral character out of combat (starts a fight: untested); stale damage in a preview for non-damage actions (Help on an enemy said "6 to 17 damage" from an earlier hover); targets the cursor cannot reach at all (Warryn on the ledge: "the cursor could not reach it"); invisible / hidden targets; advantage/disadvantage reasons (only counts) |
| Targeting list order | verified out of combat | (session 8, save 66, worg pens entrance, main-hand attack armed with nothing hostile yet) 104 targets: before, sorted by distance alone (Birka the brawler 13th behind barrels and candles); now the ten characters first (Tres, Birka, Uno, Vrak, the bear, Zurk, the worgs, nearest first), then Gale and Corazón Sombrío, then the 94 objects. Birka 9 m away could not be aimed at from there ("el cursor no ha podido llegar" after a camera turn): the known dark-pens aiming limit; the fight was not started. Escape then said "Cancelado" but the game menu opened too (the action had been dropped by the game already; a second run with the action still armed closed cleanly) | in combat (enemies first by relation); the start on the last confirmed target (built) |
| Shouts (Rage) | verified | Enter on Furia: confirmed on the character through `TargetGameobjectCommand`, bonus action and a Rage charge spent | Dash, Disengage, Hide, Help (untested) |
| Area estimate (Combat/Area) | partial | Cleave cone toward an imp 1.9 m away: "in the area: Diablillo", matching the game's red highlight; Enter killed it | spheres (Fireball, Grease: code from AreaRadius, not met), squares (Thunderwave), allies inside (said with "(party)"), the caster inside a sphere |
| Place cursor (Combat/Place) | verified for Jump, Fire Bolt at the ground, Cleave | Tav, round 1 of the imp fight: Jump 2 ahead 1 right ("uses 3 meters of movement", "Tav ha usado Saltar.", moved 2.3 m); Fire Bolt through "A place on the ground" ("Tav ha lanzado Descarga de fuego."); Cleave (Zone) cursor read "possible" (not fired); Escape cancels | area spells with a radius (who is inside is not read), Throw (needs picking the object first), cones/walls/lines, jumping onto heights (height words exist, not met), places behind walls ("the ground there is hidden"), long throws needing the camera to turn |
| Movement in combat | verified (Move command; "move toward" from Nearby/markers) | see 3.3 Move; helm fight: Enter on "Transpondedor" in the markers opened the Move cursor at the farthest reachable, on-screen, uncovered route point ("uses 17 meters of movement, 1 left" after Dash); a start point covered by a character or under the HUD is skipped; Enter refuses when a character/item is under the cursor ("Azotamentes is under the cursor") | attacks of opportunity on the way (the warning is now read for walks; a walk past an imp provoked one before that fix); routes with portals in combat |
| Using an object in combat | verified | the transponder, 2 m away, from Nearby: "Using Transpondedor" (click), the game ended the fight | objects 2-3 m away that need a walk first |
| Reactions / interrupts prompt | verified (one player, one reaction; Shield) | after setting the party's attack of opportunity to Ask (InterruptChangeAskCommand), the barbarian's Reckless Attack reroll was offered twice: "Reaction? Tav ha usado Ataque con la mano hábil con Quelenna. Tav necesita 13 para superar la tirada. Ha sacado 9." (read from the popup's runs), "Ataque temerario, Tav" with Ctrl+D description, "No reaccionar"; Enter used it by a verified click (the game resolved it at once: Quelenna killed), "No reaccionar" by the game's command; (gate fight) Gale's Shield when a goblin rolled exactly 11: "Escudo, Gale, Reacción, level 1 spell slot" (the slot cost's name is a template "Nivel [1] [2]": said from its Level), Ctrl+D description, used: "Gale: Escudo... Rastreadora goblin: Ataque a distancia. Gale: missed." | several reactions or characters at once (grid correction across panels), Accept when the popup stays open (multiplayer), Shield (Gale's is not prepared), attack of opportunity prompts, reaction costs spoken (Costs read, empty here), a settings list for Ask/Enabled per reaction (the commands work, no menu yet) |
| End turn | verified | Space (the game's own key) | confirmation when resources remain (template 17.1) not built |
| Downed, death saves, party wipe, game over | not seen | | |
| Switching character (F1-F4, [ ]) | verified | F2 to Lae'zel, F1 back; lists and "the controlled character" follow the UI's selected character (the ClientControl component stayed on Tav: fixed) | [ ] untested |

### 3.6 Inventory and progression

Not built: inventory, equipment, character sheet, spellbook, level up, trading, alchemy, camp
chest, rests. Loot "Take all" is the only item action (verified).

---

### 3.x Visual-only cues (2026-12-04, test save QuickSave_103: Tav, Gale, Shadowheart; Sunlit Wetlands -> Goblin Camp)

| Feature | Status | Verified | Not exercised / risks |
|---|---|---|---|
| Arrivals (Exploration/Arrivals) | verified | goblin checkpoint and camp: grouped names, distance, direction; no flood walking in | crowded places (the grove, cities); characters that only get a name later |
| New map place (PROC_CheckSetRegionMarker) | verified | "New place on the map: Goblin Camp" | other places; one per party member is deduplicated (by key) |
| Crime guard (Targeting) | verified | main-hand attack on a neutral goblin warned, Escape left nothing armed | spells, throws (picking a creature up), confirm after the warning, Nearby's click guard (reason_would_attack) |
| Aim-first preview (Targeting) | verified | 0.35 s previews on near targets; off-screen goblin 19 m | in combat; area spells; several-target spells; confirm with the override |
| Buried treasure (OffStage) | verified | chest hidden, mound says "buried treasure: dig it up with a shovel" | digging with a shovel; other buried items |
| Hidden finds / traps / StoryReveal / ambush / spotted | built, partly simulated | wording by simulated messages | no real event yet; listener arities taken from real log lines |
| Crime / confront (Exploration/Discoveries) | verified 2026-12-04 | hiding in view in the goblin camp: "Crime noticed: Tav was seen sneaking where it is not allowed", "Sharp-Eye Aggy is coming to confront you, 2 meters, ahead", Guard Gurgon the same; a failed pickpocket: "Crime noticed: Tav was seen stealing" | each witness registers its own crime (ids 54-57 for one Hide): said twice once, now gathered per kind and criminal for 10 s (offline only); confrontations that become dialogues or fights |
| Pickpocket screen (Screens/Pickpocket) | verified 2026-12-04 | Tav hidden behind the sleeping Sharp-Eye Raagg (save 107): "Pickpocket: Sharp-Eye Raagg", items, Enter: "70 percent chance, difficulty 7, Dexterity plus 1. Enter again...", Enter: "Rolled 12 against 7: success, Gold stolen"; a failed try (save 106) closed the window and the game's log said the rest; Close button | heavier/valuable items (higher DC, CanSteal false), a target awake, being noticed while the window is open, Ctrl+D on an item |
| World context menus: target check, crime and pickpocket words | verified 2026-12-04 | a right click that landed on Tav (walking in) gave his "Ungroup" menu for Sharp-Eye Aggy: now checked by UIData.WorldContextMenu.EntityHandle and retried (Aggy's own menu the next time); "Pickpocket, a crime, unavailable, only while hidden and right next to them" | the second wrong menu in a row (reason_menu_on_other); items' menus (only characters checked) |
| Ctrl+D details (Exploration/Details) | verified 2026-12-04 | HUD (Tav), Nearby: Raagg (asleep, neutral), Ithbank (a bottle), Goblin Tunnel group; markers: Halsin quest marker (quest once, surroundings), Grat 41 m (server read); places: Blighted Village (way 214 m, 1 ladder); party: Gale (approval); actions list (Jump, Hide...) | combat targets and turn order; resistances on a real NPC; dead characters; items with weapon stats in the world |
| Hiding unseen (Exploration/Stealth) | verified 2026-12-04 | "Hiding, nobody sees you" after C behind Raagg | starting to hide while someone sees (unchanged path) |
| Harm out of combat, downed and death saves, surprise | built, untested | offline tests | real damage, a downed member, a surprise round |
| Ambient subtitles (OverheadInfo) | built, untested | DC readable | a line not in the combat log |
| TutorialPopup handler | built, untested | | the popup itself |
| Sonar (sound map) | built | ran with 19 things, no errors | not heard by a player |
| Deferred router keys | verified | main menu, mod menu, character panel (I re-injected closes it) | text entry, dialogue numbers, held keys on game screens |

## 4. Assumptions that other characters, classes or paths could break

Check these first when something goes silent or wrong on a new path:

1. **Widget names** come from the XAML (x:Name or ContextName). Pages in the Gustav, GustavX and
   Patch8 paks were never extracted (`xaml_index.py` only indexed Game.pak): screens from those
   paks have no XAML index entry, so the generic fallback has no labels there.
2. **Router "front widget"** = last visible non-HUD, non-overlay child of ContentRoot. New overlays
   (e.g. "Overlay", "AlwaysOnTopOverlay" were added as met) can steal the front: add them to
   `Game/Ui.lua` OVERLAYS or HUD when found.
3. **HUD list** in `Game/Ui.lua` is from the nautiloid HUD; other HUD widgets (e.g. photo mode,
   splitscreen) are unknown.
4. **Character creation** reads Selectable*/Selected* generically, but spell/passive selectors
   and the appearance page are not handled at all (3.2).
5. **Hotbar**: only KeyboardHotBars of type Common/Class/Item/Custom are listed; spell hotbars of
   casters are probably the Class bar but spells with slots/upcast variants (SpellVariants,
   SpellUpcast) are not handled.
6. **Targeting** assumes the target is a combatant from the turn order bar; targeting items,
   corpses or a character outside combat is not supported. The ground is the place cursor's job
   (Projectile/Throw types get "A place on the ground"; other types go straight to the cursor;
   `Projectile_Jump` is special-cased in Combat/Actions PLACE_ONLY).
7. **Travel** clicks the ground: assumes the camera follows the controlled character and that the
   route's first 12 m are clickable; ladders are climbed by clicking the ladder entity (aimed 1-5 m
   above its foot) and waiting 2.5 s of stillness; other portals (jumps) still stop the trip.
   Path requests now allow ladders and portals (CanUseLadders/CanUsePortals): routes may include
   jumps the character cannot make as a click.
8. **Clicks after keyboard use**: the game swallows the first mouse button press after keyboard
   input (measured 2026-09-24: the second click always counted, motion alone did not help). The
   bridge sends an X1 side-button press (bound to nothing) before every click. If a new game
   version binds X1, clicks break again: check `tools/console/dump_bindings.lua` output. Game
   commands are still preferred over clicks.
9. **Door state** comes from server Osiris queries (`IsOpened`, `IsLocked`); in multiplayer the
   client may not be the host (out of scope: single player first).
10. **Strings**: game text is always in the game language; the mod's own words are English
    (localization is M8). The machinery is in place (Core/Strings header: whole phrases, lists,
    sentences, numbers and plural forms per language), but no second table exists and the game
    language is not detected yet (Strings uses "en" rules).
11. **Click hints** (fractions of the window) were measured at 2560x1600 (16:10); menus with
    CustomEvent buttons (EULA accept, options tabs) may miss on other aspect ratios (the hover
    check refuses wrong clicks, but then the button cannot be activated).
12. **The controlled character** is the UI's SelectedCharacter (Entities.Controlled). The
    ClientControl component is not it (stayed on Tav while Lae'zel was selected).
13. **Area estimates** use stats shapes (AreaRadius, Zone Cone/Square) and a 0.5 m body margin;
    the game's real area can differ (height, obstacles, spells that spare allies).
14. **Hover aim points**: entity origin raised by heights, then points across the visual's world
    box (Visual.Visual.WorldBound). Objects whose visible part is outside that box are still
    unreachable.
15. **Travel stops when combat starts** and re-centers the camera (Home) when the character is
    outside the middle half of the screen.

---

## 5. Suggested next test paths (to widen coverage)

In this order, each as a new save in `saves/`:

1. New game with a **Cleric** (deity + subclass + prepared spells) and a **Wizard** (cantrips +
   spells) to build the spell selectors; a **Half-elf** or **Human** for race skills; an
   **origin character** (e.g. Shadowheart) for locks; the **Dark Urge** once.
2. Nautiloid with a caster: cast a cantrip on an imp (Target spell with no slot), a levelled spell
   (slot, upcast), an area spell (needs the place cursor), Rage for the barbarian (Shout).
3. A dialogue with a **skill check** (dice roll screen): Shadowheart's pod on the nautiloid or the
   first ones on the beach.
4. The **first trader** and **camp** in act 1; the first **level up** (level 2).
5. A route with a **ladder or jump** (the nautiloid has jumps near the helm).

---

## 6. Session log

### Session 1 (2026-09-24)
Foundation: bridge, speech, first-run screens, main menu, difficulty, message boxes, options
(combo rows). See git history (commit "M0 foundation").

### Session 2 (2026-09-24)
- Profile had been reset: re-deployed. Game key bindings dumped; Ctrl+letter mod layer.
- Lua restructured (Core / Game / Screens; later Exploration, Combat, Net, Server).
- Options fully navigable; main menu availability; build gate; bridge watchdog (tested with
  ModCrashSanityCheck); speech recovery after NVDA quits (user hit it: SAPI had stuck).
- New game (Balanced) -> character creation gameplay part (section 1) -> cinematics skipped.
- Nautiloid: Nearby, Travel, doors, map markers, loot; objective walk triggered Lae'zel;
  dialogue reader verified on the whole conversation.
- First fight: turn tracking, turn order, status, actions list, targeting with preview, attack by
  keyboard through TargetGameobjectCommand (after many failed click variants, recorded in
  CLAUDE.md), combat log narration. The whole fight (3 imps, 2 rounds) was won by keyboard only;
  enemy turns narrated; "Combat over"; Lae'zel's lines after the fight read.
- User rules recorded: no magic movement (CLAUDE.md, memory); blind players cannot use a mouse:
  every action needs a keyboard path.
- Later the same day: clicks. The "ignored clicks" were the game swallowing the first button
  press after keyboard input (not the injecting process: an out-of-process helper exe was built,
  then removed). Fix: X1 press before each click, in the bridge. Place cursor built and verified
  (Jump, Fire Bolt at the ground, Cleave preview). Rage via the actions list.
- User rule: one mod menu instead of a key per feature (Ctrl+M; old Ctrl+letters migrated out of
  config.json v1 -> v2 unless the player changed them). User asked for clean, localizable code:
  every mod-built list, sentence, number and plural now goes through Core/Strings.

---

### Session 3 (2026-09-24)
Started in the first fight (game left running from session 2).
- Items in the actions list (potion drunk, scroll armed), statuses in status/turn order,
  end-turn confirmation, party member switch announced, the controlled character fixed to the
  UI's selection, the character itself as a target, area estimate (Cleave verified), Move command
  (combat movement verified), History (review buffers), duplicate log lines dropped. Won the fight
  by keyboard again (Cleave through the place cursor, Lae'zel and Tav main-hand attacks).
- Travel: ladders (path flags, click on the ladder), no more "opening" one's own character on the
  way, camera turn when no route point can be aimed at. Walked from the fight to the bridge area.
- Dialogue: answer tags read (they were spoken as raw handles), dice roll screen built and
  verified, dialogue lines no longer re-read after the roll screen; one-step tutorials.
- Shadowheart freed (Strength check) and joined.

- Helm fight (Commander Zhalk, 15-turn timer): spell slots, heal/save previews, story timer,
  move toward the objective in combat, object use in combat, AoO warning for walks. Transponder
  reached in round 6; crash; act 1 beach; Shadowheart rejoined. Notifications and area name.
- User rule: nothing a sighted player can click may be left out of the lists (Nearby widened);
  hidden-until-found objects are an open question.
- Beach: Nearby categories and "dead", looted a backpack, character panel (inventory, equipment,
  sheet), journal command, level-up announcement. Farther list; travel to Gale: a fight with
  3 intellect devourers started on the way (Travel now stops when combat starts), won by
  keyboard (Sacred Flame save preview, main-hand attacks); the camera had stayed behind (Travel
  now centers it with the game's Home key); Gale's rune reached by aiming over the object's world
  box (its origin was under Tav). Gale joined: level up for all three; Tav and Shadowheart
  levelled to 2 by keyboard; Gale needs spell choices (not built then; built and verified in session 4, see below).
- Packed build check: the game restarted with only BG3Access.pak (dev loose scripts moved away):
  splash, main menu, Continue, loading, the level-up command all spoke as in development.

### Session 4 (2026-09-24)
- Navigation retest by player means (in progress): 08_chapel_rested loaded through the mod's Load
  screen; Explore north-west twice reached Lae'zel's cage scene (the walk stopped for it, as for a
  sighted player); Damays says "Ve al noroeste y busca a Nettie" (the game gives compass
  directions: Explore follows the map's). Backup 11_laezel_left_caged (Lae'zel not freed branch).
  Then Explore north-west twice more: "Now in range: Cofre de madera, Antiguo círculo de sellos...",
  a bark about shouting ahead, and the grove gate scene started (Aradin, Zevlor): **the chapel ->
  grove gate trip works by player means** (3 Explore steps from the cage, about a minute each).
  Still owed: the world map screen itself (markers, areas) read by the mod.
- **Not a valid test path:** the walks from the chapel entrance to Lae'zel's cage and on to the
  grove gate were started with `Travel.GoTo(point)` from the dev console (no mod list offered
  those places). The fights and scenes there were tested; the way there was not. To redo through
  the map once it is accessible (user, 2026-09-24).
- Gale's level up by keyboard (subclass list, spell choices through the game's own spell panel,
  verified grid clicks, Accept). Tried and failed first: every way to call SelectSpell without a
  click (see CLAUDE.md Noesis facts).
- Travel from the beach to "Puerta" 77 m (Farther list) led to the chapel entrance: the grave
  robbers' conversation (answer 5, "Atacar") started a 4-enemy fight, played by keyboard to the end
  in 10 rounds: grouped combat log, off-screen targets, the game's refusal reasons, reactions
  (attack of opportunity set to Ask; Reckless Attack reroll offered twice: used once, refused
  once), Help on a downed Shadowheart twice. Mistake found and fixed: a verified click meant for
  Shadowheart herself walked her into an attack of opportunity (clicks are no longer used on
  oneself; the portrait command is used unless the game must walk first).
- Timers: SE's WaitForRealtime fires in ~233 ms steps; hover/click polling moved to Core/Timer
  (tick-driven): a target's preview came in 0.7 s instead of 5.6 s.
- Save 07_chapel_after_bandits. Rests (short, long with camp), Gale's camp conversation, waypoints
  (left camp), Warryn looted, save 08_chapel_rested. Lae'zel: the tieflings sent away by a
  Deception check (dice screen), the cage's weakened base shot with Fire Bolt through the new
  object targets, Lae'zel recruited and levelled to 2 (fighter: Action Surge).
- Mod keys used by the harness in this session: the menu commands were run through
  `lua "for _,c in ipairs(BG3Access.Commands.Available()) do if c.id=='actions' then BG3Access.Commands.Run(c) end end"`
  (config v2 has no direct keys for them).

### Session 7 (2026-09-25)
Started with the game left running in the worg pens fight (test branch from save 66).
- The "resources" cursor label (user report): reproduced on Tav with no action left, cursor on
  Sarnoso: `ActiveSlot` set, cursor text "No tienes suficientes recursos: Acción"; a real Escape
  opened the game menu; after the fix the HUD parked the cursor ("cursor parked at 0.8984 0.1440
  over Minimap") and nothing was armed; the preview then read "No tienes suficientes recursos:
  Acción" (was "[1]"). Next turn: actions list > main-hand attack > Sarnoso (65 %) > Enter: "Tav ha
  matado a Sarnoso". Game menu opened and closed in combat: no "Fin del combate" any more.
- Campaign from save 63 (Blighted Village path): markers list > "Campamento goblin" objective:
  walked 164 m into the camp (Volo singing; "Lo más cerca que llegan los caminos"). Inventory
  checks there (Tav, Shadowheart, Gale): weapon details (greataxe, handaxes, dagger, shortbow,
  quarterstaff with its versatile die), armour class of the leather armour and Gale's robe,
  proficiency, weapon actions; [ ] switched the panel to Shadowheart then Gale.
- Farther list > "Puertas pesadas de roble" (63 m): the walk ended at the doors, the use click did
  nothing (silence); Enter again from Nearby went in ("Zona: Santuario destrozado"). Markers >
  "Salva a Arabella" ended 40 m short up a ladder (not reachable from there; not pursued).
  Farther > "Entrada al cubil de huargos" (112 m): at the door the game said "No puedes llegar";
  Acciones > "Usar (Tav)" walked Tav 120 m round and into the worg pens. Picked up a healing
  potion and a scroll of Protection from Evil and Good (owned: "robar") from Nearby; the scroll
  sent to Gale, whose menu reads "Aprender conjuro (Necesitas 50 de oro para aprenderlo), no
  disponible" (party gold 4).
- **Worg pens fight won by keyboard** (main line, saves 72 -> 73; Tav barbarian 3, Shadowheart
  cleric 3, Gale wizard 3, Halsin as the cave bear allied): Zurk brushed us off ("Las manos
  quietas"); a Reckless Attack on him (84 %, advantage) started "Te están deteniendo por
  agresión" (4 answers read, 4 "Atacar"); 8 enemies. Round 1 Zurk disarmed Tav ("¡Desarmado!"):
  Nearby > Hacha a dos manos > Enter walked and drew Zurk's opportunity attack without any
  warning (fixed after: the hover preview's AoOWarning is asked first; not yet heard), a second
  Enter could not aim; Acciones > "Equipar (Tav)" from the floor worked (it costs the action).
  Rage in combat; Shadowheart's Guiding Bolt missed, Inflict Wounds killed Vrak, Shield of Faith
  on Tav, Healing Word on herself at 2 HP; Gale's Magic Missile at level 2 (4 darts, 2 each on
  the fleeing Tres and Uno) fired only 2 darts by the game's log (open question: blocked on the
  way?), level 1 on Zurk (3 darts, same target) killed him; Scorching Ray 3 rays on Pulgoso (24
  damage); Shield reaction offered and used ("necesita 11... Ha sacado 15"); Tav equipped his
  shortbow from the inventory (it took the action: now confirmed first in combat) and shot the
  archers; Halsin killed Plig, Eef, Neem and Nass; the last Magic Missile (1 dart Pulgoso, 2
  Sarnoso) ended it: "Gale ha matado a Pulgoso ... Gale ha matado a Sarnoso ... Fin del combate".
  6 rounds. Found and fixed during the fight: a damage line on a thing ("Rejilla de celda
  ruidosa") was said as the attacker's ("Pulgoso: Mordisco, 4 de daño"); a confirm the game
  refused said "the game did not react" while the preview said "¡Un obstáculo bloquea el paso!"
  (now the game's reason); aiming at archers on ledges took up to 16 s in silence (now "Girando
  la cámara para apuntar a ..."). The end-turn confirmation window is 8 s (the harness is slow:
  `press space space`).
- Halsin's conversation after the fight (7 answers with the class tag "Bárbaro:", the tadpole
  lore, Moonrise; asked to stay), long rest from the mod menu (message box, camp, Withers
  "Mustio quiere hablar" talked to, his tutorial read, supplies auto-selected, full rest), the
  Dream Visitor's night scene (5 answer sets). Area banners: "Campamento" was said three times
  (a late region banner and its Type None copy): fixed. Context menu actions now say what was
  done ("Hecho: Enviar a: Gale. Armadura de cuero, valor 40.", verified).
- Minthara (saves 76): the scene with Rozzak, narrator lines, the tadpole thoughts as answers
  (in «»), agreed to question the prisoner; the journal then marked all three leaders.
- Torture room (save 77): markers > the captive adventurer (Spike torturing Liam): "Dame tu
  garrote. Minthara me ha ordenado" then "Atacar a los goblins": 2 enemies grew to 4 (Tozad and
  Zurga "Temporalmente hostil"), won in 4 rounds: Scorching Ray (two identical hits were merged:
  fixed), Guiding Bolt kill, a thrown handaxe (Acciones > Lanzar arma: "Hacha de mano: 9 de daño"
  named the axe as the damaged: fixed), Magic Missile x3 on one target, Shield reaction, Healing
  Word. A throw armed while an earlier attack stayed armed was not followed (fixed: the HUD
  follows a different armed action; cancels are checked and repeated once).
- Priestess Gut (saves 78-84): the brand refused, tadpole connection cut, "Haz lo que puedas";
  she wanted no onlookers: Shadowheart and Gale walked 12 m (not enough), then 40 m; a door
  on the way was opened then clicked shut again (fixed). Ritual > Atacar: Tav alone killed her
  (40 HP, 4-5 reckless attacks) twice. First time: five goblins outside the locked door and the
  companions in a second fight of their own ("Varios encuentros de combate": Inflict Wounds for
  46, Sacred Flame, Magic Missile; the darts meant for Gurd hit Zami behind him: picking fixed);
  Tav left idle behind the door was killed by spells and arrows through it (dying, death saves,
  death all narrated). Reloaded (save 78), long rest, party unchained with G, the ritual again:
  Gut killed, looted in combat (Acciones > Saquear), her key opened "Entrada a los aposentos de la
  sacerdotisa" (Move toward, then use): "Fin del combate", Tav in the "Templo profanado" (save 84).
  Also: Rage's animation left the actions list's Reckless Attack "unavailable" (now read live);
  Gut 2 m ahead could not be clicked (side view now); "Llegada" said twice for markers (fixed);
  item details now include what amulets and shields grant (talisman: "Otorga: Talismán de la
  Absoluta: auxilio. Al equiparlo: Misericordia de la Absoluta: ..."); the stale note read as a book.
- The Defiled Temple (save 84): Polma's "zona restringida" dialogue, an Intimidation check at
  difficulty 22 ("Solo un 20 tiene éxito") failed 7 + 2 = 9, told to leave. Back up: a long rest
  (supplies now nearly out), then a trip to the worg pens met Gut's locked chapel door: trips now
  walk up to a shut door on the only way and click it ("Has usado: ." — the key's name is
  missing in that notification). Behind it: 8 enemies (Roah Brillaluna, Erna, Yerle "Temporalmente
  hostil", then "Testigo"; four goblins; Faerie Fire on the party). Found and fixed: a hover search
  kept running after the focus moved on and fought the next one for the cursor (a preview took a
  minute; Sacred Flame meant for Azak hit Roah): only the newest search runs, and a confirm aims
  at the chosen target first (the portrait command acted on whoever the cursor was over); Escape
  over the reaction popup opened the game menu (now "No reaccionar"); the hotbar's "No se puede
  controlar: derribado" was never said (now every such message is announced). The party lost the
  fight and retreated through Gut's passage one by one (Tav's Help raised Shadowheart from
  dying; she, then Gale, then Tav went through; "Fin del combate" for each) to the temple (save 87).
  Verified: the equip confirmation in combat ("Equipar en combate gasta tu acción. Intro otra vez
  equipa Maza tosca.", nothing equipped). Seen, not fixed: combat moves walk through electrified
  water and ice with no warning (trips check surfaces, the in-combat Move does not); a Move
  toward something can end farther than its preview said; things are used in combat only
  within 3 m (a 4 m passage needed a Move first); F2/F3 swap characters when one leaves the fight.
- Supplies (saves 87-89): the long rest asked "No tienes suficientes suministros"; a partial rest
  ("¿Acampar sin suministros?" Continuar); fast travel from camp to the Blighted Village left
  Shadowheart and Gale behind ("Lejos de ti: Gale a 841 metros"); markers > Grat: first "Ningún
  camino llega" (63 m short), then reached; trade with Grat: sold the mace, the shield, the
  leather armour, the dagger, the wyvern toxin and the sleep potion ("Vendido ... Tu oro: 102"),
  bought Sandía, Filete crudo, Pescado, Uvas moradas; item lines now say the camp supplies per
  unit ("Provisiones, 3, 40 de suministros, 300 de oro"). Gap: a stack (Provisiones x3, 300) can
  only be bought whole; the mod refused it as too expensive.
- Regroup and the road south (saves 90-91): the party regrouped (see CLAUDE.md "Party split");
  markers > Tita Ethel: "Ningún camino llega hasta allí" -> the nearest point; the walk down the
  "Raíces nudosas" (a ladder of roots down a cliff) failed four times from the top: the walker's
  own body covered every aim point, and my stricter picking check (GameObject) refused the rest.
  Fixed: picking refuses only another creature as GameObject; a failed climb down steps back and
  clicks the ladder at once, then tries the tactical camera; the roots were then climbed ("Zona:
  Bosque"). Ethel is still 119 m beyond the reachable ground (no route: likely a jump; M4 "Jumps
  on routes"). Scratch (Rasca): Animal Handling with Guidance added from the mod menu on the roll
  screen ("Añadido: Guía. ... El dado tiene que sacar de 6 a 9 o más"; "Sacas 10. Guía: 3.
  Bonificador más 3. Total 13. Éxito."), sent to camp.
- Built after save 91, not yet heard: message boxes without a title are titled "Mensaje" (was
  "Dialog_box"); a notification whose parameter has no text ("Has usado: .") takes the line as
  the banner shows it; in combat a thing farther than 3 m is walked to and used with one click
  when the game's hover preview says the walk fits this turn (else the Move cursor as before);
  the rest screen says each food's supplies. From the forest below the Blighted Village no route
  reaches the grove, Ethel or the village (deep water east; the roots only go down); reachable:
  the chapel ruins, the Roadside Cliffs waypoint.
- The grove again (saves 92-93): from the Roadside Cliffs waypoint, Explore north three times
  (the grove gate area: "Antiguo círculo de sellos"); routes to the grove existed only through
  the closed "Verja levadiza reparada" (ignoring doors); markers > Arron: the gate opened as the
  party came ("Zona: Arboleda Esmeralda ... Llegada: Arron"). Auntie Ethel (her marker had seemed
  unreachable: she was in the grove behind that gate): the first talk click after the walk was
  lost again (now retried after 4 s when no screen opens), her conversation about the tadpole
  (house marked on the map, a greater healing potion received), her trade (a tomato, 3 supplies).
  Arabella's parents: "Completadas, Salva a Arabella".
- The quest reward window (save 93, "Salva a Arabella") was not read at all ("RewardPanel, nada
  que leer") and waits until accepted: now a list ("Recompensa: Salva a Arabella. Arabella está a
  salvo... Lo recibe Tav: Colgante de Komira, Poco común, valor 65. Aceptar, botón."; Ctrl+D:
  "Otorga: Luces danzantes..."), Accept closed it (verified). Optional reward choices: built, not
  met yet. "Mensajes en pantalla" verified empty in the grove ("No hay ningún mensaje en
  pantalla"; a collapsed "Turno medioambiental" was read before the Visibility check).
- Food and rest (save 95): Arron's food listed with supplies ("Fuente de morcillas, 12 de
  suministros, 30 de oro"); the talisman sold, 41 supplies: a full long rest (the rest screen
  now lists each food's supplies, verified); Scratch in camp ("Rasca quiere hablar").
- The teahouse (Tetería, Auntie Ethel's house, marked by her; saves 95-96): from the grove the
  trip went to the nearest point inside (its gate shut behind us); out to the Roadside Cliffs
  (the gate opened), then toward the teahouse: to the Blighted Village, "no se ha encontrado
  camino" 96 m short; Explore south-west three times to 99 m, then "No hay por dónde caminar".
  No route from the village, the Roadside Cliffs or the forest pocket (probed with the path's
  SourceAdjusted). Open: how a player reaches it (a path the pathfinder does not have, a jump,
  or a region that only connects when loaded).
- Not yet heard in play: the passage fallback itself (built after the pens' entrance was used by
  hand), the opportunity-attack warning before a use in combat.
  Seen but not handled: the tadpole powers screen (TadpolePowersTree) opened by itself once during
  end-turn presses (generic list); Arcane Recovery unavailable after a short rest; Tav's ranged
  attack unavailable once with the bow equipped.

- Session 9 (2026-09-26, saves 97-103): markers trip village -> Sunlit Wetlands -> teahouse
  (wide SearchHorizon; the camera pressed 2.4 m against a boulder freed by Camera.Unblock: zoom
  keys verified, the unblock itself not yet re-heard at that spot); Ethel's scenes, an
  Investigation roll, spike-trap hag rot cured with Lesser Restoration cast on Gale and on the
  caster herself (new: self listed out of combat, portrait command); level-up feats on a
  throwaway branch (Atleta + Strength accepted to level 4; Skilled skills; Elemental Adept
  passive; Magic Initiate spells NOT working); actions list reasons ("solo en combate", "solo en
  furia", "sin Acción"); chapel ruins: bodies looted, two locks picked (DC 7 and 15), fights with
  Andorn (1) and five bandits (8 rounds; Magic Missile at levels 1 and 2 with repeated darts,
  Guiding Bolt, Sacred Flame, Healing Word on self, potion as bonus action, Help on downed allies
  in and out of combat, bow shots when melee could not reach). Not heard yet: the second-Enter
  confirm after a failed aim in combat.

## 7. Harness recipes (tools/game.py)

- Start: `python tools/game.py launch`; splash needs a key: `press space`; Continue:
  `press home down enter` on the main menu (Continue is the 2nd button once saves exist).
- Hot reload Lua: `python -c "import sys; sys.path.insert(0,'tools'); import deploy; deploy.sync_loose()"`
  then `python tools/game.py lua "Ext.Debug.Reset()"`. Native changes need `stop` + `deploy.py`.
- Reset the fight: `python tools/game.py lua "Ext.Input.InjectKeyPress('F8')"` (quick load).
- Speech heard: `python tools/game.py log 20`; bridge events (screens, travel clicks): `blog`.
- Mod keys (config v2): `ctrl+m` (menu), `ctrl+r` (read screen), `ctrl+d` (details); other
  commands through the menu or the dev channel (see session 4).
- Mouse moves are refused unless the game is in the foreground: `lua` does not focus it
  (`press` does). Click traces: `lua "BG3Access.Config.values.debug.traceClicks=true"`, then `blog`.
- Server probes: `lua-server "<code>"` / `lua-server-file <path>` (Osiris available there).
