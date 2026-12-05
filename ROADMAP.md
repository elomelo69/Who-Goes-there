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

## Phase 3 — "Night Shift" ✅ (complete)

Delivered on `phase-3/night-shift`:

- [x] 68-node Night Shift graph, entered from all three Chapter 2 outcomes plus a default lobby entry
- [x] Five layered caretaker rooms: lobby, security office, fourth-floor landing, plant room and sealed 4A
- [x] Six new autoload systems: `HorrorDirector`, `EntityController`, `EnvironmentController`, `ShiftTasks`, `EvidenceManager`, `CCTVSystem`
- [x] Seeded horror director with intensity bands, 15-sanity fairness floor, per-event cooldowns, four-event history and context suppression
- [x] Eleven encounters, three entity stages, per-room environment state and room-bound sightings
- [x] Seven duties (five required), report lock, full-report evidence lock, duty sheet overlay
- [x] CCTV console with four feeds, anomaly logging and camera-three evidence; evidence board with eight documents and related links
- [x] Five endings: Daybreak, The Report, The New Tenant, Sealed and Resignation
- [x] HUD duties/CCTV/evidence actions and Chapter 2 → Chapter 3 Continue flow
- [x] Layered `RoomView` with parallax, tint, flicker, entity silhouette and legacy-plate fallback
- [x] Five new ambience/SFX cues; generated room layers and four CCTV stills
- [x] Horror intensity and reduce-flashing settings
- [x] 1,290-check headless QA suite, 0 failures, including a live Chapter 3 scene boot and all five endings

Not delivered in this phase, carried forward honestly:

- [ ] Human visual, audio and device review of the caretaker rooms, entity and CCTV presentation
- [ ] Bespoke animation for door seals, lift doors and monitor changes (state changes are currently light/tint/flicker)
- [ ] Native-speaker Bengali review of the caretaker text
- [ ] Expanded save slots with thumbnails
- [ ] Room map and a physical evidence wall (the evidence board is a list)
- [ ] Controller navigation for the new overlays
- [ ] Windows/Android exports and device profiling

---

## Phase 4 — "Advanced Horror Production" ✅ (complete)

Delivered on `phase-advanced/horror-production`:

- [x] Repository audit and regression baseline at 1,290 checks before expansion
- [x] Chapters 4–5: **The Resident Who Never Left** (49 nodes, 3 endings) and **Behind the Sealed Door** (33 nodes, 4 endings)
- [x] Five new layered rooms (archive, laundry, flat 4B, fifth-floor stair, pre-seal 4A) and 21 total rooms
- [x] Chapter 3 outcome routing into Chapter 4, and all three Chapter 4 outcomes into Chapter 5
- [x] Entity rewritten as an eight-behaviour machine with four guises, posture/audio states and fairness timers
- [x] 43 encounters (32 new) with world consequences: lights, doors, curtains, displaced props, room numbers, CCTV and behaviour changes
- [x] Interactive eight-camera CCTV console with delayed footage, signal loss, static, motion, entity-only figures and contradictions
- [x] Hidden `PsychologicalSystem` with pressure, anchors, unreliable observations, false clocks and marked hallucinations
- [x] Flashlight shader, light/curtain/door/mirror/panel/phone interactions and room anomalies
- [x] Eleven new evidence documents (19 total) tying the caretaker and the tenant together
- [x] Five new ambience beds and six new SFX, including wind, distant steps, crowd whispers and phone interference
- [x] 330 bilingual keys with full EN/BN parity
- [x] QA expanded to 1,532 checks, 0 failures, including chapter graph reachability, effect application, save compatibility and psych/entity/CCTV invariants
- [x] Source-art review of all five new room composites
- [ ] In-game graphical verification: blocked by the container (no display server, Xvfb, GL/EGL or root); documented in TEST_REPORT.md
- [ ] Human listening pass on the new ambience and mix
- [ ] Native-speaker Bengali review of Chapters 4–5

---

## Phase 5 — "Cinematic Immersion" 🟡 (developed, pending human pass)

Branch `phase-5/cinematic-immersion`, cut from the verified Phase 4.5 commit.

