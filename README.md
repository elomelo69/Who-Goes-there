# লোককথা · LOK KOTHA

A first-person Bengali folk-horror anthology for **Windows PC** and **Android**, built in **Godot 4.7.2** with GDScript, and the home of the archived **WHO GOES THERE?** story.

> The village is asleep. Someone outside is calling your name in a voice you know.

**Phase R3** establishes the official first collection: eight chapters adapted from public-domain Bengali literature and collected folklore, beginning with the fully playable **শাকচুন্নি / The Ghostly Wife** (Lal Behari Day). Seven further chapters are structured development drafts. The ten-chapter WHO GOES THERE? campaign remains playable from the collection screen and its data, art and tests are untouched.

- **Version:** 0.12.0
- **Engine:** Godot 4.7.2 (GL Compatibility renderer)
- **Studio:** Studio Mire
- **Branch:** `phase-reimagined/folk-horror`
- **QA:** 2,849 headless checks, 0 failures

---

## প্রথম গল্পসমগ্র · first collection (Phase R3)

| Area | State |
| --- | --- |
| Chapters | 8 catalogued (`data/episodes/catalog.json`), each with author, source, year, rights and adaptation label |
| Playable | Chapter 1 **শাকচুন্নি** — 4 rooms, 34 narrative nodes, 3 endings, 3 clues, 1 evidence puzzle |
| Drafts | Chapters 2–8 in `data/episodes/drafts.json`: acts, scenes, locations, mechanics, planned endings |
| Sources | Lal Behari Day, *Folk-Tales of Bengal* (1883); Rabindranath Tagore, *Galpaguchchha* — all public domain in Bangladesh and the USA |
| Rights | `docs/research/RIGHTS_REGISTER.md`; no published translation, audiobook or film material is used |
| Covers | 8 original procedural cover plates, `assets/textures/covers/folk_01..08.png` |
| Art | 51 procedural painted plates, including 4 village/marsh rooms and Bengali village props |
| Narration | 29 bilingual lines for Chapter 1, driven by 11 conditional rules; **text-only** — no voice recordings ship yet |

The collection screen lists the eight adaptations first with cover, author, source, year and either **TRADITIONAL FOLKLORE** or **LITERARY ADAPTATION**, marks drafts **IN DEVELOPMENT**, and keeps the archived campaign in a separate section below. Phase R3 adds a page-turn entrance, per-tale read progress, bookmarks that persist in the profile, and a hidden commentary page that appears when every playable ending has been found.

### Signature systems (Phase R3)

| System | What is in the game now |
| --- | --- |
| Living narrator | `FolkDirector` evaluates 11 authored rules on flags, discoveries, repeated inspections, room entries and puzzles. Priorities, per-line cooldowns, once-only lines, deliberate silence, replay (`V`) and skip (`X`). Narration state is saved with the run. |
| Unseen presence | Six stereo cues (left/right/centre knock, step, whisper, bamboo, door) use attenuated `AudioStreamPlayer2D` placement plus a vision-edge pulse. Every cue also prints a localized caption when `presence_captions` is on, so mandatory listening is never the only clue. |
| Changing world | Four courtyard/kitchen/threshold variants chosen deterministically from visit count: figure anchor, remembered prop, tint, fog, light and one extra clickable object each. Authored interactions are never removed. |
| Echoes of the past | The courtyard photograph opens a sepia historical plate, narrates three lines, gives a clickable clue and grants `shk_memory_photo`. A listening trial challenges the player to identify which side a knock came from. |
| Tension director | Seven authored states (calm → unease → suspicion → escalation → dread → revelation → recovery) driven by flags, with light, tint and flicker applied to the room. `reduce_startle` and `reduce_flashing` are honoured. |

---

## Archived campaign

**Phases 1–7** deliver eight complete, playable chapters — **Someone at the Door**, **The Stairwell**, **Night Shift**, **The Resident Who Never Left** and **Behind the Sealed Door** — on top of a data-driven narrative engine, layered fixed-camera rooms, a behaviour-driven entity, a hidden psychological layer, an interactive eight-camera CCTV console, an audio system, save/load with integrity checks, English/Bengali localization, and — in Phase 6 — a data-driven environmental puzzle engine, a live building electrical system, a resident-mimicry investigation, connective evidence conclusions, an attention-driven entity director and five interactive horror sequences. The headless suite now runs 1,832 checks.

