# DEVELOPMENT LOG — Phases 1–6

**Project:** WHO GOES THERE?
**Phases:** 1 — Game Foundation; 2 — The Stairwell
**Branches:** `phase-1/foundation` → `phase-2/the-stairwell` → `phase-3/night-shift` (`main` preserved and untouched)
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

## Phase 3 — "Night Shift"

### Starting point

`phase-3/night-shift` branched from the completed Phase 2 tip (`ea4ef60`). The prologue and Chapter 2 were already green at 1,009 checks. The brief changed the game's direction: first-person fixed-camera psychological horror, routine duties, CCTV, a dynamic director, an impersonating entity and a sealed flat. The existing narrative engine, saves, localization and presentation layer were kept; the new layer was added beside them.

### Build order and rationale

1. **Systems before content.** Six autoloads were written first: `HorrorDirector`, `EntityController`, `EnvironmentController`, `ShiftTasks`, `EvidenceManager`, `CCTVSystem`. Their state lives inside `GameState`, so the existing checksummed save envelope captures it without a format fork.
2. **Data before rooms.** Encounters, entity stages, environment defaults, seven duties, eight evidence entries and four cameras were authored as JSON. The chapter was written only after the ids those files expose were stable.
3. **Rooms internally connected.** The five caretaker rooms link to each other and nowhere else. That keeps Chapter 2 from wandering into Night Shift and keeps Night Shift's navigation legible.
4. **Presentation after data.** `RoomView` was rebuilt around back/plate/mid/fore layers while retaining legacy single-plate support. Procedural art produced the plates, layers and CCTV stills; no external imagery was introduced.
5. **Graph with gates, not scripts.** The report and full report use ordinary `requires` conditions. Locked choices remain visible with a reason. The director cannot alter duties, items or room.
6. **Wire last.** HUD buttons, overlays, entity signals, environment application, chapter boot and Continue flow were connected after the systems passed isolated tests.

### Defects found and fixed

- `HorrorDirector` validated `encounter.environment` with `get()` and then indexed it directly; any encounter without an environment block raised a runtime error. It now stores the returned dictionary once.
- CCTV anomaly logging attempted to collect evidence ids of the form `cctv_cam_lobby`, which do not exist. Camera logging now maps `cam_fourth` to the authored `cctv_camera_3` document and rejects duplicate logs.
- The four-room layer test initially asserted an array where `RoomView` exposes a boolean `_layers` flag, producing a headless script error. The test now checks the flag.
- The Chapter 3 route test called `EntityController.appear()` at stage 0, where the entity is intentionally dormant. The test advances to stage 1 before asserting presence.
- The report was reachable before any duty was complete. Duty and evidence conditions were added to the report and dawn-wait choices, with `show_locked` so the requirement is visible.
- Three stray non-Bengali words (`powinির`, `speaker`, `incluso`) were removed from Bengali lines.

### QA additions

The suite grew from 1,009 to **1,290 checks**:

- `caretaker_systems` (60): data loads, seeded director, context suppression, minimum interval, cooldown/history, intensity clamps, entity stages/appearance, environment persistence, duties, evidence links, CCTV logging and state survival through `serialize()`/`deserialize()`.
- `chapter_three` (33): 68 nodes, five endings, edge resolution, required-duty sources, all entry routes, opening clock, report duty gate, full-report evidence gate, 4A room binding and sighting withdrawal.
- `chapter_three_playthroughs` (17): scripted Daybreak, Truth, Mimic, Sealed and Resignation endings.
- `game_scene` (40): a live headless Chapter 3 boot, layered plates, shift HUD, all three overlays, entity presence.
- Existing suites were extended for 13 autoloads, new action/effect/condition contracts, 267 localization keys, seven settings sliders, three playable chapter cards, the Chapter 2 → Chapter 3 Continue button, and narrative-teleport room reachability.

### Verification

- Headless import: exit 0; only the container's `fontconfig` warning.
- QA: **1,290 checks, 0 failures**, exit 0.
- Headless boot smoke (`--quit-after 180`): exit 0, no script errors.
- Not performed: a windowed visual pass, audio listening, manual mouse play, Windows/Android export or device test.

