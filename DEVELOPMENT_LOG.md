# DEVELOPMENT LOG — Phase 1

**Project:** WHO GOES THERE?
**Phase:** 1 — Game Foundation
**Branch:** `phase-1/game-foundation` (main preserved and untouched)
**Period:** 4 December 2026
**Engine:** Godot 4.4.1 stable, GDScript, GL Compatibility

---

## Starting point

The repository contained a single 16-byte `README.md` and one initial commit. There was no Godot project, no art, no audio, no data and no tooling. Phase 1 therefore started from an empty folder rather than adapting existing code.

The `phase-1/game-foundation` branch was created before any project file was written, so `main` remains exactly as it was found.

---

## Build order and rationale

### 1. Toolchain and asset pipeline first

A Godot 4.4.1 Linux editor was installed into the build environment. Because the project must be original and license-clean, and because external asset downloads are a licensing risk, all imagery and audio were generated procedurally inside the repository:

- `tools/generate_art.py` — room plates, polaroids, item icons, cursors, grain tile, boot texture.
- `tools/generate_audio.py` — ambience loops, music beds, 21 SFX, 6 UI sounds.

Both scripts use Pillow and NumPy in an isolated virtual environment. They are ordinary development tools; the shipped game only reads the generated files. The first art pass was too dark when inspected, so exposure and contrast were retuned before the plates were accepted. The title plate (hallway, crimson door light, distant silhouette) was composed as the main menu's background.

Fonts were the only downloaded assets: Cormorant Garamond, IBM Plex Mono (Regular/Medium), Share Tech Mono and Noto Sans Bengali, all SIL Open Font License 1.1, with their license texts committed alongside.

### 2. Project skeleton

- `project.godot`: seven autoloads in dependency order (`Loc`, `Settings`, `Audio`, `GameState`, `Narrative`, `SaveManager`, `Router`), 1600×900 canvas with `canvas_items` stretch and `expand` aspect, landscape handheld orientation, GL Compatibility for Windows and Android, touch-to-mouse emulation.
- `.gitignore` excludes the `.godot/` cache, exported builds, Android keystores and credentials, Python caches and local QA output.
- `.gitattributes` normalizes text and marks binary assets.
- `export_presets.cfg` defines Windows Desktop and Android presets without any signing material.
- `assets/audio/default_bus_layout.tres` establishes Master / Music / Ambience / SFX / UI.

### 3. Presentation layer

Four shaders were written for the identity: `crt_overlay` (grain, scanlines, vignette, chromatic offset, flicker), `room_fx` (breathing, fog drift, desaturation and red shift at low sanity), `fog`, and `rain_overlay`.

A runtime theme (`UITheme`) and construction helpers (`UIKit`) build the entire interface in code: typography, hairline rules, crimson accents, buttons with hover/pressed states, margins, CRT and fog overlays. Scenes stay minimal `.tscn` roots, which keeps layout logic reviewable in one place and avoids a large, opaque editor-generated scene tree. `TypewriterLabel` reveals BBCode text safely and supports instant skip.

### 4. Autoload systems

- `Loc` — JSON tables, inline `{en, bn}` resolution, placeholder interpolation, `language_changed` signal.
- `Settings` — persisted preferences, display/cursor/locale application, `applied` signal.
- `Audio` — pooled SFX with de-duplication, ambience/music crossfades, bus volumes, hard limiter.
- `GameState` — flags, inventory, hidden sanity, journal, choices, endings, unlocks, serialization.
- `Narrative` — chapter loading, condition evaluation, effects, view construction, graph walking, ending dispatch.
- `SaveManager` — checksummed JSON envelope, atomic writes, profile of unlocks, summaries.
- `Router` — fade transitions, scene changes, chapter cards, ending hand-off.

### 5. Screens and gameplay

Boot card, main menu, settings, credits, chapter selection, ending screen, pause menu, and the game screen with `RoomView`, `Hotspot`, `DialoguePanel`, `HUD`, phone, journal and item inspector overlays. `GameController` owns room navigation, entry events, sanity presentation, checkpoints and endings.