- [x] Full local audit on real hardware (branch, uncommitted state, engine, QA, graphical boot)
- [x] Cinematic environment pass — all 21 room plates rebuilt with perspective, aged surfaces, contact shadows and practical light
- [x] Hotspot-aligned prop generation, so interactive objects are the objects you can see
- [x] Multiplicative room lighting: key pool on a real fixture, window spill, emergency spill, edge falloff
- [x] Darkness adaptation, flicker with reduced-flashing compliance, light switches and room light state
- [x] Paranormal catalogue expanded 43 → 75 with varied intensity bands and world consequences
- [x] CCTV presentation rebuilt: signal-driven feed shader, per-camera tint, REC lamp, motion box, dropped-signal card
- [x] Overlay layout defect fixed (CCTV, task sheet and evidence board were laid out at zero size)
- [x] GPU texture leak and shutdown order fixed; graphical runs now exit clean
- [x] Touch input enabled (`pointing/emulate_mouse_from_touch`)
- [x] Regression suite expanded to 1,728 checks; rendered capture harness now waits out chapter cards
- [x] Rendered performance probe added (median 7.03 ms at 1440×810)
- [x] Windows export verified with 4.7.2 templates
- [ ] Human visual and listening pass; final framing, light and mix tuning
- [ ] Door / monitor / entity entrance animation pass
- [ ] Native Bengali review and line-break tuning
- [ ] Android signed build and device matrix
- [ ] Store page, content warning and trailer capture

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

---

## Phase 4.5 — verification status