### Open items carried into Phase 4

- Human visual and audio review remains the largest gap, now concentrated on the caretaker rooms and entity presentation.
- The new room state is expressed through tint, flicker and light rather than bespoke animation.
- Bengali caretaker text has parity but no native review.
- Exports and device profiling remain undone.

---

# Phase 4 — "Advanced Horror Production"

**Branch:** `phase-advanced/horror-production` (from `004ffb5`, preserving `main` and `phase-3/night-shift`)
**Result:** five chapters, 21 rooms, 310 nodes, 43 encounters, eight CCTV feeds, 19 evidence documents, 1,532 checks, 0 failures.

## Starting point

The audit began from the Phase 3 branch at commit `004ffb5` (the breathing-path fix). The baseline suite passed 1,290 checks. Reading every autoload, room dataset, chapter graph and tool confirmed that the caretaker layer was sound but shallow: four cameras, eight documents, eleven events, a three-stage entity and no hidden psychological state. The main gaps were content and consequence, not architecture.

## Build order

1. **Persist first.** `GameState` gained `psych_state`, `cctv_state` and `flashlight_on`, with defaults on deserialize so old saves keep loading. Every later system writes through this state; no hidden globals.
2. **Hidden psychology.** `PsychologicalSystem` was added as its own autoload. It can distort ambient strings and the displayed clock, and it marks every hallucination. It cannot set flags, remove evidence or write inventory — the invariant the QA suite now enforces.
3. **Entity behaviour machine.** `EntityController` was rewritten around eight behaviours with durations, postures, audio cues and a withdraw timer. `entity.json` v2 carries four guises and seven sighting anchors. Escalation is deterministic and timer-bounded so a sighting cannot trap a run.
4. **Consequences, not captions.** `HorrorDirector` gained a `world_event` signal and an `_apply_consequences` pass for behaviour, pressure, displaced props, doors, curtains, emergency lighting, room numbers, CCTV and hallucinations. Encounter count grew from 11 to 43, with cooldowns and a wider history.
5. **CCTV as investigation.** `CCTVSystem` moved from four static feeds to eight simulated ones with IDs, timestamps, delay, signal loss, static, motion, entity-only figures and contradiction notes. Camera state is serializable.
6. **Visual layer.** New flashlight shader, room anomaly layer (curtain, chair, photograph, window figure, footprints, mirror, clock), emergency tint and entity postures. Rooms gained a flashlight toggle and contextual actions for lights, curtains, doors, mirrors, panels and calls.
7. **Content.** Five rooms, two chapters, 82 new nodes and seven endings were authored through `tools/generate_chapters_45.py`. The generator validates destinations, allowlists, bilingual text, effect types, SFX aliases and reachability before it writes JSON.
8. **Assets.** `tools/generate_chapter45_art.py` produced 15 layered plates and five CCTV stills; `generate_audio.py` gained four room beds plus ventilation, wind, distant steps, crowd whispers and phone interference.
9. **QA.** The suite gained dedicated psych/entity/encounter/CCTV suites and a full Chapter 4–5 validator, including applying every authored effect and booting both chapters through the real narrative engine.

## Defects found and fixed

- Generator reported 47 unreachable nodes; navigation and entry-route awareness were added, and two archive nodes were authored to cover hotspots that had no story node.
- Chapter allowlists omitted the lobby that Chapters 4–5 return to.
- Room overlay plates were saved as RGB, which painted the foreground black; alpha is now preserved and the composites were re-inspected.
- `var next :=` on an untyped array element failed static analysis; explicit typing fixed it.
- `psych`, `behavior` and `entity_appear` effects were missing from `Narrative.apply_effects`.
- Four encounter SFX aliases, the wind path and camera 8's feed path were wrong or missing.
- The ending chain stopped at Chapter 3; 3→4 and 4→5 were added.
- UI tests still assumed three chapter cards; they now assert five.

## Verification

`godot --headless --path . tests/qa.tscn` → **1,532 checks, 0 failures**, including a live boot of both new chapters, every authored effect, full graph reachability, legacy-save defaults and all new asset checks.