### 6. Content

- `chapters.json`: prologue playable, Chapters 2 and 3 registered as in development.
- `rooms.json`: six rooms with normalized hotspot rectangles, exits, ambience, weather and one-time entry events. The corridor's visit counter gates two environmental events at the fourth and seventh visits.
- `items.json`: phone, crowbar, brass key, pills, two polaroids, torn note.
- `prologue.json`: 74 nodes, six endings, three of them combat/barricade variants of the doorstep decision, one phone ending, one service-door ending, and a sanity-collapse ending.
- `phone.json`: three stages — the first message, the reply thread, and the repeat visit.
- `en.json` / `bn.json`: 176 keys each, complete parity.

### 7. Compilation and smoke testing

Headless import surfaced several real static errors, fixed in three passes:

1. Variant-inferred `var` declarations that violated the project's inference settings.
2. A `has_node` helper colliding with `Node.has_node` (renamed `has_story_node`).
3. A member/function name clash in the main menu, a missing `_on_item_selected` handler, and an untyped `Array.pick()`.

A second import produced no script errors, and a headless boot run (`--quit-after 150`) completed without script errors.

### 8. Automated QA

A dedicated headless runner (`tests/qa_runner.gd`) was written to validate the project rather than assert that it "should" work. It covers configuration, localization, script/scene loading, every `res://` reference, narrative graph integrity and reachability, room and item data, inventory/state, save integrity including tamper detection, settings persistence, audio buses and stacking, UI wiring, and scripted playthroughs of all six endings.

First full run: **624 checks, 5 failures**. Each failure was diagnosed and fixed:

- Intentional empty `next` values and empty "leave" choice targets were being flagged; the validator now treats them as deliberate terminals.
- The sanity-only dissolution node had no graph edge; it is now an explicit validation root.
- A wrong breathing asset path in the item inspector was corrected.
- The SFX stacking assertion was rewritten to inspect pooled stream assignment, which is stable under the dummy audio driver.
- A phone-action validator assumed a stage field that the data legitimately omits (the controller derives it from flags).

A later pass exposed six missing settings label keys through runtime warnings; a label-key map plus two new localization checks fixed and now guard them. Boot click handling, dialogue hook/tween accumulation, the phone stage table and the bedroom re-entry event were also fixed in this pass.

Final run: **632 checks, 0 failures**, exit code 0.

---

## Key decisions

| Decision | Reason |
| --- | --- |
| Code-built UI over large `.tscn` trees | Reviewable, deterministic, easy to theme and localize; avoids merge-heavy scene files. |
| Data-driven chapters, rooms, items, phone | New chapters require JSON, not engine changes. |
| Normalized hotspot rectangles | One layout works on 16:9 desktop and tall/narrow phones. |
| English + Bengali in one inline string | Narrative text stays with its translation; no key sprawl for prose. |
| Checksummed JSON saves with atomic replace | Survives interrupted writes and detects tampering without a binary format. |
| Procedural assets | Original, license-clean, reproducible, no third-party attribution burden. |
| Disabled, explained menu states | Chapter Selection and Continue never present dead buttons. |
| Hidden sanity with no meter | Preserves ambiguity; expressed through prose, colour, grain and whispers. |
| Six endings, all unlocking Chapter 2 | Rewards every route while keeping the branch meaningful for the next chapter. |

---

## Open items carried into Phase 2

- Human visual review of every screen at 16:9, 16:10 and phone aspect ratios.
- Audio mix and loop-seam review on real hardware.
- Native-speaker review of Bengali prose and line breaking.
- Windows and Android export/device testing (needs templates and keystore).
- Chapter 2 content: "The Stairwell".
- Optional: replace the sanity-collapse `call_deferred` path with a queued narrative transition so the ending card can never race a room change.

No known crash, broken destination or unwired button remains in the Phase 1 build.
