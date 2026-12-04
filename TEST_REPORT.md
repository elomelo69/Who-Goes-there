# TEST REPORT — Phases 1–3

**Project:** WHO GOES THERE? 0.3.0
**Date:** 4 December 2026
**Branch:** `phase-3/night-shift`
**Engine:** Godot 4.4.1 stable (official Linux build), GL Compatibility renderer
**Environment:** headless Linux container, no display, no audio device
**Command:**

```bash
godot --headless --path . tests/qa.tscn
```

**Result:** exit code **0** — **1,290 checks, 0 failures**.

The suite is committed at `tests/qa.tscn` / `tests/qa_runner.gd` and can be re-run by anyone with a Godot 4.4 binary. A JSON report is written to `user://qa_output/report.json`.

---

## What the automated suite actually does

The runner boots the real autoloads and instantiates the real scenes. It does not mock the game.

| Suite | Checks | Coverage |
| --- | ---: | --- |
| `project_config` | 24 | `project.godot` parses; main scene exists; name, resolution, stretch mode, renderer, bus layout, icon; all thirteen autoloads present; headless detection |
| `localization` | 13 | EN/BN tables load; 267 keys each; no missing/orphan keys; no empty Bengali values; lookup, fallback and language switching; every literal `Loc.t("…")` key in `scripts/` exists in the tables |
| `scripts_and_scenes` | 60 | Every `.gd` in `scripts/` loads (syntax + static analysis); every `.tscn` loads and instantiates |
| `resource_references` | 2 | Regex scan of scripts, scenes and data for `res://` references (art, audio, fonts, scenes, shaders, JSON) — all resolve |
| `data_integrity` | 680 | Per-node and per-room validation across all three chapters, described below |
| `ui_scenes` | 48 | Menu, settings, chapter select, credits, both ending hand-offs, pause, phone, journal and inspector instantiate and behave; 267-key localization; seven sliders; three playable chapter cards; no unwired visible buttons |
| `inventory_and_state` | 20 | Items; flags and counters; sanity clamping and tiers; journal de-duplication; choice recording; serialize/deserialize roundtrip |
| `save_load` | 14 | Save writes and reads; full state roundtrip; summary; checksum tamper rejection; missing-file rejection |
| `settings` | 10 | Persistence; reload; bus application; clamping; locale validation |
| `audio` | 12 | Five buses; Master limiter; every alias resolves; de-duplication; stop_all clears ambience |
| `playthroughs` | 21 | Scripted playthroughs of all six prologue endings |
| `chapter_two` | 202 | Chapter 2 graph, edges, conditions/effects, endings, rooms, seven entry routes and full reachability |
| `chapter_two_playthroughs` | 32 | All seven entry routes; cassette and plan; tape playback; clock; all three Chapter 2 endings |
| `caretaker_systems` | 60 | Seeded director, context suppression, interval/cooldown/history, intensity clamps, entity stages and appearance, environment persistence, duties, evidence links, CCTV logging and save-state survival |
| `chapter_three` | 33 | 68 nodes, five endings, edge resolution, required-duty sources, all entry routes, opening clock, duty/evidence gates, 4A room binding |
| `chapter_three_playthroughs` | 17 | Scripted Daybreak, Truth, Mimic, Sealed and Resignation endings |
| `game_scene` | 40 | Prologue boot plus live Chapter 3 boot, layered plates, shift HUD, duties/CCTV/evidence overlays and entity presence |
| `navigation` | 2 | Every room reachable from a chapter start through exits, hotspot doors and narrative room bindings; all sixteen rooms navigable |

### `data_integrity` detail

- 74 prologue, 86 Chapter 2 and 68 Chapter 3 nodes: valid types, text present, every `next` and choice destination resolves (empty destinations are treated as deliberate "leave/close" choices), every choice has text.
- Chapter 2 additionally validates `clock` fields, ending unlocks, seven ordered entry routes with a default, and reachability from every route, room event and hotspot.
- Chapter 3 validates five unique ending ids, its three entry routes, every required duty has a source effect, `entity_withdraw` resolves, and locked report/evidence choices remain visible.
- Conditions recursively validated: unknown keys, unknown item references, malformed flag conditions, plus `task_done`, `evidence`, `evidence_count`, `entity_stage`, `intensity_above` and `cctv_logged`.
- Effects validated: unknown types, missing keys, unknown items/rooms/audio aliases, incomplete journal and ending effects, plus `task`, `evidence`, `cctv_log`, `environment`, `entity_stage`, `entity_withdraw` and `intensity`.
- Six endings: unique ids, title, epilogue, and every unlocked chapter exists in the registry.
- Graph reachability: BFS from the start node, every hotspot inspection node, every room entry event, every phone stage entry/exit and the sanity-triggered dissolution node. **Every prologue node is reachable; every root resolves.** Chapter 2 has its own equivalent BFS in `chapter_two`.
- Rooms: name keys, background and ambience files, layered-plate files, hotspot id uniqueness, label keys, normalized rectangles inside 0–1, action types including `cctv`/`tasks`/`evidence`, action targets (node/room/phone stage), exit targets.
- Items: localized names/descriptions and icon files.
- Phone: message arrays, stage/node targets, exit nodes.
- Chapters: title keys and chapter file existence where declared.

---

## Confirmed defects found and fixed during QA

These were found by running the suite and by reading engine warnings, then fixed and re-tested. None are open.

