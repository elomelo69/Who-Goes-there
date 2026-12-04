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

## Phase 2 — "The Stairwell" (next)

Continue the story directly from every prologue ending. The apartment building becomes the map.

### Content

- [ ] Chapter 2 narrative graph, 90–120 nodes, entered from all six prologue outcomes
- [ ] New rooms: stairwell, fourth-floor landing, neighbour's threshold, basement door, lift
- [ ] Recurring antagonist presence that reacts to the prologue ending and to sanity
- [ ] Two new items and one prologue item that changes a Chapter 2 scene
- [ ] Three Chapter 2 endings, at least one carrying a prologue-specific variation
- [ ] Bengali translation pass for all new text

### Systems

- [ ] Multi-room map/navigation view for the building
- [ ] Time-of-night progression (3:13 → 3:33 → 4:00) affecting available rooms
- [ ] Evidence board linking photographs, notes and phone messages
- [ ] Save slots expanded from one manual slot to three, with thumbnails
- [ ] Chapter-level recap card generated from flags, not hard-coded text
- [ ] Sanity effects extended to room lighting and phone interference

### Presentation

- [ ] Stairwell plate set and vertical camera drift
- [ ] Footstep/landing audio per floor, with distance filtering
- [ ] New shader variant for fluorescent flicker on the landings
- [ ] Ending screen variant that shows which prologue route was taken

### Technical

- [ ] Split narrative validation into an editor tool so writers get instant feedback
- [ ] Add automated reachability diffing between chapter versions
- [ ] Profile memory and load time on a mid-range Android device
- [ ] Add a settings option for typewriter speed per language (Bengali shaping is slower)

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
