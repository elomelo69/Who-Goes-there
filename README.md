# WHO GOES THERE?

A text-driven psychological horror story for **Windows PC** and **Android**, built in **Godot 4.4** with GDScript.

> 3:13 AM. Someone is knocking at your front door.
> Your phone buzzes. The message is from your own number.

**Phases 1–2** deliver two complete, playable chapters — the prologue **Someone at the Door** and **The Stairwell** — on top of a data-driven narrative engine, a full analog-horror presentation layer, an audio system, save/load with integrity checks, English/Bengali localization and a 1,009-check automated headless test suite.

- **Version:** 0.2.0
- **Engine:** Godot 4.4.x (GL Compatibility renderer)
- **Studio:** Studio Mire
- **Branch:** `phase-2/the-stairwell`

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

Two complete chapters are playable, not a tech demo:

- **Eleven rooms** — the prologue's bedroom, living room, kitchen, bathroom, corridor and front door, plus Chapter 2's landing, stairwell, neighbour's flat (4B), lift and basement.
- **160 narrative nodes** (74 in the prologue, 86 in Chapter 2) across exploration, dialogue, internal monologue and choices.
- **Nine distinct endings** — six prologue endings and three Chapter 2 endings, all reachable and all unlocking the next chapter.
- **Chapter 2 entry routing** — the prologue's six outcomes each open Chapter 2 on a different arrival scene, with a default route for unusual states.
- **A story clock** that moves from 03:13 to 03:33 to 04:00, displayed in the HUD and serialized in saves.
- **Interactive phone** with three conversation stages and a message thread from the protagonist's own number.
- **Inspectable objects** — mirror, photographs, clock, wardrobe, fridge, bathtub, door chain, peephole, service door and more.
- **Nine inventory items** across both chapters. The phone and pills can be used from inspection; Chapter 2 adds the cassette and the building plan, and a carried crowbar opens an optional basement approach.
- **Hidden sanity** that shifts text, colour, grain and whisper frequency — and can end the story on its own.
- **Persistent flags, choices and story clock** written into the save, ready for Chapter 3.
- **Autosave checkpoints**, a manual save slot, and a save format that detects tampering.
- **English and Bengali UI/story text**, switchable at runtime.

The main menu exposes Chapter Selection and Continue with honest disabled states rather than broken buttons. Chapters 1 and 2 are playable; Chapter 3 is listed as in development.

---

## Requirements

- **Godot 4.4.x** (standard build, not .NET). The project was built and tested with 4.4.1 stable.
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
  autoload/                Loc, Settings, Audio, GameState, Narrative, SaveManager, Router
  ui/                      UITheme, UIKit, TypewriterLabel and the menu/settings screens
  game/                    GameController, RoomView, Hotspot, DialoguePanel, HUD,
                           phone/journal/inspector overlays, pause menu

data/
  narrative/chapters.json  Chapter registry (prologue and Chapter 2 playable)
  narrative/prologue.json  74-node prologue graph and its six endings
  narrative/chapter_2.json 86-node Chapter 2 graph, entry routes and three endings
  narrative/phone.json     Three phone conversation stages
  rooms/rooms.json         Eleven rooms: plates, ambience, hotspots, exits, entry events
  items/items.json         Nine items: names, descriptions, icons, use effects
  localization/en.json     211 keys
  localization/bn.json     211 keys (complete parity)

assets/
  textures/rooms/          Twelve original room plates (incl. title)
  textures/items/          Ten item/polaroid icons
  textures/ui/             Cursors and grain tile
  audio/ambience|music|sfx|ui   39 original WAV assets
  audio/default_bus_layout.tres Master / Music / Ambience / SFX / UI buses
  shaders/                 room_fx, crt_overlay, fog, rain_overlay
  fonts/                   Four OFL families + licenses

tests/qa.tscn, qa_runner.gd   Headless automated QA
tools/generate_art.py          Reproducible procedural art generator
tools/generate_audio.py        Reproducible procedural audio generator
```

---

## Systems overview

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

Supported effects: `flag`, `flag_inc`, `item`, `sanity`, `clock`, `room`, `unlock_chapter`, `ending`, `audio`, `journal`, `checkpoint`.

Chapters may declare `entry_routes` in the registry: ordered `requires`/`node` pairs evaluated when a chapter starts, so the previous chapter's outcome selects the opening scene without engine changes. A chapter-level `clock` sets the story time; nodes may advance it with a `clock` field.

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

`Loc` reads `data/localization/*.json`, supports `{en, bn}` inline narrative text and `{placeholder}` interpolation, and emits `language_changed` so every live screen refreshes. Both tables currently hold the same 211 keys.

---

## Content and asset pipeline

Every image and sound in the repository is original and generated by scripts in `tools/`:

```bash
python3 -m venv /tmp/wgt_tools/venv
/tmp/wgt_tools/venv/bin/pip install pillow numpy
/tmp/wgt_tools/venv/bin/python tools/generate_art.py
/tmp/wgt_tools/venv/bin/python tools/generate_audio.py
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

- Chapter 3 is listed in the chapter registry but is not implemented; the menu states this rather than offering a dead entry.
- Bengali coverage is complete for UI and narrative strings, but the Bengali text has not been reviewed by a native speaker.
- Automated QA runs headless; it cannot judge framing, timing, mix balance or how the horror actually feels. Those need a human at the keyboard — see the testing guide.
- No Windows/Android binaries are committed, and no device export was produced in the build environment.
- The exit-time ObjectDB warning in headless runs comes from cached theme resources being released at shutdown; it does not affect gameplay.
