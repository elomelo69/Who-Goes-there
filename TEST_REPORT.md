# TEST REPORT — Phases 1–7

**Project:** লোককথা / LOK KOTHA 0.12.0
**Date:** 5 December 2026
**Branch:** `phase-reimagined/folk-horror`
**Engine:** Godot 4.7.2 stable (Windows x86_64), GL Compatibility renderer
**Environment:** local Windows 11 desktop — real GPU (Radeon RX 5500 XT), real display, real audio device
**Commands:**

```bash
godot --headless --path . tests/qa.tscn
godot --path . --rendering-method gl_compatibility tests/capture.tscn -- --out=res://artifacts/screenshots
godot --path . --rendering-method gl_compatibility tests/perf.tscn
python tools/validate_audio.py --root . --out artifacts/qa/audio.json
```

**Result (Phase 8 / Chapter 10, local desktop):** exit code **0** — **2,558 checks, 0 failures**; Chapter 10 ("The Last Watch") added with 32 nodes, 7 definitive endings, 3 new rooms, 3 new evidence entries; audio 54/54; Windows export 250 MB; perf median 6.96 ms.

**Result (Phase 6, historical):** exit code **0** — **1,832 checks, 0 failures**; **32/32 rendered screenshots** captured at 1440×810 on the real GPU; **54/54 audio files** pass the technical validator; Windows export succeeded. No leaked GPU textures, no `RenderingServer` shutdown errors, no ObjectDB warnings in the graphical run.

**Result (Phase 5, historical):** exit code **0** — **1,728 checks, 0 failures**; **25/25 rendered screenshots** captured at 1440×810.

**Result (Phase 4.5, historical):** exit code **0** — **1,709 checks, 0 failures**, plus **54/54 audio files** passing the asset validator and a clean headless boot smoke test. Phase 4's baseline was 1,532 checks.

**Result (Phase 4, historical):** exit code **0** — **1,532 checks, 0 failures**.

The suite is committed at `tests/qa.tscn` / `tests/qa_runner.gd` and can be re-run by anyone with a Godot 4.4 binary. A JSON report is written to `user://qa_output/report.json`.

---


## Phase R3 — signature experience (5 December 2026)

**Result: PASS — 2,849 checks, 0 failures** (`--headless`, exit 0).

New suite: `folk signature systems` (40 checks). It validates the authored
horror/narration/memory data, every presence sound and caption in both
languages, stereo side ranges, deterministic room variants, the tension ladder
(calm → unease → suspicion → escalation → dread), the once-only test-ready
line, deliberate silence, the memory clue flag, all three listening answers,
bookmark persistence through the profile, and director snapshot/restore.

Existing suites were re-run without weakening assertions. The hotspot action
allowlist gained the four new action kinds (`window`, `lantern`, `memory`,
`listen`) and validates that a memory entry and the listening data exist. The
project version assertion was raised from 0.11.0 to 0.12.0 when the version was
bumped. No checks were removed or skipped.

### Graphical checks (real GPU)

- `tests/playthrough.tscn --chapter=folk_01`: exit 0, ended at `shk_wrong`,
  11 nodes, 2 rooms, 28 clicks, 29 steps. This driver always takes the first
  enabled choice; it does not exercise `shk_exposed` or `shk_bargain` in the
  rendered build (those endings are covered by the state-space end-to-end
  suite).
- Full rendered capture: **80 shots, 0 failures** at 1440×810 on a Radeon
  RX 5500 XT, Godot 4.7.2 GL Compatibility.
- Signature shots re-captured after the final contrast/figure fixes:
  `40_variant_courtyard.png`, `41_memory_photo.png`, `42_listen_trial.png`,
  `43_storybook_marks.png`. They show the courtyard figure, the sepia past
  plate and its clue, the left/right listening trial with assist, and the
  storybook with a bookmark and 3/3 endings.