Graphical testing could not run: the container has no display server, Xvfb, GL/EGL stack or root access, and `--headless` uses a dummy renderer. The room composites were inspected as source images instead. No screenshot is claimed.

## Remaining work

Human visual and audio review, native Bengali review of the new text, in-game framing and shader tuning, and device exports. These are recorded in `ROADMAP.md` and `TEST_REPORT.md` rather than presented as done.

---

# Phase 4.5 — Independent verification and stability audit

**Branch:** `phase-4.5/verification` (from `4cba4e5`, preserving `main` and `phase-advanced/horror-production`)
**Engine:** Godot 4.4.1 stable, headless for logic, Xvfb + Mesa for captures
**Result:** 1,709 checks, 0 failures; 54/54 audio files valid; boot smoke clean.

## What was audited

Every ending in Chapters 3–5 is now reached by a state-space walker that drives the real `Narrative` engine: it opens authored hotspots, returns to the chapter hub, evaluates choice requirements, applies effects and records the ending. Chapter 3 walks start from a completed duty sheet (its report endings require the CCTV anomaly), Chapter 4 from the Chapter 3 hand-off, and Chapter 5 from the Chapter 4 hand-off. The continuation suite walks each ending, then verifies the outcome flag, unlock, save round-trip, evidence survival, route selection and next-chapter boot.

Seeded playthroughs run eight randomized shifts and assert that each reaches an ending, that encounters respect the minimum interval and per-encounter cooldowns, never fire during dialogue and never push sanity through its floor. A dedicated fairness suite checks the same invariants directly and confirms every manifestation withdraws on its timer.

## Defects found and fixed

- 17 empty-destination choices in Chapters 2–3 errored on click and never closed. Empty destinations now emit `conversation_closed` and return to the room.
- `HorrorDirector.simulate()` could emit multiple encounters in one call and reset the interval to the floor. It now emits at most one and keeps a minimum gap.
- CCTV camera buttons overflowed narrow layouts; the row is now a responsive grid, and touch targets across HUD, settings, evidence and CCTV are at least 44 px.
- Audio playbacks, fades and the main menu's looping background tween survived shutdown. Players now stop and release their streams, fades are killed, and the menu tween is stopped in `_exit_tree`.
- The QA walker itself had two bugs: it referenced a non-existent `Narrative.chapter_id`, and its per-walk seeds shared nested state. Both are fixed, and walks now start from real chapter hand-offs.

## Audio

`tools/validate_audio.py` reads every WAV without external dependencies and checks format, silence, peak, clipping, DC offset and loop seams. All 54 files pass: 44.1 kHz stereo PCM16, highest peak 0.850, no clipped samples. Loop checks use the importer's `loop_mode` and compare the seam jump to the file's own frame-to-frame motion, so noisy beds are not failed for being noisy.

## CI and exports

