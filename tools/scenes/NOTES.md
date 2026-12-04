# Scene facts: BG3 dialogs + timelines, offline (notes, 2026-11-30)

Tool: `tools/scenes/scene_facts.py` (standard library + LSLib Divine). Everything it extracts,
converts or caches lives under `extract/` (gitignored). Game build: Patch8 HotFix10 (data paks
unchanged by HotFix9/10 for dialogs and timelines: neither patch pak contains a timeline or dialog).

## Usage

```
python tools/scenes/scene_facts.py prepare                 # extract + convert + index (idempotent; --reindex)
python tools/scenes/scene_facts.py show CRA_Crash           # node by node, text
python tools/scenes/scene_facts.py show CRA_Crash --json    # the compact record of one dialog
python tools/scenes/scene_facts.py show X --raw-names --no-sfx   # + editor tags; without sounds
python tools/scenes/scene_facts.py all --json out.json      # every cinematic dialog (--include-automated, --workers N)
python tools/scenes/scene_facts.py stats                    # coverage counts + component census of the last `all`
```

`prepare` runs only the steps whose output folder is missing (see `STEPS` in the script):

| Output (extract/) | From | What |
|---|---|---|
| Gustav_dialogs | Gustav.pak `Mods/*/Story/Dialogs/**.lsj` | dialogs (already JSON in the pak) |
| Gustav_timelines, Shared_timelines | Gustav.pak / Shared.pak `Public/*/Timeline/Generated/*.lsf` (not `_Scene.lsf`/`_Prefetch.lsf`) + `*_Scene.lsx`; Shared also its dialogs | timelines (1.6 GB) |
| *_timelines_lsj | Divine `convert-resources -i lsf -o lsj` | 4.7 GB of JSON |
| scene_res(_lsj) | Shared, Gustav, GustavX, Engine, Game: `Public/*/Content/**/_merged.lsf` (not HLOD/Tilesets), `Mods/*/(Levels|Globals)/*/(Characters|Items)/_merged.lsf`, `Public/*/RootTemplates/_merged.lsf` | resource banks, placed characters, root templates |
| scene_tt(_lsj) | Gustav, Shared `Public/*/TimelineTemplates/<timelineId>/<actorId>.lsf` | per-timeline actor templates |
| scene_misc(_lsj) | `Public/*/Voice/SpeakerGroups.lsf`, `Public/Shared/Animation/*` (ShortNames.lsx), `Public/*/Timeline/Scenes/**.lsx` | speaker groups, animation short names, shared camera sets |
| loca/english.xml, spanish.xml | Localization/English.pak, Spanish/Spanish.pak (`convert-loca`) | strings |
| scenes_cache/ | index.pkl, loca_*.pkl, tl/*.json (raw facts per timeline, 135 MB) | caches |

Divine: paths must be absolute; forward slashes work and avoid Git-Bash backslash trouble.
Timing on this machine: bulk conversion a few minutes; `prepare` index 11 s; `all` 25 s warm.

## Data model

### Dialog (.lsj) -> timeline
- `save.regions.dialog`: `TimelineId` (= TimelineBank resource ID), `speakerlist[0].speaker[]`
  (`index`, `list` = one or more `;`-separated UUIDs: a global character, a root template, or a
  **speaker group** such as `GROUP_Players` e0d1ff71...; `SpeakerMappingId` = the timeline actor id
  of that speaker), `nodes[0].RootNodes`, `nodes[0].node[]`.
- Node: `constructor`, `speaker` (index; -666 = narrator), `TaggedTexts[].TaggedText[].TagTexts[].TagText[]`
  (TagText.handle; several = variants chosen by tag rules), `children`, `jumptarget`, `SourceNode`
  (Alias), `GroupID/GroupIndex`, `editorData.data[]` key/val (CinematicNodeContext, NodeContext,
  InternalNodeContext, Emotion, Attitude, AnimationTags, VFXTags, SFXTags, logicalname...).
- Resource banks (`Content/**/_merged`): **TimelineBank** (9494: ID, Name, SourceFile,
  `DialogResourceId`), **DialogBank** (9561: ID, Name, SourceFile, `automated`, `EnableTimeline`).
  The dialog file's own UUID is not the DialogBank ID; go dialog.TimelineId -> TimelineBank ->
  DialogResourceId -> DialogBank.

### Timeline (.lsf -> .lsj), `save.regions.TimelineContent`
- `Effect[0].Phases[0].Phase[]`: one phase per played node: `DialogNodeId`, `Duration`, `PlayCount`.
  Phases are concatenated: phase i starts at the sum of earlier durations, and **all component
  and key times are absolute on that concatenated clock** (verified: 374/375 emotion keys inside
  their component's span).
- `TimelinePhases`: map **every** dialog node id -> phase index. Grouped nodes (same GroupID,
  e.g. CRA_Crash N7/N3/N4..., or a narrator greeting + answer) share one phase; question nodes
  map to a phase too. `TLVoice.DialogNodeId` tells which node's line is spoken when inside it.
- `Effect[0].EffectComponents[0].EffectComponent[]`: flat list; each has `Type`, `PhaseIndex`
  (missing = 0), `StartTime` (missing = 0), `EndTime`, `Actor[0].UUID` (+ `PeanutOverride`),
  `IsMimicry`, and type-specific `Keys[0].Key[]` (`Time`, values) or `Channels`.
- **Defaults are omitted** in the files: a key without `Emotion` is Neutral (value 1 never occurs),
  booleans appear only as `false` (missing ShowVisual/ShowWeapon/PlayEffect = true), missing
  times/phase = 0. Components without keys carry no event (effects with no keys sit in
  thousands of phases where nothing plays, e.g. VFX_Cinematic_MindMeld_03 in 16k phases).
- `TimelineActorData`: actor id -> `ActorTypeId` (census over all timelines):
  scenelight 50307, scenecam 34722, character (bound, ActorType 0) 20670, peanut 13581, effect
  5120 (`ResourceId` -> EffectBank), narrator 1916, item(3) 1508, character(3) 1289, timeline 831,
  scenery(3) 814, item(0) 695, light(3) 463, scenery(0) 358, vcam 334, pointTrigger 305, trigger 9.
  - Speakers: actor id = the speaker's SpeakerMappingId, `Speaker` = index, `IsPlayer`.
  - `peanut` (AudienceSlot 8) = the other party members watching. Their `IsMimicry` tracks copy
    another actor's performance (in CRA_Crash they replay the player's faces 0.3 s later).
  - ActorType 3 (cinematic-only actors: Minthara, Dror Ragzlin, goblins, debris, props): the
    actor id is a file in `TimelineTemplates/<timelineId>/<actorId>.lsf` whose `ParentTemplateId`
    is a root template (`CINE_Elves_Female_Drow_Minthara`).
  - `scenecam`: `Camera` -> camera Identifier in the timeline's `_Scene.lsx` (`TLCameras`
    Identifier/Name, e.g. `cam_CU_drorRagzlin_troubled`) or in an inherited shared scene
    (`TLInheritedScenes` -> `Public/Shared/Timeline/Scenes/Default/bnz_standing_Px1_Shipping.lsx`:
    `cam_subject1_OTS_player`, `Q_cam_player_WIDEOTS_subject1`...); `AttachTo`/`LookAt` = actor ids
    (who the shot is from / on). CU close-up, MCU medium close-up, OTS over the shoulder, Q_ =
    question (answer-choice) shots, Estab establishing.
- `_Scene.lsx` also holds `TLStage` variations (`VariationConditionsId`, names "Small to Tall",
  "Male Player & Female Subject"): staging/camera variants by body size and gender.

### Component census (all 9455 converted timelines; count / timelines using it)

| Type | Count | TLs | Kept as |
|---|---:|---:|---|
| TLLookAtEvent | 678,804 | 9062 | `look` (Target actor; Bone; peanut tracks dropped) |
| TLAttitudeEvent | 576,921 | 4514 | `pose` (Pose/Transition = ShortNames UUIDs, e.g. DIAG_Pose_Stand_R_Forward_01; the default standing poses dropped) |
| TLShowVisual | 303,807 | 1245 | `vis` show/hide |
| TLEmotionEvent | 263,316 | 8983 | `emo` (Emotion bit value; Variation dropped) |
| TLSoundEvent | 217,697 | 1029 | `sfx` (SoundEventID -> SoundBank name; systemic foley dropped) |
| TLPlayEffectEvent | 208,898 | 845 | `fx` on/off (keyed only) |
| TLTransform | 192,183 | 1454 | `move` when X/Y/Z channels travel >= 1 m |
| TLShot | 140,423 | 3934 | `shot` (CameraContainer -> scenecam -> camera name, on/from) |
| TLVoice | 109,806 | 9059 | `say` (actor, node whose line) |
| TLPhysics | 92,759 | 3638 | dropped (IK toggle) |
| TLShowWeapon | 91,750 | 3577 | `weapon` show/hide |
| TLMaterial | 79,175 | 630 | `fade` (Opacity* params changing >= 0.5); other params (glow, masks) dropped |
| TLAnimation | 49,528 | 1617 | `anim` (AnimationSourceId -> AnimationBank Name or ShortNames) |
| TLSwitchStageEvent | 38,376 | 1039 | `stage` (only switches after the phase start) |
| TLCameraDoF / FoV / Exposure | 18,998 / 18,733 / 8,737 | 984 / 978 / 59 | dropped |
| TLShowArmor | 15,955 | 105 | `armor` hidden slots (channel index -> ItemSlot: hypothesis) |
| TimelineActorPropertiesReflection | 15,263 | 112 | dropped (light intensity) |
| TLSplatter | 12,467 | 88 | `splat` (SplatterType 0-3 = Blood, Bruises, Dirt, Sweat: hypothesis from esv::splatter::SplatterState order) |
| TLShapeShift | 11,098 | 148 | `shape` (TemplateId -> name) |
| TLSwitchLocationEvent | 9,279 | 242 | `location` n (numbered by first use in the dialog) |
| TLSprings, TLHandsIK | 8,955 / 8,638 | 82 / 90 | dropped |
| TLEffectPhaseEvent | 6,979 | 705 | dropped (effect sub-phase) |
| TLShowPeanuts | 5,803 | 133 | `party` show/hide |
| TLCameraLookAt | 3,744 | 514 | dropped (camera aim/framing) |
| TLAtmosphereAndLighting | 2,257 | 46 | dropped |
| TLShowHUD, TLGenomeTextEvent, TLAttachToEvent | 380 / 307 / 96 | 37 / 1 / 2 | dropped |
| TLPlayRate | 278 | 5 | `speed` (slow motion) |
| TLLayeredAnimation, TLAdditiveAnimation | 140 / 8 | 40 / 2 | `anim` |

### Names
- **Characters**: speaker UUID -> speaker group (`GROUP_Players` = "Player"; `OverwriteSpeakerUuid`
  followed), else placed character (Levels/Globals `Characters/_merged`: Name, DisplayName,
  TemplateName), else root template. DisplayName is walked up `TemplateName`/`ParentTemplateId`;
  a template without one takes the DisplayName of the **placed character built from it**
  (`CINE_..._Minthara` -> parent `Elves_Female_Drow_Minthara` <- S_GOB_DrowCommander = "Nightwarden
  Minthara"). Fallback: the internal name cleaned ("Hobgoblins Male Dror Ragzlin"). Spanish name
  from the same handle.
- **Animations**: AnimationBank (101k, Name like `HUM_F_Rig_DFLT_CINE_..._KarlachCry_IN`) or
  ShortNames.lsx (8.8k rig-independent names, e.g. `CINE_Sneak_01`; about half of TLAnimation ids
  are short names). The tool strips the rig prefix and the timeline's own name. Unresolved: 4 of
  47,591.
- **Emotions** (`Public/Shared/Animation/Emotions.lsf` EmotionToAnimSet): 1 Neutral, 2 Happy,
  4 Thinking, 8 Angry, 16 Fear, 32 Sad, 64 Surprise, 128 Disgust, 256 Sleeping, 512 Dead,
  1024 Confusion, 2048 Pain. `Attitudes.lsf` lists Pose/Fidget/AdditiveIdle sets by stance name.
- **Effects**: effect actor `ResourceId` -> EffectBank Name (`VFX_Cinematic_Blood_Splash_08`);
  **sounds**: SoundBank Name. Both resolve > 99.9 %.
- **Cameras**: 14,426 camera names indexed; 98.9 % of exported shots named.

## Coverage (dialog counts)

- Dialog files: 9,371 (Gustav/GustavDev 9,220 + Shared 151); 9,273 have a converted timeline
  (98 lack one; ~150 DialogBank entries have no file in these paks).
- DialogBank: automated 5,276 (5,059 with EnableTimeline), not automated 4,285.
  **AD/PAD/VB automated dialogs do have timelines** (AD 3,436 of 3,495; PAD 1,016/1,028; VB 120/120),
  but only voice + emotion + look-at (no camera): `all` skips them unless `--include-automated`
  (5,159 automated with a timeline).
- Exported cinematic dialogs: **4,114**, 168,782 nodes, 72,239 with facts (the rest share a
  phase - `same_as` - or are player choices / logic nodes without a phase). 3,819 of them have
  authored shots; the others play on automatic dialogue cameras.
- TagCinematic nodes: 2,958, **all without text** (2,945 in dialogs with a timeline). Dialogs made
  only of cinematic nodes (no line at all): 328 exported, 125 excluding `BHVR_*` world behaviours
  (CRA_Crash, CAMP_*SleepCutscene, TUT_Start_OriginIntroduction_*, SHA_Nightsong_CINE_*,
  END_HighHall_Arrival, Gale_Explosion, EPI_Epilogue_VlaakithAscension...).
- Output `all --json`: 70.9 MB for 4,114 dialogs (text en+es ~22 MB, node ids ~6 MB, shots ~7 MB,
  emotions ~9 MB). With `--include-automated`: 9,273 dialogs.

## Output format (compact JSON)

`{"meta": {stats, census, legend}, "dialogs": {name: {d, file, cat, auto, tl, dur, spk{idx: "En (Es)"},
actors{label: es}, nodes[...]}}}`. Node: `i` (play-order index), `id` (uuid), `c` (constructor),
`s` speaker, `en`, `es`, `note` (CinematicNodeContext, placeholders dropped), `vo` (NodeContext),
`roll`, `next` [i], `jump`, `alias`, `end`, `ph`, `dur`, `same_as` (shares the phase of node i),
`f` facts with times in seconds from the phase start: `say [t0,t1,actor,node]`, `shot [t0,t1,cam,on,from]`,
`anim [t0,t1,actor,name]`, `emo [t,actor,emotion]`, `pose`, `look [t,actor,target]`, `vis`/`weapon
[t,actor,show|hide]`, `armor`, `splat`, `shape`, `move [t0,t1,actor,m]`, `fade`, `fx [t,name,on|off,n]`,
`sfx [t,name,n]`, `stage [t]`, `location [t,n]`, `party`, `speed`. Repeated states are dropped
(same emotion again, default show at t=0, Neutral at t=0, standing poses).

Play order = depth first from the root nodes in child order (jumps followed), unreachable nodes
last; it is the editor's graph order, not one actual play-through.

## Limits on accuracy

- **Branching and conditions**: a phase is per node, but which nodes play depends on flags, rolls,
  origin, race. Several roots = alternative starts. TLShot `CompanionCameraA/B/C`, `IsLogicEnabled`
  and the scene's `TLStage` variations (body size, gender) pick cameras/staging at run time.
- **Variant actors**: one cinematic often animates every possible occupant of a slot (Jaheira
  and Isobel play the same Nightsong cinematic; Shadowheart's parents); only the present one is
  seen. Text variants (several TagTexts) are joined with " | ".
- **Player identity**: "Player" is whoever the avatar is (in solo dreams `_SD` it is the origin,
  e.g. Shadowheart wiping tears in CAMP_Shadowheart_DaughterTears_SD). Spanish texts have
  gendered alternatives (`spanish_to_F.loca` etc., not read: the default text is given).
- **Peanuts** are "Party member 1-3": which companion fills a slot is decided at run time.
- **Visibility** toggles are partly technical (actors hidden while the camera is elsewhere, e.g.
  Karlach hidden during the player's close-up); `vis` is not proof that something leaves the scene.
- **Names**: 441 of 17,532 exported actor labels are unnamed (`scenery 1a2b3c4d`, ActorType 0
  scenery/items bound to world objects at run time). Generic templates give generic names
  ("Goblin Brawler #2", "Generic Object"). Some cinematic doubles only have internal names.
- **Emotion keys** are dense performance curves (a face change every 1-2 s while speaking);
  they read as mood, not as single deliberate expressions.
- **Hypotheses** (not verified in game): splatter type order, armour channel -> ItemSlot, `move`
  distance (frame of reference ignored), keyless effects meaning "not playing", automatic
  cameras for timelines without TLShot.
- Combat cinematics, behaviours (`BHVR_*`) and main-menu timelines (`MM_*`) are included when not
  automated; filter by name if unwanted.