- I visually inspected those four frames. The room art is still flat,
  stylized procedural painting, not realistic 3D or photographic art.

### Performance (measured, same desktop)

`tests/perf.tscn` cycles six rooms for an 8-second sample window:

```
PERF frames=426 mean=7.06ms median=6.97ms p95=7.50ms max=34.93ms (143.5 fps median)
PERF memory_static=55.1MB objects=1879 draw_calls=41
```

The 16.67 ms / 60 fps budget is met at 1440×810. This is one machine, not a
minimum-spec benchmark, and it does not include the new overlay screens (they
are static UI over a paused room).

### Windows export

`builds/windows/LokKotha.exe`, 283 MB, exported with exit 0 after the 0.12.0
version bump. Headless boot smoke test (`--headless --quit`) exited 0.

### Not verified

- No human playtest and no native-speaker Bengali review.
- No voice performance exists; narration is text/subtitles only.
- No Blender/photoreal environment plates; the art gate is open.
- Audio was not listened to on speakers or headphones; captions and cue
  routing were tested, not perceived mix quality.
- Mobile/touch was checked by layout and 44 px assertions, not on a device.
- GitHub Actions run **47496175871** on commit `ea35155`: all three jobs succeeded —
  `QA, audio and boot smoke`, `Rendered screenshots (Xvfb)` and `Windows export`.

---

## What the automated suite actually does

The runner boots the real autoloads and instantiates the real scenes. It does not mock the game.

| Suite | Coverage |
| --- | --- |
| `project_config` | `project.godot` parses; main scene exists; name, resolution, stretch mode, renderer, bus layout, icon; all autoloads present; headless detection |
| `localization` | EN/BN tables load; 330 keys each; no missing/orphan keys; no empty Bengali values; lookup, fallback and language switching; every literal `Loc.t("…")` key in `scripts/` exists |
| `scripts_and_scenes` | Every `.gd` in `scripts/` loads; every `.tscn` loads and instantiates |
| `resource_references` | Regex scan of scripts, scenes and data for `res://` references — all resolve |
| `data_integrity` | Per-node and per-room validation across all five chapters, including chapter 4–5 allowlists and actions |
| `ui_scenes` | Menu, settings, chapter select (five cards), credits, ending hand-offs, pause, phone, journal and inspector; localization; sliders; no unwired visible buttons |
| `inventory_and_state` | Items; flags and counters; sanity clamping; journal de-duplication; choice recording; serialize/deserialize roundtrip |
| `save_load` | Save writes and reads; full state roundtrip; checksum tamper rejection; missing-file rejection; legacy saves without psych/CCTV fields |
| `settings` | Persistence; reload; bus application; clamping; locale validation |
| `audio` | Five buses; Master limiter; every alias resolves; de-duplication; stop_all clears ambience |
| `playthroughs` | Scripted playthroughs of all six prologue endings |
| `chapter_two` / `chapter_two_playthroughs` | Chapter 2 graph, seven entry routes, all three endings |
| `caretaker_systems` | Seeded director, context suppression, cooldowns/history, intensity clamps, entity stages/appearance, environment persistence, duties, evidence links, CCTV logging and save-state survival |
| `chapter_three` / `chapter_three_playthroughs` | 68 nodes, five endings, entry routes, opening clock, duty/evidence gates and all five scripted outcomes |
| `advanced systems` | Psychological pressure clamps, anchors and marked hallucinations; eight entity behaviours; 43-encounter catalogue, captions, cooldowns, weights and consequence coverage; eight CCTV feeds, entity-only detection, delay, signal loss and state persistence; legacy save defaults |
| `chapters 4–5` | 49 + 33 nodes, three + four endings, every entry route, room allowlists, bilingual text, effect types, SFX aliases, reachability from routes and `entity_appear` targets, effect application for every authored node/choice, evidence link integrity, runtime chapter boot and new asset existence |
| `game_scene` | Prologue boot plus live Chapter 3 boot, layered plates, shift HUD, duties/CCTV/evidence overlays and entity presence |
| `navigation` | Every room reachable from a chapter start through exits, hotspot doors and narrative room bindings; all twenty-one rooms navigable |