`.github/workflows/ci.yml` runs on every non-main branch push and pull request: headless QA with a JSON report and logs, the audio validator, the boot smoke test, rendered screenshots under Xvfb with Mesa, and a Windows export with the official 4.4.1 templates. Artifacts: `qa-results`, `screenshots`, `windows-build`. First run: [47378985975](https://github.com/elomelo69/Who-Goes-there/actions/runs/47378985975) — all three jobs succeeded; artifacts `qa-results`, `screenshots` and `windows-build` (169 MB) were produced. The screenshot harness rejects blank or undersized frames, and the Windows binary was exported with the official 4.4.1 templates.

## Shutdown

`AudioManager.shutdown()` runs before QA and smoke exit and on window close, waiting for the mixer to release playbacks. The game's boot/quit smoke test reports no leaked instances or resources. The QA harness still reports two `Tween` objects that are not in the processed-tween list and hold nothing; this is recorded as harness residue.

---

# Phase 5 — Cinematic Immersion

**Branch:** `phase-5/cinematic-immersion`, cut from the verified Phase 4.5 commit `aff8ac3`.
**Engine:** Godot 4.7.2 stable, Windows 11, GL Compatibility, Radeon RX 5500 XT.

This phase moved the project from cloud development back to a local desktop, so for the first time every claim below could be checked against a real rendering pipeline, a real GPU and real screenshots.

## Audit findings that shaped the phase

The graphical audit found a presentation failure that no headless test could see: the game rendered almost black. Three separate causes stacked up:

1. `RoomView.apply_environment()` darkened the room plates with `brightness = 0.5 + light * 0.5` while also laying a flat black `ColorRect` at up to 0.82 alpha over the room, and the CRT overlay added another 30% vignette on top. At the lobby's authored light level of 0.72 the composite was roughly a fifth of the intended exposure.
2. The plates themselves were flat vector illustrations — large untextured rectangles with no perspective, no contact shadow and no light falloff. Texturing alone would not have fixed the darkness, and lighting alone would not have fixed the art.
3. `tests/capture_screens.gd` photographed the game 1.0 s after spawning, while the chapter title card still covered the screen, so the committed screenshots showed title cards over a black field rather than rooms.

Two further defects surfaced during the audit:

- The CCTV console, duty sheet and evidence board were constructed in code and added to a `CanvasLayer` without ever receiving a size, so the whole panel laid out against a zero-sized rect in the top-left corner. The evidence board's text column was collapsed to a few characters wide.
- `project.godot` never set `pointing/emulate_mouse_from_touch`, so the shipped build had no touchscreen support despite the brief and the existing QA assertion. This was the single failing check in the local baseline (1,709 checks, 1 failure).

## Environment art

`tools/generate_cinematic_art.py` replaces the flat plate renderer for all 21 rooms. It is driven by `data/rooms/rooms.json`: every hotspot rectangle is handed to an object painter, so the door you can click is the door that was drawn. The renderer adds perspective shells (interior, corridor, stair, hall, utility, archive aisle, lift cabin, sealed flat, entrance, office), surface work (plaster mottling and damp, wood grain, tile grout with per-tile tone variation, concrete form-work seams, perspective floor boards), contact shadows and edge light on every prop, practical light pools, a cold window spill, dust in the key light and a filmic grade with grain.

Layered rooms keep their `_back` / `_mid` / `_fore` stack: the back plate is the shell with wall-mounted fixtures, the mid plate carries floor furniture and the entity figure on transparency, and the fore plate holds the near-camera frame and dust. The parallax the existing code already implemented now has real depth to move against.

## Lighting and darkness

`assets/shaders/room_light.gdshader` replaces the flat black overlay with a multiplicative light pass. It shapes darkness around a practical key pool placed on a real fixture in the room (lamp, bulb, monitor bank, fuse panel), adds cold window spill where a window exists, tints everything red under emergency power, and keeps a hard ambient floor so required interactions stay visible. The edges fall off without hiding objects, and the plate itself is only gently graded.

- **Flicker** is an amplitude uniform driven from GDScript with two out-of-phase sine terms — an unsteady ballast, not a strobe. `reduce_flashing` freezes it to zero.
- **Darkness adaptation** eases exposure towards a slightly higher value over roughly three seconds, beginning at 0.86 when a room loads.
- **Light switches, panels and emergency power** keep their existing behaviour and now read correctly because the light pass responds to the same environment state.

## Paranormal catalogue

43 → 75 encounters. The 32 new events were written against the existing schema and validated by the suite for bilingual captions, cooldowns, weights, intensity bands and sound aliases. They favour restraint and world consequence over jumpscares: sealed-door light, a repeating CCTV loop, a chair that has turned to face the lens, a mug on the wrong end of the counter, handprints on the outside of a fourth-floor window, a keypad that types four digits by itself, a lift that stops at a floor below the basement, and a landing where every door opens onto the room you are standing in.

## CCTV

The feed is now a shader (`cctv_feed.gdshader`): chromatic bleed, grain and horizontal tearing that scale with the lost signal, fixed scanlines, a rolling sync bar, a per-camera tube tint, and a hard cut to black when the feed drops. The overlay adds a blinking REC lamp, a hairline motion box that tracks deterministically per camera, and a dropped-signal card.

## Bugs found and fixed

| Defect | Cause | Fix |
| --- | --- | --- |
| Game rendered near-black | plate darkening + flat black overlay + double vignette | multiplicative light shader with an ambient floor; plate grade reduced |
| Two leaked GPU textures at exit | custom mouse cursors stayed installed inside `DisplayServer` past `RenderingServer` teardown | `Settings.release_cursors()` clears them and drops the references in `_exit_tree` |
| `CompressedTexture2D` freed after server shutdown | theme built `ImageTexture` slider grabbers cached for the process lifetime | grabbers are now imported PNG resources |
| CCTV / duty sheet / evidence board collapsed into the corner | code-built overlays added to a `CanvasLayer` with no size | `UIKit.fill()` after `add_child` |
| Touch input absent | `pointing/emulate_mouse_from_touch` never set | enabled, with `emulate_touch_from_mouse` left off |
| Utility-room floors rendered pure black | `concrete()` only modulated existing pixels, and the floor was never filled | base fill before modulation |
| Screenshots showed title cards | capture harness waited 1.0 s against a 3.5 s chapter card | harness waits out the card and forces the requested room |

## Performance

`tests/perf.tscn` samples presented frames while cycling rooms.

| Metric | Result (1440×810, RX 5500 XT, GL Compatibility) |
| --- | --- |
| Median frame | 7.03 ms (≈142 fps) |
| 95th percentile | 7.54 ms |
| Worst frame | 34.3 ms (room transition) |
| Frames sampled | 426 over 8 s |

## Verification

- QA: **1,728 checks, 0 failures** (1,709 inherited + 19 new Phase 5 checks).
- Rendered capture: **25 shots, 0 failures**, no leaked textures.
- Audio: **54/54** files pass format, peak, clipping, DC and loop-seam checks; highest peak 0.850.
- Windows export: succeeded, 195 MB single-file executable.

## Limitations recorded honestly

- Audio could not be auditioned. Every check is technical and offline; nobody listened.
- Screenshots were inspected by the agent, not by a human art director, and they are not a human visual review.
- The room art is procedural illustration with real texture and lighting, not photographic realism. It is a large step from flat vector plates, not a replacement for hand-painted production art.
- Bengali text is machine-authored and still needs a native review.


---

## Phase 6 — Advanced Interactive Horror Systems

**Branch:** `phase-6/interactive-horror` (from `phase-5/cinematic-immersion`, `main` untouched)
**Version:** 0.6.0
**Date:** 5 December 2026
**Engine:** Godot 4.7.2 stable, GDScript, GL Compatibility

### Starting point

Phase 5 closed at 1,728 checks and 0 failures on the cinematic-immersion branch. Phase 6 began by re-running that suite to confirm the baseline, then audited the interaction layer: narrative nodes were rich, but environmental interaction was still mostly "click hotspot, read prose, choose a line". Hyphothesis: attach mechanisms to hotspots that already exist, so art alignment survives and the story never depends on a puzzle.

### What was built

- **Four new autoloads** registered after `EvidenceManager`: `PuzzleEngine`, `ElectricalSystem`, `MimicSystem`, `HorrorSequences`.
- **Authored content**: 14 puzzles, 8 circuits + anomaly, 4 residents, 5 sequences, 3 item combinations, 25 new evidence records and 6 conclusions, 3 new duties.
- **New UI**: `puzzle_overlay.gd` (~900 lines, eight widgets), `observe_panel.gd` (normalized-region clicking on a real plate), `sequence_overlay.gd`, and a rebuilt `evidence_overlay.gd` with Records/Residents/Conclusions tabs and connect-two-records.
- **Wiring**: `game_controller.gd` routes `puzzle`/`sequence` actions, feeds telemetry (darkness, revisits, CCTV, evidence, duties), and runs an ignore timer; `game_state.gd` serializes four new state dictionaries; `item_inspector.gd` gained combining and rotation; settings gained a hints toggle.
- **Integration**: nineteen existing hotspots in `data/rooms/rooms.json` gained a `puzzle` or `sequence` key, keeping their original `inspect`/`go` behaviour and node targets.

### Design decisions worth recording

1. **Rewards, not gates.** A puzzle-gated hotspot opens the mechanism first; closing it unsolved still enters the narrative node. Solving is what yields evidence, items, flags and duties. This makes a soft-lock structurally impossible without weakening the interaction.
2. **The building starts compliant.** Default circuit load was authored at 30A against a 32A board; the sealed 9A ring cannot come up until something is shed. QA caught the first draft, which started at 35A — an immediately-overloaded building. The archive lighting became the spare load.
3. **Breaker answers are judged on the board.** The first implementation trusted a client-supplied `{"valid": true}`. It now recomputes the circuit state server-side, and `ElectricalSystem.arrange()` provides the guaranteed-solvable configuration used by `answer_for()` and the QA suite.
4. **Wrong accusations must be possible.** `can_conclude()` originally required contradictions, which only the impostor has — so an innocent could never be named and "meaningful consequences" were unreachable. It now requires two collected records for that resident, so a thin case can be wrong, costs composure, and can be revised.
5. **Sequences cannot kill.** Every outcome's sanity delta is clamped so composure never reaches zero inside a sequence; the worst result is a near-collapse flag.
6. **One observation beat was missing.** `seq_impossible_calls` shipped as narration → choice. QA's structural check required three steps, and the fix was content, not a relaxed assertion: an observation step over the neighbour's phone now precedes the decision.

### Defects found and fixed during the phase

- `puzzle_engine.gd` inferred a Variant from `answer_for()`; the project treats that warning as an error, so the autoload failed to compile until the type was explicit.
- The distribution board started at 35A against a 32A capacity (see above).
- The breaker puzzle could never be solved because `answer_for()` asked `can_balance()` while `_accepts()` demanded a client boolean; both now use the authored `require_on` set.
- `plan_note` linked to `floor_plan`, an inventory item rather than an evidence record — the link validator caught it; it now points at `archive_ledger`.
- `item_inspector.gd` referenced `page.wav`, which does not exist; it uses `lock_click.wav`.
- One Bengali value (`puzzle.prompt_status`) was empty; the key was removed rather than shipping a blank string.
- Observation regions were 37 px tall on a 1440×810 frame; they now carry a 44 px minimum.
- Evidence overlay buttons rendered at 43 px and failed the touch-target audit; all interactive controls in the new overlays are 44 px.
- A stray `log_bn` key and a duplicated "eleven breakers" line (there are eight) were cleaned up in the data.

### Verification

- Headless QA: **1,832 checks, 0 failures** (baseline 1,728 preserved; 104 new checks).
- Rendered capture on the real GPU: **32/32 screenshots**, including seven new shots of the keypad, distribution board, mirror observation, document matching, sequence narration, sequence observation and sequence decision.
- Performance probe: median **6.93 ms** (Phase 5: 7.03 ms) — no regression.
- Windows export succeeded (`builds/windows/WhoGoesThere.exe`).

---

## Phase 7 — The Descent into Madness

**Branch:** `phase-7/descent-into-madness`, cut from `phase-6/interactive-horror` (the last verified development branch), not from `main`.

### Audit before authoring

The first pass read every chapter file, the relation graph, the ending flags and the QA runner rather than trusting the Phase 6 summary. Four things mattered:

1. Chapter 5's four endings carried no `unlocks`, so nothing could hand over to Chapter 6.
2. Chapter 5 already had outcome flags in `ending.set`, not in a top-level `effects` array; the handoff patch had to use the same shape.
3. The QA runner hardcoded 44 evidence records, 14 puzzles, 5 sequences, 8 circuits and version 0.6.0, and only knew about chapter files 2–5 when resolving hotspot nodes.
4. The building's default electrical load was 30 A against a 32 A board, leaving exactly 2 A of headroom — enough for emergency lighting, not for a generator.

### Authoring pipeline

Content was authored in Python modules (`tools/p7_chapter_6.py`, `p7_chapter_7.py`, `p7_chapter_8.py`, `p7_rooms.py`, `p7_puzzles.py`, `p7_evidence.py`, `p7_extra_nodes.py`, `p7_locales.py`) and merged by `tools/build_phase7.py`, so English and Bengali could not drift and every id stayed predictable. `tools/validate_phase7.py` mirrors the QA structural rules outside Godot: reachability, destination resolution, hotspot wiring, locale parity, evidence rewards. It caught 33 authoring defects before the engine saw the data.

### Defects found and fixed during the build

- `ch6_hatch`, `ch6_drain`, `ch6_final`, `ch8_chamber`, `ch8_core_figure` and `ch8_sighting_stair` were initially unreachable from their chapter roots; choices were authored from the hubs rather than leaving hotspot-only nodes.
- `ch7_child_room` was only reachable from its own ending; the landing now offers the last flat directly.
- Escaped quotation marks were serialised as literal backslashes in nine Chapter 7/8 nodes; the builder now strips authoring escape artefacts.
- Puzzle hotspots were wired as `inspect` without a node, which the engine treats as a no-target action; every puzzle hotspot now carries `node` + `puzzle`, matching the Phase 6 pattern.
- One hotspot pointed at `ch7_inside`, a node id that does not exist (the authored id is `ch7_flat_inside`).
- The electrical board gained two circuits; the default load would have been 32 A + 2 A emergency, so emergency lighting is part of the 32 A and the generator (6 A) is off by default. Turning it on requires shedding the 4B ring — which is what the puzzle teaches.
- Chapter selection only unlocked Chapters 1–5 in its test, so the three new locked chapters failed the "no chapter marked unavailable" audit; the test now unlocks all eight and expects eight playable cards.

### Verification

- Headless QA: **2,558 checks, 0 failures** (Phase 8 / Chapter 10: 32 nodes, 7 endings, 3 new rooms, 3 new evidence entries, ch9→ch10 continuation, version 0.9.0; audio 54/54; export 250 MB; perf 6.96 ms).
- Phase 10 final QA: 2,558/0, audio 54/54, export 250 MB, security audit clean, no secrets, temp files gitignored.
- Phase 10.5 playthrough verification: graphical capture 64 shots / 0 failures at 1440x810, Godot GL Compatibility on Radeon RX 5500 XT; no critical defects observed in rendered frames. Human playtesting and native-speaker Bengali review NOT performed (limitation).
- Rendered capture on the real GPU: every new room, six new puzzle overlays, two new sequences and a Chapter 8 ending.
- Performance probe: median unchanged from Phase 6 within noise.
- Windows export succeeded.

---

## Phase R2 — লোককথা (2026-12-05)

Branch `phase-reimagined/folk-horror`, commit `e5723a9`.

- Verified Phase R1 did not exist; created the branch from `4550e4c`.
- Added `Episodes` and `Narrator` autoloads; narration script format in
  `data/narration/`; `narrate` narrative effect.
- Split `Loc` into interface, story, narration and subtitle languages;
  extended `SettingsManager` and the settings screen.
- Authored Episode 01 narrative, 18 narration lines, catalogue and glossary.
- Generated three village/marsh plates via new palettes in
  `tools/generate_cinematic_art.py`.
- Extended QA to 2,687 checks; added episode reachability checks.
- Renamed the Windows export to `LokKotha.exe`; updated CI paths.
- Fixed a Tween misuse in narrator ducking and a dead-end in the episode
  (silence ending had no entrance).

Known: no voice recordings, stylized (not photoreal) art, no human playtest.


---

## Phase R3 — signature experience (2026-12-05)

Branch `phase-reimagined/folk-horror`, version 0.12.0.

- Added `FolkDirector` (11 rules, priorities, cooldowns, once flags, silence,
  tension ladder, deterministic variants, stereo presence cues, state
  snapshot/restore).
- Added `MemoryOverlay`, `ListenOverlay`, `VariantFigure`; room view can apply
  variant/tension layers without moving hotspots or exits.
- Extended `GameState` with `folk_state`, `bookmarks` and `narration_state`;
  the unlock profile now persists bookmarks.
- Added 47 bilingual narration/glossary/settings keys; QA now runs 2,849 checks.
- New authored assets: sepia memory plate and `bamboo_creak.wav`, both
  generated in-repo.
- Storybook: page-turn entrance, read percentage, bookmark toggle, hidden
  commentary page, glossary link.
- Narration replay/skip on `V`/`X` and touch buttons; the automated graphical
  playthrough still reaches `shk_wrong`.
- Known: no voice performance, procedural (not photoreal) art, native-speaker
  review and human playtest still pending.
