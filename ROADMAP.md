# ROADMAP

## Phase 1 — Game Foundation ✅ (complete)

Delivered on `phase-1/game-foundation`:

- [x] Godot 4.4 project, modular folders, project settings, `.gitignore`, export presets
- [x] Analog-horror identity: original room plates, CRT/grain/fog/rain shaders, crimson accent language, custom cursors
- [x] Runtime typography and UI theme; responsive desktop and touch layouts
- [x] Data-driven narrative engine with conditions, effects, choices, flags and localization
- [x] Six-room, 74-node playable prologue, "Someone at the Door", with six reachable endings
- [x] Interactive phone, mirror, photographs, inventory, item use, journal
- [x] Hidden sanity with presentation tiers and a sanity-collapse ending
- [x] Save/load with checksums, atomic writes, autosave checkpoints, unlock profile
- [x] Central audio manager: five buses, limiter, crossfades, de-duplicated SFX, volume controls
- [x] Main menu, settings, credits, chapter selection, ending and pause screens
- [x] English/Bengali localization with full key parity
- [x] 632-check headless QA suite, all passing
- [x] Seven documentation files

**Exit criteria met:** the project imports, boots, runs headlessly, and every automated check passes. What remains is human playtesting, not missing foundation.

---

## Phase 2 — "The Stairwell" ✅ (complete)

Delivered on `phase-2/the-stairwell`:

- [x] 86-node Chapter 2 graph entered from all six prologue outcomes, plus a default route
- [x] Five new rooms: fourth-floor landing, stairwell, neighbour's flat (4B), lift and basement
- [x] Story clock progression (03:33 → 03:41 → 04:00), displayed in the HUD and saved
- [x] Two new items (cassette, building plan) and a crowbar-gated basement approach carried from the prologue
- [x] Three Chapter 2 endings: The Register, No One on the Fourth Floor, Sublevel
- [x] Ending screen "Continue" into Chapter 2 and chapter selection for both playable chapters
- [x] New plates, item icons and five new ambience/SFX cues, procedurally generated
- [x] Bengali coverage for every new string, with full key parity
- [x] 1,009-check headless QA suite, all passing, including entry routes, clock and all three endings

Not delivered in this phase, carried forward honestly:

- [ ] 90–120 nodes (shipped 86; the graph is complete but tighter than planned)
- [ ] Multi-room map view and evidence board
- [ ] Expanded save slots with thumbnails
- [ ] Generated chapter recap card
- [ ] Sanity-driven room lighting and phone interference
- [ ] Vertical camera drift, per-floor footstep filtering and a landing flicker shader
- [ ] Editor-side validation tool, version reachability diffing and Android profiling

---

## Phase 3 — "The Tenant Below"

- [ ] Chapter 3 graph, converging the Chapter 2 branches
- [ ] Basement and sub-basement rooms
- [ ] The building's history told through documents and recorded calls
- [ ] Final five endings, with an epilogue that reflects accumulated choices
- [ ] Credits sequence assembled from the player's route
- [ ] Full-game save migration and chapter replay

---

## Release track

### Before Early Access

- [ ] Human playtest pass at 16:9, 16:10, 4:3 and phone aspect ratios
- [ ] Audio mix and loudness pass; verify limiter under overlapping cues
- [ ] Accessibility: subtitle size, reduced motion completeness, colour-independent cues
- [ ] Native Bengali review and line-break tuning
- [ ] Windows and Android export pipelines, signed builds, device matrix
- [ ] Save compatibility policy and migration tests
- [ ] Content warning card and store-page copy

### Stretch

- [ ] Controller support (menu + dialogue navigation)
- [ ] Additional localization (Hindi, Spanish)
- [ ] Photo mode with spoiler-aware filtering
- [ ] Director's commentary unlocked after all endings

---

## Explicit non-goals

- 3D, free movement or combat
- Jumpscare-driven design; the horror stays environmental and psychological
- Online features, accounts or telemetry
- Runtime asset downloads or user-generated content

---

## Backlog (small, deferred)

- Clear cached theme resources on shutdown to silence the ObjectDB exit warning
- Replace the sanity-collapse `call_deferred` with a queued transition
- Add a `--qa` command-line flag that runs the suite without a separate scene
- Chapter card skip on input, not only on timeout
- Per-room ambience randomisation to reduce loop fatigue