## Phase 4.5 additions

| Suite | Coverage |
| --- | --- |
| `chapter outcomes (e2e)` | All five Chapter 3 endings, all three Chapter 4 endings and all four Chapter 5 endings reached by a state-space walker driving the real `Narrative` engine through hotspots, hubs, choices and effect gates. Chapter 3 walks start from a completed duty sheet; Chapter 5 walks start from a real Chapter 4 hand-off. |
| `continuation 3 -> 4 -> 5` | Real ending walks that then check the outcome flag, chapter unlock, save write/load, evidence survival, entry-route selection and chapter-5 boot for every Chapter 3 and Chapter 4 ending. |
| `seeded playthroughs` | Eight seeded randomized runs across Chapters 3–5; each must reach an ending, keep encounters inside their interval and cooldowns, never place an encounter in dialogue and never fall through the sanity floor. |
| `paranormal fairness` | Encounters trigger, respect a minimum gap and per-encounter cooldown, stay out of dialogue, are not offered at the sanity floor, and every sighting withdraws on its behaviour timer. |
| `audio assets` | Every WAV resolves, aliases resolve to real files, ambience loops and buses are wired. |
| `export metadata` | Windows file/product version `0.5.0.0`; Android `version/name=0.5.0`, `version/code=5`; preset names and paths unchanged. |
| `input and accessibility` | Every visible button and slider in menu, settings, chapter select, pause, ending, CCTV and evidence overlays is at least 44 px tall; overlays have a full-screen blocking backdrop; FX/interface/overlay/router layers stack in that order. |