- **Engine:** Godot 4.7.2 (GL Compatibility renderer)
- **Studio:** Studio Mire

---

## Contents

1. [What is playable](#what-is-playable)
2. [Requirements](#requirements)
3. [Run it](#run-it)
4. [Run the automated tests](#run-the-automated-tests)
5. [Controls](#controls)
6. [Project structure](#project-structure)
7. [Systems overview](#systems-overview)
8. [Content and asset pipeline](#content-and-asset-pipeline)
9. [Exporting](#exporting)
10. [Documentation](#documentation)
11. [Known limitations](#known-limitations)

---

## What is playable

Five complete chapters are playable, not a tech demo:

- **Twenty-one rooms** — the prologue's six, Chapter 2's five, Chapter 3's five, and the archive, laundry, flat 4B, fifth-floor stair and pre-seal 4A. Ten caretaker rooms use back/mid/fore layers with parallax, environment tint, light flicker, room anomalies, flashlight falloff and an entity presence.
- **310 narrative nodes** (74 prologue, 86 Chapter 2, 68 Chapter 3, 49 Chapter 4, 33 Chapter 5) across exploration, dialogue, internal monologue, puzzles and choices.
- **Twenty-one endings** — six prologue, three Chapter 2, five Chapter 3, three Chapter 4 (`exposed`, `erased`, `taken`) and four Chapter 5 (`seal`, `name`, `four_a`, `morning`).
- **Chapter entry routing** — every prologue outcome opens Chapter 2 differently; every Chapter 2 outcome opens Night Shift; every Chapter 3 outcome opens The Resident Who Never Left; every Chapter 4 outcome opens Behind the Sealed Door, carrying its consequences.
- **A story clock** that runs from 03:13 through 04:10, displayed in the HUD and serialized in saves.
- **Night duties** — sign the log, cycle the CCTV, check the fuse board, patrol the fourth floor and log the anomaly. The shift report stays locked until all five required duties are complete; the full report also needs four pieces of evidence.
- **Seventy-five horror encounters** selected by a seeded director with intensity bands, per-event cooldowns, a history window, anti-repetition and a sanity floor. Most have physical consequences: lights, doors, curtains, displaced objects, room numbers, entity behaviour and CCTV interference.
- **Eight entity behaviours** — dormant, observing, stalking, mimicking, manipulating, manifesting, hunting and retreating — each with its own posture, audio cue and fairness timer.
- **Hidden psychological pressure** that distorts ambient descriptions, clocks, sounds and observations. Hallucinations are explicitly marked and can never write evidence, set a progression flag, remove an item or corrupt a save.
- **CCTV console** presented as real equipment: a shader-driven feed whose grain and tearing rise as the signal falls, per-camera tube tint, a blinking REC lamp, a rolling sync bar, a motion box, a dropped-signal card, eight selectable feeds, timestamps, delayed recordings, contradictions and evidence capture; **evidence board** with nineteen documents and related links; **duty sheet** with required and optional tasks.
- **Entity mimicry** across four guises and eight behaviours, with room-bound sighting nodes and a silhouette that can be clicked, approached or withdrawn before the story advances.
- **Environmental interactions** for lights, curtains, doors, peepholes, mirrors, electrical panels, telephones, records, photographs, clocks and a flashlight with shader falloff and battery-free signal noise.
- **Interactive phone**, inspectable objects and nine inventory items across all chapters.
- **Hidden sanity** that shifts text, colour, grain, whisper frequency and the caretaker's environmental flicker.
- **Persistent flags, choices, clock, duties, evidence and CCTV logs** written into the checksummed save.
- **English and Bengali UI/story text**, switchable at runtime, with 330 keys in each table and full key parity.

The main menu exposes Chapter Selection and Continue with honest disabled states rather than broken buttons. All five chapters are playable; each ending offers Continue into the next chapter when one exists.

---

## Requirements

- **Godot 4.7.x** (standard build, not .NET). Phase 5 was built, rendered and exported with 4.7.2 stable on Windows 11 / Radeon RX 5500 XT (GL Compatibility).
- No external plugins, no addons, no runtime downloads.
- Python 3 with `pillow` and `numpy` **only** if you want to regenerate the procedural art/audio (see `tools/`).

---

## Run it

### From the editor

1. Open Godot 4.4.
2. **Import** → select this folder's `project.godot`.
3. Press **F5** (Run Project).

The boot card plays first, then the main menu, then the prologue.

### From the command line

```bash
godot --path . --editor --quit     # first import (generates .godot/ cache)
godot --path .                     # run
```

If the project has never been imported, run the import command once so Godot generates its `.import` metadata and shader cache. All asset `.import` files are committed; only the `.godot/` cache is ignored.

---

## Run the automated tests

The QA suite runs the real game code headlessly, including scripted playthroughs of every ending:

```bash
godot --headless --path . tests/qa.tscn
echo $?          # 0 = all checks passed, 1 = failures
```

The runner prints a PASS/FAIL line per check and a summary, and writes a JSON report to `user://qa_output/report.json` (on Linux: `~/.local/share/godot/app_userdata/WHO GOES THERE/qa_output/report.json`).

It temporarily manipulates saves, settings and audio buses, then restores the player's own settings and save files at the end.

See [TEST_REPORT.md](TEST_REPORT.md) for the latest executed results and [LOCAL_TESTING_GUIDE.md](LOCAL_TESTING_GUIDE.md) for manual playtesting.

---

## Controls

| Action | Desktop | Touch |
| --- | --- | --- |
| Inspect / interact | Left click an object | Tap an object |
| Advance dialogue | Left click the panel or background, or `Enter` / `Space` | Tap the panel or background |
| Choose a reply | Left click the choice | Tap the choice |
| Skip typewriter | Click once while text types | Tap once while text types |
| Journal | `J` | Journal button (top right) |
| Pause menu | `Esc` | Menu button (top right) |
| Fullscreen | Settings → Display | Settings → Display |
| Replay narration | `V` | Replay button in the subtitle bar |
| Skip narration | `X` | Skip button in the subtitle bar |

Custom cursor, fullscreen/windowed, V-Sync, reduced motion, hotspot highlighting and interface scaling are all handled from **Settings**. Touch input is enabled through Godot's `emulate_mouse_from_touch`, and layouts reflow below 1000 px width.

---

## Project structure

```
project.godot              Project config: autoloads, 1600×900 canvas, GL Compatibility
export_presets.cfg         Windows and Android presets (no signing material)
icon.svg

scenes/
  boot/boot.tscn           Boot card and service initialisation
  ui/                      main_menu, settings, credits, chapter_select, ending
  game/                    game, phone_overlay, journal_overlay, item_inspector, pause_menu

scripts/
  boot.gd
  autoload/                Loc, Settings, Audio, GameState, Narrative, HorrorDirector,
                           EntityController, EnvironmentController, ShiftTasks,
                           EvidenceManager, CCTVSystem, SaveManager, Router
  ui/                      UITheme, UIKit, TypewriterLabel and the menu/settings screens
  game/                    GameController, RoomView, EntityPresence, Hotspot,
                           DialoguePanel, HUD, phone/journal/inspector,
                           tasks/cctv/evidence overlays, pause menu

data/
  narrative/chapters.json  Chapter registry (all five chapters playable)
  narrative/prologue.json  74-node prologue graph and its six endings
  narrative/chapter_2.json 86-node Chapter 2 graph, entry routes and three endings
  narrative/chapter_3.json 68-node Night Shift graph, five endings and duty gates
  narrative/phone.json     Three phone conversation stages
  horror/                  Encounters, entity stages and environment defaults
  tasks/shift_tasks.json   Seven night duties, five required
  evidence/evidence.json   Eight documents with related-item links
  cctv/cameras.json        Four feeds, anomaly text and compromised camera
  rooms/rooms.json         Twenty-one rooms: plates, ambience, hotspots, exits, entry events
  items/items.json         Nine items: names, descriptions, icons, use effects
  localization/en.json     330 keys
  localization/bn.json     330 keys (complete parity)

assets/
  textures/rooms/          Seventeen original room plates plus caretaker layers (incl. title)
  textures/items/          Ten item/polaroid icons
  textures/ui/             Cursors and grain tile
  audio/ambience|music|sfx|ui   44 original WAV assets (incl. caretaker room beds)
  audio/default_bus_layout.tres Master / Music / Ambience / SFX / UI buses
  shaders/                 room_fx, crt_overlay, fog, rain_overlay
  fonts/                   Four OFL families + licenses

tests/qa.tscn, qa_runner.gd   Headless automated QA
tools/generate_art.py          Reproducible procedural art generator (prologue/Chapter 2)
tools/generate_caretaker_art.py Reprocessable Chapter 3 room plates, layers and CCTV stills
tools/generate_audio.py        Reproducible procedural audio generator
```

---

## Systems overview

### Cinematic presentation (`tools/generate_cinematic_art.py`, `scripts/game/room_view.gd`)

Phase 5 replaced the flat vector room plates with layered, textured, lit renders:

- **Environment plates** — perspective architecture, aged plaster, wood grain, tile grout, concrete form-work, contact shadows and edge light. Objects are drawn from the hotspot rectangles in `data/rooms/rooms.json`, so every clickable hotspot sits on a visible object at any resolution.
- **Room lighting** (`assets/shaders/room_light.gdshader`) — a multiplicative pass with a practical key pool placed on a real fixture, cold window spill, emergency red spill, edge falloff and a hard ambient floor. Flicker is driven from GDScript and is frozen by the reduced-flashing setting.
- **Darkness adaptation** — exposure eases towards a slightly higher value in dark rooms over a couple of seconds instead of jumping.
- **CCTV feed** (`assets/shaders/cctv_feed.gdshader`) — signal-driven grain, tearing, scanlines, sync bar, per-camera tint and a hard cut to black on signal loss.

Regenerate the art with `python tools/generate_cinematic_art.py` (about 90 seconds).

### Narrative engine (`scripts/autoload/narrative_engine.gd`)

Chapters are JSON. Every node has a type and may carry text, a speaker, a room, `next`, `choices`, `effects`, `set`, `auto`, `sfx`, and condition gates.

```json
"corridor_shift": {
  "type": "narration",
  "room": "corridor",
  "text": {"en": "The corridor is longer than it was.", "bn": "করিডোরটা আগের চেয়ে লম্বা।"},
  "sfx": ["whisper_1"],
  "next": "corridor_entry"
}
```

Choices may be locked behind conditions, which stay visible but disabled with a reason:

```json
{"text": "Take the crowbar and open it.", "next": "door_open_armed",
 "requires": {"item": "crowbar"}}
```

Supported conditions: `flag`, `not_flag`, `item`, `not_item`, `sanity_below`, `sanity_above`, `chapter_unlocked`, `all`, `any`, `not`.

Supported effects: `flag`, `flag_inc`, `item`, `sanity`, `clock`, `room`, `unlock_chapter`, `ending`, `audio`, `journal`, `checkpoint`, `task`, `evidence`, `cctv_log`, `environment`, `entity_stage`, `entity_withdraw`, `intensity`.

Chapters may declare `entry_routes` in the registry: ordered `requires`/`node` pairs evaluated when a chapter starts, so the previous chapter's outcome selects the opening scene without engine changes. A chapter-level `clock` sets the story time; nodes may advance it with a `clock` field.

Caretaker effects extend the same contract: `task`, `evidence`, `cctv_log`, `environment`, `entity_stage`, `entity_withdraw` and `intensity`. Conditions add `task_done`, `evidence`, `evidence_count`, `entity_stage`, `intensity_above` and `cctv_logged`. Locked report and investigation choices stay visible with a localized reason instead of disappearing.

Node views are presentation-ready: text is resolved for the active locale, choices are filtered and annotated with `enabled`, and locked reasons are localized.

### Room navigation (`scripts/game/room_view.gd`, `hotspot.gd`)

Rooms declare normalized hotspot rectangles (`[x, y, w, h]` in 0–1 space), so layouts work at every resolution and aspect ratio. Each hotspot has a label and one action: `inspect` (enter a node), `go` (navigate to a room), or `phone` (open the phone overlay). Exits are also exposed as HUD buttons.

### Game state (`scripts/autoload/game_state.gd`)

Holds flags (bool or integer counters), inventory, hidden sanity (0–100), the story clock, journal, recorded choices, seen endings and unlocked chapters. Sanity has three presentation tiers (`steady`, `uneasy`, `fractured`) and a hard floor at zero, which triggers the dissolution ending.

### Saves (`scripts/autoload/save_manager.gd`)

- `user://saves/slot_1.json` — manual/continue slot.
- `user://saves/autosave.json` — checkpoint slot.
- `user://saves/profile.json` — endings seen, chapters unlocked.

Each save is a JSON envelope containing the serialized state and a SHA-256 checksum. Writes go to a temporary file and are atomically renamed. Loading verifies the checksum and refuses corrupted or edited files instead of crashing.

### Audio (`scripts/autoload/audio_manager.gd`)

Five buses: Master, Music, Ambience, SFX, UI. A hard limiter sits on Master to prevent clipping. Ambience and music crossfade through dedicated players; sound effects use a pooled set of players with per-path de-duplication so repeated clicks cannot stack into distortion. All volumes are user-controlled and persisted. The complete asset list and provenance are in [ASSET_LICENSES.md](ASSET_LICENSES.md).

### Presentation

- `crt_overlay.gdshader`: grain, scanlines, vignette, chromatic offset and flicker; intensity follows sanity.
- `room_fx.gdshader`: slow breathing, fog drift, desaturation and red-shift at low sanity.
- `fog.gdshader` and `rain_overlay.gdshader`: depth fog and rain for the apartment windows.
- `TypewriterLabel`: BBCode-safe typewriter reveal with a quiet tick and instant skip.
- `UITheme` / `UIKit`: runtime-built theme, typography, buttons, margins, CRT and fog helpers. No generic template widgets.

### Localization

`Loc` reads `data/localization/*.json`, supports `{en, bn}` inline narrative text and `{placeholder}` interpolation, and emits `language_changed` so every live screen refreshes. Both tables currently hold the same 330 keys.

### Caretaker layer (`scripts/autoload/`, `scripts/game/`)

Night Shift is data-driven, not a separate engine:

- `HorrorDirector` owns the run seed, intensity (0–100), safety floor (15 sanity), context gates, weighted selection, per-event cooldowns, a recent-history window and 43 encounters. It only fires during `exploration`, so dialogue, the duty sheet, CCTV and evidence overlays suppress it. Consequence blocks mutate environment, entity behaviour, props, room numbers and CCTV instead of only printing a caption.
- `EntityController` runs eight behaviours (dormant, observing, stalking, mimicking, manipulating, manifesting, hunting, retreating), four guises, room-bound sightings and a withdraw timer. State persists in `GameState.entity_state`.
- `PsychologicalSystem` maintains a separate hidden pressure value, marks every hallucination, and can distort ambient text and clocks but never writes flags, evidence or inventory.
- `EnvironmentController` applies per-room light, damp, screen and flicker values over shared defaults.
- `ShiftTasks` tracks seven duties; five are required before the report unlocks. Completing a duty appends to the journal and triggers its data-defined effects.
- `EvidenceManager` stores nineteen documents, their sources and related-item links.
- `CCTVSystem` selects and cycles eight feeds with live timestamps, delayed footage, signal loss and static, motion and entity-only detection, contradictions and one anomaly entry per camera.
- `RoomView` composes `_back`, plate, `_mid` and `_fore` layers with mouse parallax, environment tint/flicker, drifting dust motes and a drawn entity silhouette whose breath is positional. Legacy single-plate rooms still render.
- `GameHUD` exposes Duties, CCTV and Evidence only in the caretaker chapter; the journal is available in the earlier chapters.

The randomized layer is constrained by construction: encounters cannot move the player, consume items, alter duties, or fire while a gate is open. The report and full-report choices re-check duties and evidence, so a bad roll cannot strand a run.

---

## Content and asset pipeline

Every image and sound in the repository is original and generated by scripts in `tools/`:

```bash
python3 -m venv /tmp/wgt_tools/venv
/tmp/wgt_tools/venv/bin/pip install pillow numpy
/tmp/wgt_tools/venv/bin/python tools/generate_art.py
/tmp/wgt_tools/venv/bin/python tools/generate_caretaker_art.py
/tmp/wgt_tools/venv/bin/python tools/generate_chapter45_art.py
/tmp/wgt_tools/venv/bin/python tools/generate_audio.py
/tmp/wgt_tools/venv/bin/python tools/generate_chapters_45.py
```

The generators are deterministic enough to reproduce the shipped assets and are safe to re-run. They are development tools; the game itself never calls Python.

Fonts are bundled under the SIL Open Font License; their license texts live in `assets/fonts/licenses/`.

---

## Exporting

`export_presets.cfg` contains Windows Desktop and Android presets.

1. Install the matching **export templates** (Editor → Manage Export Templates).
2. **Windows:** Project → Export → Windows Desktop → Export Project.
3. **Android:** configure a debug keystore or your release keystore in the editor (never commit it — `*.keystore`, `*.jks`, `*.p12` and `*.key` are git-ignored), then export an APK/AAB.

No signing material, credentials or local paths are stored in the repository. Output folders under `builds/` are git-ignored.

---

## Documentation

- [DEVELOPMENT_LOG.md](DEVELOPMENT_LOG.md) — what was built, in what order, and why.
- [TEST_REPORT.md](TEST_REPORT.md) — executed automated checks, fixes and untested areas.
- [GAME_DESIGN_DOCUMENT.md](GAME_DESIGN_DOCUMENT.md) — story, structure, systems and direction.
- [ROADMAP.md](ROADMAP.md) — Phase 3 and beyond.
- [ASSET_LICENSES.md](ASSET_LICENSES.md) — every external asset and its license.
- [LOCAL_TESTING_GUIDE.md](LOCAL_TESTING_GUIDE.md) — clone, import, playtest and export.

---

## Known limitations

- All five chapters are implemented. Night Shift rewards exploration with the full-report ending; Chapters 4–5 add roughly 25–40 minutes of investigation and four to seven new endings depending on route.
- Chapters 4–5 were authored through `tools/generate_chapters_45.py`, which validates reachability, rooms, bilingual text and effect types before writing JSON. Re-run it after content edits.
- Bengali coverage is complete for UI and narrative strings, but the Bengali text has not been reviewed by a native speaker.
- Automated QA runs headless; it can boot the caretaker scene, validate chapter graphs and exercise systems, but it cannot judge framing, lighting, timing, mix balance or how the horror actually feels.
- Graphical capture runs on the owner's Windows host with a Radeon RX 5500 XT (GL Compatibility). The screenshots in `artifacts/screenshots/` are real framebuffer captures, not source-art mockups.
- **All art remains stylized and procedural**, not Blender-rendered photorealism: there are no realistic photographic plates or 3D assets in the repository, and that quality gate is still open.
- **No voice acting ships.** Narration is text and subtitles only; the `audio` maps in `data/narration/folk_01.json` are intentionally empty. Bengali and English narration languages are separate settings, but both are silent. Do not describe the narrator as voiced.
- The Bengali narrator persona and all new lines still need native-speaker review.
- No Windows/Android binaries are committed, and no device export was produced in the build environment.
- Bengali text is complete but has not been reviewed by a native speaker; the new chapters need the same review as earlier content.
- The exit-time ObjectDB warning in headless runs comes from cached theme resources being released at shutdown; it does not affect gameplay.


---

## Phase 6 — Advanced interactive horror

**Version 0.6.0** turns the five chapters from prose-with-hotspots into an investigation you can hold in your hands. Every mandatory lock is a physical mechanism, every supernatural encounter is something you observe and decide inside, and the entity now learns from how you play.

### Puzzle engine

`scripts/autoload/puzzle_engine.gd` + `data/puzzles/puzzles.json` — 14 authored puzzles across 8 widget families:

| Kind | Where | What the player does |
| --- | --- | --- |
| `sequence` | kitchen drawer, security terminal, neighbour's phone | type a combination found in the world (keypad with per-keypress feedback) |
| `dial` | lobby entrance | rotate three symbol rings to the seal letters |
| `toggles` | corridor clock | set the impossible clock to the time the building keeps |
| `order` | archive photographs, archive drawer | rebuild a physical order (drag or arrow keys) |
| `pairs` | archive ledger | match nine document pairs |
| `slots` | plant room fuse, sealed 4A table, lift service panel | fit physical objects into the right sockets |
| `observe` | corridor service door, bathroom mirror | click the details inside a rendered plate |
| `breaker` | plant room distribution board | run the sealed ring under a 32A limit |

Solutions are generated from `GameState.run_seed` and stored in `GameState.puzzle_state`, so a seed reproduces a run exactly and a save preserves the lock you already opened. Every puzzle has an authored clue, hint, failure line and reward; nothing is revealed automatically. Puzzles gate **rewards**, never story movement: closing a mechanism unsolved still lets the narrative continue.

### Electrical system

`scripts/autoload/electrical_system.gd` + `data/electrical/circuits.json` — eight real circuits, a 32A board, two spare fuses, room-level power, emergency lighting and a parasitic 4A ring that draws current although the flat has been sealed for eleven years. The building starts at 30A; powering the sealed ring needs load shed first, and an overload trips the whole board (recoverable with `reset_board`). The entity can pull a circuit during high-pressure moments.

### Resident mimicry

`data/residents/residents.json` + `scripts/autoload/mimic_system.gd` — one of four residents is not who the records say. Only the impostor accumulates contradictions, but any resident with two collected records can be named, so a bad call is possible; a wrong verdict costs composure and can be revised. Names, flat numbers, photographs, phone bills, testimony and the tenant register all feed the decision.

### Evidence journal

44 records, 6 categories and 6 conclusions. Records can be compared pairwise and linked; a correct link writes a conclusion, sets a flag, and unlocks later interactions. The journal never hands over a puzzle answer.

### Entity director

Telemetry — revisits, time in darkness, evidence found, ignored disturbances, CCTV use, duties completed, observations — feeds a weighted, seeded behaviour choice (observing → stalking → mimicking → manipulating → manifesting). It stalks where you linger, manipulates what you just touched, and withdraws after intense contact. There are no unavoidable deaths.

### Interactive sequences

Five self-contained sequences (`data/horror/sequences.json`), each narration → observation → decision with three or fewer authored outcomes: something standing behind you in a CCTV recording, a call from a flat that does not exist, the room on the other side of the mirror, an impossible circuit in the plant room, and the building's records carrying your own name from decades earlier. No outcome can end a run.

### Duties

Three new duties join the shift sheet (balance the board, identify the resident, inspect the sealed flat), and puzzle rewards complete real duties rather than awarding abstract points.

### Accessibility

Puzzle overlays are keyboard- and mouse-driven, every interactive control is at least 44 px, hints are opt-in (`settings.hints`), and reduced-flashing and horror-intensity settings apply to the new sequences as well. Puzzle state, electrical state, mimic verdicts, sequence outcomes and conclusions all serialize with the save.

---

## Phase 7 — The Descent into Madness

Three new chapters continue the caretaker's shift below and then above the building she knows:

| Chapter | Title | What it adds |
| --- | --- | --- |
| 6 | **Beneath the Building** | Level B: a maintenance complex built a year before the building opened, a flooded corridor, a generator board, a store, an abandoned office and a bricked vent tunnel. Electrical restoration, pump valves, a manifest for a floor that never officially existed. |
| 7 | **The Forgotten Residents** | The third floor at 3 ¾: eleven flats, one tenant's name on all of them, a caretaker's flat, a records office, the communal room and the last flat. Identity investigation, altered photographs, impossible dates, a recorded call. |
| 8 | **The Building Is Alive** | Ground-floor corridor, repeating stair, inverted flat, distorted security office, false exit and the chamber. Doors change, floors disagree, the feed runs ahead. The entity is named; the strongest revelations are held back. |

**New content:** 17 environments, 150 narrative nodes, 18 puzzles (32 total), 6 interactive sequences (11 total), 4 endings per chapter, 55 evidence records and 4 conclusions, 10 electrical circuits, and full English/Bengali parity for every new string.

**New systems on the Phase 6 framework:** chapter entry routes driven by Chapter 5/6/7 outcome flags, a save-schema migration (v1 → v2), breaker puzzles that must shed load before the standby generator can run, evidence-gated conclusions for the underground level, the witness line and the false exit, and a ch7 sequence that runs on a live room plate rather than a separate cutscene.

**Verification:** headless QA **2,379 checks, 0 failures**; rendered capture on the real GPU; performance probe median **~6.9 ms**; Windows export succeeds. Details in `TEST_REPORT.md`, `DEVELOPMENT_LOG.md` and `NARRATIVE_CONTINUITY.md`.