- [x] Automated ending coverage for every Chapter 3–5 outcome, driven through the real narrative engine
- [x] Chapter 3 → 4 → 5 continuation checks: flags, unlocks, save persistence, evidence, entry routes
- [x] Seeded randomized playthroughs and encounter-fairness invariants
- [x] Audio asset validation (format, peak, clipping, DC, loop seams) — 54/54
- [x] Touch-target and overlay-stacking audit; responsive CCTV grid
- [x] Shutdown cleanup for audio playbacks, fades and the menu background tween
- [x] Windows/Android version metadata aligned to 0.4.0
- [x] CI for QA, audio, boot smoke, rendered screenshots and Windows export
- [x] Screenshots and Windows artifact produced by a successful CI run ([47378985975](https://github.com/elomelo69/Who-Goes-there/actions/runs/47378985975))
- [ ] Human visual/audio review on real hardware
- [ ] Native Bengali review and line-break tuning


---

## Phase 6 — Advanced Interactive Horror Systems ✅ (complete)

Delivered on `phase-6/interactive-horror`:

- [x] Data-driven puzzle engine: 14 puzzles, 8 interactive widget families, seeded generation, per-puzzle clues/hints/failures/rewards
- [x] Puzzle state persisted in save files; every puzzle solvable from its seed (validated across eight seeds in the QA suite)
- [x] Puzzles gate rewards, never story movement — closing a mechanism unsolved still continues the narrative
- [x] Building electrical system: 8 circuits, 32A board, per-room power, emergency lighting, overload trips, spares, entity interference
- [x] Inventory expansion: close-up inspection, rotation, item combining, contextual descriptions, invalid-combination feedback
- [x] Intelligent entity director: telemetry (revisits, darkness, evidence, ignored disturbances, CCTV, duties, observations) feeding seeded behaviour selection
- [x] Resident mimicry: one impostor per run, multiple investigation routes, wrong accusations with recoverable consequences
- [x] Evidence journal rebuilt as an investigation system: categories, pairwise comparison, connections, 6 conclusions, resident profiles
- [x] Caretaker duty expansion: 10 duties, 3 puzzle-backed, interruptions and entity-originated chores
- [x] Five interactive horror sequences with observation and meaningful decisions; no outcome ends a run
- [x] Existing chapters 1–5 wired to the new systems while preserving every route, ending, save field and locale key
- [x] English/Bengali parity maintained (412 keys); hints, reduced flashing and horror intensity apply to the new systems
- [x] 1,832-check headless QA suite, 0 failures; 32 rendered screenshots; Windows export
- [x] Documentation updated across all six project documents

## Phase 7 — The Descent into Madness (complete)

- [x] Narrative continuity audit of Chapters 1–5 (`NARRATIVE_CONTINUITY.md`): mysteries, contradictions, relationships, documents, decisions, entity rules, evidence dependencies
- [x] Chapter 6 **Beneath the Building**: Level B complex, electrical restoration, flood pump, fuel and return-meter records, manifest for an unlisted floor, bricked vent tunnel; 4 endings with outcome flags
- [x] Chapter 7 **The Forgotten Residents**: 3 ¾, eleven flats under one name, caretaker's flat, records office, communal room, the last flat; identity investigation and a recorded call; 4 endings
- [x] Chapter 8 **The Building Is Alive**: endless corridor, returning stair, inverted flat, distorted office, false exit, chamber; controlled transformations that stay navigable; 4 endings, no unlock
- [x] 17 new environments, 150 new narrative nodes, 18 new puzzles (32 total), 6 new sequences (11 total), 55 evidence records and 4 conclusions
- [x] Chapter 5 endings gain `unlocks` and outcome flags; Chapter 6/7 endings hand over to 7/8; entry routes tested end to end
- [x] Save schema v2 with a v1 migration; puzzle/electrical/sequence state still round-trips
- [x] Electrical board extended to 10 circuits (standby generator, emergency lighting) with the default load still exactly at capacity
- [x] English/Bengali parity for all new strings; touch targets, hints, reduced flashing and horror intensity unchanged
- [x] QA expanded to **2,379 checks, 0 failures**; screenshots for every new room, six new puzzle overlays and two new sequences
- [x] All seven project documents updated

**Not started (by design):** Chapters 9–10 and the definitive endings. Phase 7 names the entity's function and the witness relationship but withholds the last two revelations.

---

## Development tooling — Freebuff Game Studio (adopted 2026-12-05)

- [x] FBGS framework vendored from `elomelo69/Freebuff-Game-Studio` (commit `c008841`, MIT) into `.freebuff/` and mirrored to `.agents/skills/` (Windows-safe real directory)
- [x] `project.yaml` configured for Godot 4.7.2 / GDScript / Compatibility, `rigor: minimal`, `qa.level: standard`
- [x] 25 prioritized role skills configured for this project (`design/team-configuration.md`)
- [x] Brownfield adoption audit completed (`docs/adoption-plan-2026-12-05.md`); no blocking gaps at the minimal tier
- [x] QA baseline preserved: 2,379 checks, 0 failures

## Phase R2 — লোককথা anthology ✅ (complete)

Rebranded the project as লোককথা / LOK KOTHA on `phase-reimagined/folk-horror`
without touching `main` or the archived campaign.

- Eight-episode catalogue with one playable episode and seven drafts.
- Episode 01 নিশির ডাক: three rooms, 26 nodes, three endings, a lamp puzzle.
- Narrator controller with queue, priority, ducking, subtitles, replay and
  text-only fallback (no voice assets yet).
- Four independent language tracks and a bilingual folklore glossary.
- Story-import tool, validators, Windows export as `LokKotha.exe`.

## Phase R3 — signature experience ✅ (complete, voice/realism gates open)

Delivered on `phase-reimagined/folk-horror` without altering `main` or the
archived campaign.

- [x] `FolkDirector`: 11 conditional narration rules with priorities,
      cooldowns, once-only lines, flag/puzzle/room triggers and deliberate
      silence; replay and skip by key or touch.
- [x] Narration state saved with the run; independent subtitle and narration
      languages retained.
- [x] Six directional presence cues with stereo placement and localized
      captions for silent play.
- [x] Four deterministic room variants (figure, remembered prop, tint, fog,
      lamp and an extra discoverable object).
- [x] Interactive memory (sepia past plate, three narration lines, clickable
      clue) and a three-round listening trial.
- [x] Seven-state tension ladder with lighting/tint/flicker, reduced-startle
      and reduced-flashing support.
- [x] Storybook page-turn, per-tale read progress, persistent bookmarks,
      hidden commentary page and glossary link.
- [x] 2,849 headless checks, 0 failures.

Still open: recorded Bengali/English voices, Blender/photoreal environment
plates, native-speaker review, human playtesting and a measured 20–35 minute
first play.

## Next milestone — Chapter 1 depth and voices

Record or license narration, replace the procedural plates for the four
courtyard rooms with layered realistic renders, run a native-speaker script
review, and measure a human first-play session before expanding Chapters 2–8.