The walker now starts each chapter from a real hand-off and orders choices toward profile-changing leads. This exposed and fixed two harness defects: seeds were shared between walks (one walk could mutate the next one's starting state), and Chapter 3's report endings cannot be reached without the CCTV anomaly duty, so those walks start from a completed shift.

## Defects found and fixed in Phase 4.5

- **17 Chapter 2/3 choices pointed at an empty destination.** They printed `Narrative: dead end` and did nothing when clicked. Empty destinations are now a deliberate close/look-away: `Narrative` emits `conversation_closed`, and `GameController` returns to the room cleanly.
- **Encounter flooding at high intensity.** `HorrorDirector.simulate()` could emit several encounters in one call and reset the interval to the minimum floor. It now emits at most one encounter per call and never shortens the gap below `max(11 s × 0.7, interval / frequency_scale)`.
- **CCTV camera row overflowed at narrow widths.** The row is now a `GridContainer` (8 columns at 1180 px and above, 4 below), and camera buttons, HUD buttons, settings sliders/toggles and evidence links meet 44 px touch targets.
- **Audio playbacks and tweens survived shutdown.** `AudioManager.shutdown()` stops every player, clears streams, kills fades and empties caches; it runs before QA/smoke exit and on `NOTIFICATION_WM_CLOSE_REQUEST`. The main menu's looping background tween is killed in `_exit_tree`.

## Audio validation

`tools/validate_audio.py` parses every WAV directly (stdlib `wave`), checking 44.1 kHz / 16-bit / mono-or-stereo, silence, peak, clipping, DC offset and loop seams. Result: **54 files, 0 failures**; all 44.1 kHz stereo PCM16; highest peak **0.850**; no clipped samples; loop points respect the importer's `loop_mode` and typical frame-to-frame motion.

## CI verification (actual run)

Workflow `CI` ran on push to `phase-4.5/verification`: **run [47378985975](https://github.com/elomelo69/Who-Goes-there/actions/runs/47378985975)**, all three jobs completed **success**.

| Job | Result | Artifact |
| --- | --- | --- |
| QA, audio and boot smoke | success | `qa-results` (30,323 bytes: JSON report + import/QA/audio/smoke logs) |
| Rendered screenshots (Xvfb) | success | `screenshots` (7,780,589 bytes; harness exits non-zero on a blank or undersized framebuffer) |
| Windows export | success | `windows-build` (169,327,368 bytes) |

The screenshot harness verified each of the 13 captures at 1600×900 with non-blank pixels before exiting 0. The images themselves were not downloaded or visually reviewed from this environment; they are in the run's `screenshots` artifact. The Windows artifact is the exported `.exe` plus its zip; it was not launched here (no Windows host).

## Known limitation

The QA harness still reports two `Tween` objects at exit. They never appear in `SceneTree.get_processed_tweens()` and hold no resources or audio playbacks; the game's own boot/quit smoke test exits clean. This is harness residue from instancing every UI scene in one process, not a gameplay leak, and is recorded rather than suppressed.

### `data_integrity` detail

- 310 nodes across five chapters: valid types, text present, every `next` and choice destination resolves (empty destinations are treated as deliberate "leave/close" choices), every choice has text.
- Chapter 2 validates `clock` fields, ending unlocks and seven ordered entry routes with a default.
- Chapter 3 validates five unique ending ids, its entry routes, every required duty has a source effect, `entity_withdraw` resolves, and locked report/evidence choices remain visible.
- Chapters 4–5 validate 49 and 33 nodes, three and four endings, all entry routes, the full room allowlist (including lobby), bilingual text on every node, every effect type against the engine's supported list, every SFX alias, and reachability from the start node, every entry route and every `entity_appear` destination.
- Conditions recursively validated: unknown keys, unknown item references, malformed flag conditions, plus `task_done`, `evidence`, `evidence_count`, `entity_stage`, `intensity_above`, `cctv_logged` and the `all`/`any`/`not` combinators.
- Effects validated: unknown types, missing keys, unknown items/rooms/audio aliases, incomplete journal and ending effects, plus `task`, `evidence`, `cctv_log`, `environment`, `entity_stage`, `entity_withdraw`, `entity_appear`, `behavior`, `psych`, `psych_anchor` and `intensity`.
- Rooms: name keys, background/ambience files, layered-plate files, hotspot id uniqueness, normalized rectangles, labels, action types (`inspect`, `go`, `phone`, `cctv`, `tasks`, `evidence`, `light`, `curtain`, `door`, `mirror`, `panel`, `call`, `use`, `flashlight`), targets and exits.
- Evidence: every related-document link resolves; all nineteen entries have bilingual title and body.
- Chapters: title keys, chapter files, entry-route targets and start rooms.

---

## Confirmed defects found and fixed during this phase

1. **Chapter 4–5 generator produced unreachable sighting nodes.** Validator reported 47 problems; navigation edges and entry-route awareness were added, then two missing archive nodes (`photos`, `drawer`) were authored and wired. Both chapters now validate and QA proves full reachability.
2. **New hotspot actions were rejected by QA and unknown to the controller.** The controller already supported lights, curtains, doors, mirrors, panels and calls; QA's allowed-action list was stale. The suite now checks the real set.
3. **Room allowlists omitted the lobby**, while Chapter 4–5 story nodes return there. `lobby` was added to both chapters before the validator could trap the player.
4. **Alpha was stripped from the new room layers.** `write()` saved mid/fore plates as RGB, painting the whole foreground black in-game. The generator now preserves RGBA, and the composites were re-reviewed.
5. **Four encounter sound aliases were missing** (`whisper_1`, `knock_three`, `wind_loop`, plus the later aliases), so those events were silent. Aliases now resolve to real files.
6. **Wrong wind path** in the caretaker ambience (`sfx/wind_loop.wav` instead of `ambience/wind_loop.wav`), caught by the resource scan.
7. **Camera 8 pointed at a non-existent still.** It now uses the generated pre-seal 4A feed.
8. **Variant inference compile error** in `EntityController.advance_behavior()` (`var next :=` on an untyped array element). Fixed with an explicit `String` type.
9. **Chapter 4–5 effects were not implemented.** `psych`, `behavior` and `entity_appear` were authored in the new chapters but absent from `Narrative.apply_effects`. All three are now applied, and QA runs every authored effect.
10. **Ending chain stopped at Chapter 3.** `_next_chapter` now maps 3→4 and 4→5.
11. **UI test assumed three chapters.** Chapter select now asserts five playable cards and unlocks all five for the test.
12. **Legacy save compatibility** was untested for the new fields; a save without `psych_state`, `cctv_state` or `flashlight_on` now loads with defaults.

Earlier phases' fixes (phone stages, SFX de-duplication, settings label keys, boot input, dialogue tween leaks, breathing path, bedroom re-entry, clock validation, chapter 2 route lookup, cross-chapter hotspot roots, room BFS seeds) remain covered by the suite.

---

## Engine output during the passing run

```
QA SUMMARY: 1532 checks, 0 failures
```

- No `SCRIPT ERROR`, no parse errors, no failed scene/resource loads.
- One intentional `Loc: missing key '__qa_missing__'` warning, produced by the fallback test itself.
- Two intentional `SaveManager` warnings from the tamper and missing-file tests.
- `WARNING: ObjectDB instances leaked at exit` and a small `resources still in use at exit` count occur only during process shutdown, from cached theme/UI resources. No runtime leak was observed during play. This is cosmetic for headless CI but should be re-checked with `--verbose` before release.

---

## Cloud graphical testing — blocked, with the precise reason

The request asked for real rendered screenshots and visible-layout checks. This container cannot provide them:

```text
$ godot --path . --rendering-driver opengl3 --quit
ERROR: Can't create the Wayland display server.
ERROR: Unable to create DisplayServer, all display drivers failed.
```

- `DISPLAY` is unset; there is no X server, Xvfb, `xvfb-run`, Weston or other compositor.
- There is no usable GL/EGL/DRI stack in the image, and no audio device.
- The sandbox runs as a non-root uid with `no_new_privs`; `sudo` is refused, so Xvfb and Mesa cannot be installed.
- `--headless` uses Godot's dummy display/renderer; capturing a viewport there would produce a blank frame, not a screenshot, and reporting it as one would be false.

What was done instead: the five new rooms' `back`/`mid`/`fore` layers and the new CCTV stills were composited and inspected as source images, which caught the alpha bug above. Scene framing, lighting, typography, transitions and shader intensity in the running game remain **unverified**.

---

## What was NOT tested

- **In-game visual rendering.** See the blocker above. No honest screenshot exists.
- **Audio mix.** Assets import and every alias resolves, but nothing was listened to. The new beds (`archive_hum`, `laundry_hum`, `flat_hum`, `room_4a_memory`, `ventilation`) and SFX (`wind_gust`, `distant_footsteps`, `whisper_crowd`, `phone_interference`) have never been auditioned.
- **Feel and pacing.** Whether Chapters 4–5 are frightening, whether the expanded event pool feels varied rather than noisy, and whether psychological distortion is legible but not unfair are human judgements.
- **Human playthroughs and touch.** The suite drives code paths directly, not a mouse or finger. No human has played Chapters 4–5 end to end.
- **Windows and Android exports.** No templates or signing keystore were available; no binary was produced.
- **Bengali review.** Key parity is verified; translation quality and line breaking are not.
- **Long-session stability.** The suite runs for seconds; multi-hour play and repeated save/load were not profiled.

`LOCAL_TESTING_GUIDE.md` lists the manual checks that close these gaps.

---

## Reproducing

```bash
# 1. Import once (creates the .godot cache; all .import files are committed)
godot --headless --path . --editor --quit

# 2. Run the suite
godot --headless --path . tests/qa.tscn
echo $?      # expect 0; QA SUMMARY: 1532 checks, 0 failures

# 3. Read the machine-readable report
cat ~/.local/share/godot/app_userdata/"WHO GOES THERE"/qa_output/report.json
```

The runner backs up and restores `slot_1.json`, `autosave.json` and `profile.json`, and restores every setting it changes.

---

## Phase 5 — local desktop run (4 December 2026)

| Check | Command | Result |
| --- | --- | --- |
| Regression suite | `godot --headless --path . tests/qa.tscn` | **1,728 checks, 0 failures**, exit 0 |
| Rendered capture | `godot --path . --rendering-method gl_compatibility tests/capture.tscn` | **25 shots, 0 failures**, exit 0 |
| Shutdown cleanliness | same run, stderr inspected | no leaked GPU textures, no `RenderingServer` null errors |
| Performance | `godot --path . --rendering-method gl_compatibility tests/perf.tscn` | median **7.03 ms**, p95 **7.54 ms**, exit 0 |
| Audio assets | `python tools/validate_audio.py` | **54/54**, highest peak 0.850, exit 0 |
| Windows export | `godot --headless --path . --export-release "Windows Desktop" …` | succeeded, exit 0 |

**New checks added in Phase 5 (19):** shader compilation for the light, feed and room shaders; light-pass wiring (`_place_lights`, exposure adaptation, reduced-flashing, multiplicative material); cursor release; no runtime-built theme textures; every room plate present at 1600×900 or better and not a flat fill; every layered room has a back/mid/fore stack with a transparent foreground; encounter bands ordered, sanity never positive, Bengali captions present and long enough; intensity-band and consequence-type spread; CCTV feed shader, dropped-signal card and motion box wiring.

**Changed expectations, stated openly:** the encounter-count assertion moved from `== 43` to `== 75` because the catalogue was deliberately expanded (a `>= 70` floor check was added alongside it), and the "at least 40 encounters" check became "at least 70". No other assertion was relaxed or removed.

**What was not tested:** audio was never listened to; no human reviewed the screenshots; Android was not built or run on a device; pointer interaction was exercised through the capture harness and the QA suite, not by hand at several resolutions.


---

## Phase 6 additions

### New suites and checks

| Suite | Checks | What it proves |
| --- | --- | --- |
| `phase6 systems` | 104 | puzzle catalogue, solvability across eight seeds, seeded reproducibility, wrong-answer handling, hints, reward wiring, save/load of puzzle state, movement never gated |
| ↳ electrical | (above) | capacity arithmetic, default load fits, overload trip and recovery, required-circuit balance, anomaly text, entity disturbance, spare consumption |
| ↳ mimicry | (above) | impostor is a real resident, seeded and varied selection, suspicion counting, refusal below the evidence threshold, correct verdict, wrong verdict, revision |
| ↳ conclusions | (above) | six conclusions with two real records each, uncollected records refused, link unlocks a conclusion once, unrelated pairs are a dead end |
| ↳ sequences | (above) | five sequences, each with a real decision and complete outcome table, advance/decision flow, advance cannot skip a decision, no outcome can end a run |
| ↳ entity | (above) | telemetry counters, normalised pressure, deterministic behaviour choice in a seed, behaviour applies |
| ↳ duties | (above) | 10 duties, 5 required, 2 puzzle-backed and pointing at real puzzles |
| ↳ overlays | (above) | puzzle overlays for keypad/observe/breaker and the sequence overlay instantiate, meet 44 px targets and block pointer input |
| ↳ localisation | (above) | every `puzzle.*`, `evidence.*`, `mimic.*` and `sequence.*` key exists in Bengali |
| `caretaker_systems` | updated | task count 10, evidence count 44 (deliberate expansion, previously 7 and 19) |
| `localization` | updated | 412 keys in both locales, no empty values |
| `chapters 4-5` | fixed | `plan_note` link now resolves to an evidence record |
| `input and accessibility` | fixed | every interactive control in the new overlays is at least 44 px |

### Rendered capture (real GPU, 1440×810)

`CAPTURE SUMMARY: 32 shots, 0 failures` — Phase 5's 25 shots plus:

- `24_puzzle_01_p_lock_kitchen` — keypad and clue frame
- `24_puzzle_02_p_breaker_balance` — eight breakers, live load meter, 30A of 32A
- `24_puzzle_03_p_mirror_observe` — normalized-region observation over the bathroom plate
- `24_puzzle_04_p_doc_match` — document pairing
- `25_sequence_narration`, `26_sequence_observe`, `27_sequence_decision` — the mirror sequence's three beats

### Performance

`PERF frames=426 mean=7.06ms median=6.93ms p95=7.55ms max=35.31ms (144.3 fps median)` — compared with Phase 5's median of 7.03 ms, inside noise. No orphaned nodes reported after the new overlays close.

### Limitations

- Puzzles are validated headlessly and through the overlays' construction, not through a scripted human click-through of every widget; the capture harness drives the sequence overlay only as far as its decision step.
- Bengali puzzle text is authored and parity-checked but was not proofread by a native speaker in this phase.
- The building's power state is per-circuit, not per-lamp; individual fixtures share their room's circuit.

---

# Phase 7 — The Descent into Madness

## What was added to the suite

| Suite | Checks added |
| --- | --- |
| `chapters 6-8` | Registration, start nodes/rooms, four entry routes each, ≥40 nodes per chapter, bilingual text, allowed-room enforcement, destination resolution, supported effects, ending set, ending→chapter unlocks (and Chapter 8 unlocking nothing), full reachability from every root |
| `continuation 5 -> 6 -> 7 -> 8` | All four Chapter 5 endings walked, outcome flag + `chapter_6` unlock + entry route; Chapter 6 walked to `ch6_records` and into Chapter 7's route; save/load mid-chain; Chapter 7 walked to `ch7_exposed` and into Chapter 8's route; Chapter 8 walked to `ch8_witness` |
| `save_load` (extended) | Version 1 envelope written by hand, loaded, and checked for migrated `sequence_state` / `electrical_state` |
| `phase6 systems` (extended) | Puzzle count 32, sequence count 11, circuit count 10, generator off / emergency lighting on by default, default load exactly at board capacity, conclusion count 10 |
| `data_integrity` (extended) | Chapter 6–8 node files added to hotspot resolution; all 38 rooms, their exits, ambiences and hotspot actions validated |
| `ui_scenes` (extended) | All eight chapters unlocked, eight playable cards, no chapter rendered unavailable |

No assertion was weakened to reach zero failures. Where a Phase 6 count changed (evidence 44 → 99, puzzles 14 → 32, sequences 5 → 11, circuits 8 → 10, conclusions 6 → 10), the expected value was raised to the new authored total and the underlying data is the reason.

## Screenshots (new in Phase 7)

- `10_room_13_basement_plant_stair` … `10_room_29_anomaly_chamber` — all 17 new environments
- `24_puzzle_05_p_underground_power`, `24_puzzle_06_p_flood_pump`, `24_puzzle_07_p_tenancy_pairs`, `24_puzzle_08_p_drawings`, `24_puzzle_09_p_child_dial`, `24_puzzle_10_p_core_sigil`
- `28_sequence_seven_narration`, `29_sequence_seven_observe`, `30_sequence_seven_decision` — Amira's flat
- `31_ending_morning`, `32_ending_ch8_witness`
- Chapter plates for `chapter_6`, `chapter_7`, `chapter_8` (`06_chapter_chapter_6`, `07_chapter_chapter_7`, `08_chapter_chapter_8`)

## Performance

`PERF frames=426 mean=7.06ms median=7.00ms p95=7.50ms max=35.36ms (142.9 fps median)` on a Radeon RX 5500 XT at 1440×810. Phase 6 measured 6.93 ms; the difference is inside run-to-run noise and the new rooms are single-plate scenes like the old ones. No orphaned nodes or leaked tweens were reported after the new overlays closed.

## Export

`godot --headless --path . --export-release "Windows Desktop" builds/windows/WhoGoesThere.exe` — exit 0, 248,678,000 bytes, version metadata 0.7.0.

## CI verification

GitHub Actions run **47466880600** on `phase-7/descent-into-madness` at commit `ca5dc75` completed with **success**: all three jobs passed — `QA, audio and boot smoke`, `Rendered screenshots (Xvfb)` and `Windows export`. The workflow uploads the QA report, the audio validation JSON and the rendered screenshots as artifacts.

## Limitations (Phase 7)

- Chapter 8's architectural transformations are authored states and are walked by the QA search, but no human playtester has played a full 60–120 minute session; the playtime target is an estimate from node count and room traversal, not a measured session.
- Six new puzzle overlays were rendered and their wiring validated; the other twelve were validated structurally and through `PuzzleEngine.self_test` across eight seeds, not clicked through widget by widget.
- Bengali text for 150 nodes, 55 evidence records and all puzzle copy was authored and parity-checked; it has not been proofread by a native speaker.
- The new rooms reuse the generated ambience library with per-room mixes; no new audio was synthesised or played through the capture harness.
- Chapters 9–10, the definitive endings and the origin of the building are intentionally absent.

---

# Phase R2 — লোককথা (0.10.0)

**Branch:** `phase-reimagined/folk-horror` · **Commit:** see `git log -1`
**Engine:** Godot 4.7.2 stable, GL Compatibility.

## Headless suite

`godot --headless --path . tests/qa.tscn` → **2,687 checks, 0 failures**
(previous baseline 2,558). New coverage: episode catalogue and draft honesty,
episode chapter/room/ending wiring, bilingual prose and narration lines,
ending entrances, narrator text fallback/skip/cancel, narration bus, voice
coverage reporting `0` voiced lines, puzzle wiring, and story-language
independence from the interface language.

## Graphical checks

- `tests/playthrough.tscn -- --chapter=episode_01` reaches `ep1_answer` with
  real viewport clicks (50 clicks / 51 steps), 20 narrative nodes and 2 rooms
  visited on this route.
- `tests/capture.tscn` → 69 screenshots, 0 failures, including
  `10_room_30..32` (the three new plates) and `13_episode_narration`.
- Full 11-chapter graphical run: 7 chapters reach an ending (prologue,
  chapter_2, chapter_3, chapter_7, chapter_9, chapter_10, episode_01);
  chapters 4, 5, 6 and 8 exhaust the 500-step budget on their overlay puzzles.
  Chapter 4 was re-run from a clean worktree at commit `4550e4c` and fails
  identically there, so these four are a pre-existing limit of the automated
  driver (it cannot solve `pairs`/`order`/sequence overlays), not an R2
  regression. The underlying puzzles are covered by the headless suite.

## Not tested

- No human playtesting.
- No audio playback verification for narration (there is no narration audio).
- GitHub Actions has not been observed running for this branch.

---

# Phase R3 — first public-domain collection (0.11.0)

- Headless suite: see the delivery report; the new suite covers eight catalogue
  entries, source/rights metadata, author credits, draft structure, Chapter 1
  graph, endings and entrances, narration-effect resolution, unvoiced status,
  the signs puzzle, and preservation of the archived campaign.
- Graphical: `--chapter=folk_01` reaches an ending through real clicks.
- Screenshots: collection screen, four new plates, cover art and a narration
  frame are captured into `artifacts/screenshots/`.
- Not tested: human playtesting; the automated driver takes the first enabled
  choice at the confrontation, so its run reaches `shk_wrong` rather than the
  gated `shk_exposed` route.