1. **Phone overlay never received its stage table.** `GameController` configured only the opening stage, so choosing a reply that switched stages silently did nothing. The controller now calls `attach_stages()` with the full stage map; QA asserts all three stages arrive.
2. **Sound-effect de-duplication was not testable/robust.** The first assertion counted any playing player, which is unreliable under the dummy audio driver. The test now verifies that only one pooled player holds the de-duplicated stream, and that retriggering works after the 45 ms window.
3. **Missing localization keys for settings sliders.** The settings screen built label keys as `settings.master_volume`, but the tables use `settings.master`. Six warnings appeared at runtime. A key map now maps each setting to its real label key, and QA fails if any slider label is unresolved or any literal `Loc.t` key is absent.
4. **Boot screen could not be skipped by clicking.** Full-rect children (background, glow, centre column, labels, CRT) accepted mouse input, so the root never received the click. Children now ignore the mouse and the skip handler runs on unhandled input, so click and `Enter`/`Space` both work.
5. **Dialogue panel accumulated connections and tweens.** Every new node added another one-shot `typing_finished` connection and started another looping arrow tween. The hook is now connected once and the arrow tween is killed and restarted per view; QA guards the connection count.
6. **Wrong breathing asset path** in the item inspector (`sfx/breathing.wav` instead of `ambience/breathing.wav`), which silently failed to play.
7. **Bedroom re-entry event fired on every return.** `bedroom_reenter` is now a one-time event.
8. **Phone stage switches could leave reveal tweens alive.** Stage population now kills in-flight reveal tweens before rebuilding rows.
9. **Chapter 2 entry routes were read from the wrong object.** They were registered in `chapters.json`, but `start_chapter` only looked inside the chapter file, so all seven routes silently fell through to the landing intro. The engine now checks the chapter file first and falls back to the registry; QA drives every route.
10. **Cross-chapter hotspot validation used only the prologue graph**, flagging every Chapter 2 inspect node as missing. Roots now resolve against all chapters with a file.
11. **Room navigation was seeded only from the bedroom**, so the five new rooms could never be reached. BFS now starts from every registered chapter's `start_room`.
12. **Narrative validation false positives** in the original QA draft (intentional empty `next` values, empty "leave" choice targets, the sanity-only dissolution root) were corrected in the validator rather than by changing the story data.

Earlier, during initial compilation, these were also fixed before any test could run: Variant-inferred `var` declarations, `has_node` colliding with `Node.has_node`, a member/function name clash in the main menu, a missing item-selection handler, and an untyped `Array.pick()` call.

---

## Engine output during the passing run

```
QA SUMMARY: 1290 checks, 0 failures
```

- No `SCRIPT ERROR`, no parse errors, no failed scene/resource loads.
- One intentional `Loc: missing key '__qa_missing__'` warning, produced by the fallback test itself.
- Two intentional `SaveManager` warnings from the tamper and missing-file tests.
- `WARNING: ObjectDB instances leaked at exit` and `4 resources still in use at exit` occur only during process shutdown, from cached theme/UI resources. The game scene and all test scenes are freed before exit; no runtime leak was observed during play. This is cosmetic for headless CI but should be re-checked with `--verbose` before release.

The project's main scene also smoke-runs headlessly (`--quit-after 180`) with exit code 0 and no script errors.

---

## What was NOT tested

These are real gaps, not passes:

- **Visual rendering.** All automated work is headless. Room framing, typography, shader intensity, cursor art, responsive layout, transitions and the ending screen have **not** been looked at in a running window. The five caretaker rooms, their parallax layers, the entity silhouette and the four CCTV stills are generated but have not been seen in-game; only the source plates were inspected as images.
- **Audio mix.** Assets import and the audio graph is verified, but nothing was listened to. The five caretaker cues (`night_lobby`, `cctv_hum`, `entity_breath`, `task_chime`, `camera_switch`) have never been auditioned; balance, loop seams, crossfade smoothness and limiter behaviour need human ears.
- **Feel and pacing.** Whether any chapter is frightening, whether duties become tedious, whether the director's pacing feels deliberate rather than random, whether typewriter speed is right — untested.
- **Manual interaction.** No human has clicked through the game. The suite drives code paths directly, not a mouse; the Chapter 3 overlays were opened by direct calls, not by clicking their HUD buttons.
- **Windows and Android exports.** No export templates or signing keystore were available; no binary was produced and no device was tested. Touch layout is implemented but unverified on hardware.
- **Bengali review.** Key parity and rendering fallback are verified; translation quality and line breaking have not been reviewed by a native speaker.
- **Long-session stability.** The suite runs for seconds. Multi-hour play, repeated save/load cycles on device, and memory growth were not profiled.

`LOCAL_TESTING_GUIDE.md` lists the exact manual checks that close these gaps.

---

## Reproducing

```bash
# 1. Import once (creates the .godot cache; all .import files are committed)
godot --headless --path . --editor --quit

# 2. Run the suite
godot --headless --path . tests/qa.tscn
echo $?      # expect 0; QA SUMMARY: 1290 checks, 0 failures

# 3. Read the machine-readable report
cat ~/.local/share/godot/app_userdata/"WHO GOES THERE"/qa_output/report.json
```

The runner backs up and restores `slot_1.json`, `autosave.json` and `profile.json`, and restores every setting it changes.
