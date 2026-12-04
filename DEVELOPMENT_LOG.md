# DEVELOPMENT LOG — Phases 1–2

**Project:** WHO GOES THERE?
**Phases:** 1 — Game Foundation; 2 — The Stairwell
**Branch:** `phase-2/the-stairwell` (built on Phase 1; `main` preserved and untouched)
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


---

# Phase 2 — "The Stairwell"

**Branch:** `phase-2/the-stairwell`, created from Phase 1's `ac4b74b`.
**Engine:** unchanged — Godot 4.4.1 stable, GDScript, GL Compatibility.

## Starting point

Phase 1 was complete, committed and pushed: 632 QA checks passing, a playable six-room prologue and six endings. Phase 2 started by reading the Phase 1 systems rather than assuming them: chapter boot was still prologue-specific, the HUD clock was hardcoded, and endings always unlocked `chapter_2`. Those assumptions had to become data before content could grow.

## Systems work

- `GameState` gained `clock` state, a `clock_changed` signal, `set_clock()` and `begin_chapter()`. The clock serializes, deserializes and resets with the rest of the state.
- `Narrative.start_chapter()` now resolves ordered `entry_routes` from either the chapter file or the chapter registry, applies a chapter-level `clock`, and boots the chapter's own `start_room`. Node-level `clock` fields advance the story time through `_apply_node_effects`.
- `Narrative` gained SFX aliases for the lift chime, pipe knock and fluorescent buzz.
- `GameController` no longer forces the prologue: it starts whatever chapter the state names, displays the correct subtitle and keeps the HUD clock in sync.
- `HUD.set_clock()` replaced the hardcoded 03:13 label.
- `chapter_select` now totals endings across every chapter that has a file and starts a chosen chapter directly.
- `ending_screen` gained a Continue action: prologue endings continue into Chapter 2; Chapter 2 endings unlock Chapter 3.

## Content

- `chapter_2.json`: 86 nodes covering seven arrival routes (six prologue outcomes plus a default), the landing and notice board, 4B and its cassette, the stairwell, the lift panel, and the basement boiler, fuse box, pipes, ledger and door below.
- Three new endings: **The Register** (`ch2_signed`), **No One on the Fourth Floor** (`ch2_erased`) and **Sublevel** (`ch2_below`). All three unlock Chapter 3.
- Five new rooms and two new items (cassette, building plan). A crowbar carried from the prologue opens an extra basement approach, so an old item changes a new scene.
- Story clock: 03:33 on entry, 03:41 on the stairs, 04:00 at the ledger.
- `en.json` / `bn.json`: 35 new keys each (211 total), including rooms, hotspots, items and the Continue label. Every new narrative node carries inline EN/BN prose.
- Five new procedural plates/icons and five new audio cues, generated by the existing `tools/` scripts and regenerated from scratch.

## QA additions and defects found

The suite grew from 632 to **1,009 checks**. New suites:

- `chapter_two` (202 checks): node types and text, edge resolution, condition/effect validation, ending completeness, chapter unlocks, room bindings, seven entry routes with a default, BFS reachability from the start, routes, room entry events and hotspot inspections, ending ids and clock values.
- `chapter_two_playthroughs` (32 checks): all six outcome routes plus the default, the cassette and building-plan pickups, tape playback, the ledger clock advance, and scripted playthroughs of all three Chapter 2 endings.
- Extended UI, save/load and navigation checks: both playable chapter cards, the ending Continue button, clock persistence and eleven-room navigation from every chapter start.

Three real defects were caught and fixed rather than papered over:

1. **Entry routes lived in the wrong place.** `chapters.json` carried the seven routes, but `start_chapter` read only `chapter_data`. Every Chapter 2 start therefore fell through to `ch2_landing_intro`. The engine now reads the chapter file first and falls back to the registry.
2. **Cross-chapter hotspot validation was scoped to the prologue.** Validating all rooms against the prologue graph reported every Chapter 2 inspect node as a missing root. The validator now resolves roots against every chapter with a file, while keeping prologue reachability strict.
3. **Navigation started only from the bedroom.** With eleven rooms, the old test could never reach the new floor. It now seeds BFS from every registered chapter's `start_room`, which is both correct and future-proof.

Two text defects were also fixed before testing: a stray Chinese `铅笔` in a Bengali notice and a mistyped Bengali phrase in the ledger scene. The node count, room count, item count and localization counts in the docs were corrected to match the data.

## Verification

- Headless import: clean, no script errors.
- `godot --headless --path . tests/qa.tscn`: **1,009 checks, 0 failures**, exit 0.
- Headless boot smoke run (`--quit-after 180`): exit 0, no script errors.

## Open items carried into Phase 3

- Human visual, audio and device review remains outstanding, exactly as in Phase 1.
- Chapter 2 shipped at 86 nodes rather than the planned 90–120; the graph is complete, but a later pass could deepen optional exploration.
- Chapter 3 has no content file yet; Chapter 2 endings unlock it symbolically and the menu says so.
- Undelivered Phase 2 systems (map view, evidence board, extra save slots, generated recap, lighting/phone sanity effects, per-floor audio filtering) are listed honestly in `ROADMAP.md`.
