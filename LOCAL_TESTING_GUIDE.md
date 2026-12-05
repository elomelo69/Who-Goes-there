# LOCAL TESTING GUIDE

Everything below is done on your own machine. The project has no install script, no package manager and no network dependency.

---

## 1. Get the project

```bash
git clone https://github.com/elomelo69/Who-Goes-there.git
cd Who-Goes-there
git checkout phase-3/night-shift
```

`main` is intentionally untouched by the development phases. The current branch is `phase-3/night-shift`, built directly on the completed Phase 2 branch.

---

## 2. Install Godot

Download **Godot 4.7.x Standard** (not .NET) from <https://godotengine.org/download>.

- Windows: unzip and run `Godot_v4.7.2-stable_win64.exe`.
- Linux: unzip and run the binary.
- macOS is not a target but the project runs there for testing.

No addons are required.

---

## 3. First import

1. Launch Godot.
2. In the Project Manager, choose **Import**.
3. Select the cloned folder's `project.godot`.
4. Click **Import & Edit**.

Godot generates the `.godot/` cache and imports the WAV/PNG/font files. The committed `.import` files mean the import settings are already correct. The first import takes a few seconds.

If you prefer the command line:

```bash
godot --headless --path . --editor --quit
```

---

## 4. Play

Press **F5**. The flow is:

```
Boot card (3 s, click or Enter to skip)
  → Main Menu
      → New Game → Prologue
      → Continue (enabled only when a save exists)
      → Chapter Selection (all three chapters playable)
      → Settings / Credits
```

A full prologue route is 15–25 minutes; Night Shift is roughly 15–25 minutes depending on how much of the building you inspect. You can reach a prologue ending quickly by going straight to the front door via the corridor, but the intended experience is to explore first. Chapter 3 opens after any Chapter 2 ending.

---

## 5. Controls

| Action | Input |
| --- | --- |
| Inspect / interact | Left click or tap |
| Advance dialogue | Left click, `Enter`, `Space`, or tap |
| Skip typewriter | One click/tap while text is typing |
| Choose | Click/tap a choice |
| Journal | `J` or the top-right Journal button (prologue/Chapter 2) |
| Duties / CCTV / Evidence | Top-right buttons in Night Shift |
| Log a CCTV anomaly | Open CCTV and use **Log anomaly** on the compromised feed |
| Pause | `Esc` or the top-right Menu button |
| Toggle fullscreen | Settings → Display |

Locked choices stay visible and explain what they need. Disabled menu entries explain themselves too.

---

## 6. Automated tests (run this first)

```bash
godot --headless --path . tests/qa.tscn
echo $?        # 0 = pass
```

Expected: `QA SUMMARY: 1290 checks, 0 failures`.

The runner exercises the real autoloads and scenes, including scripted playthroughs of all fourteen endings, all seven Chapter 2 entry routes and all three caretaker entry routes, duty/evidence gates, the seeded director, entities, environment state, CCTV logging, a live Chapter 3 scene boot and all sixteen rooms. It temporarily edits saves/settings and restores them before exiting. If you see a failure, the detail string names the exact node, room, asset or key.

To inspect the machine-readable report:

- Windows: `%APPDATA%\Godot\app_userdata\WHO GOES THERE\qa_output\report.json`
- Linux: `~/.local/share/godot/app_userdata/WHO GOES THERE/qa_output/report.json`
- macOS: `~/Library/Application Support/Godot/app_userdata/WHO GOES THERE/qa_output/report.json`

---

## 7. Manual playtest checklist

The automated suite cannot judge presentation or feel. Please check these by hand.

### Visual

- [ ] Boot card is readable and skippable by click and by `Enter`.
- [ ] Main menu: title, clock at 03:13, fog drift, flicker, numbered entries, save hint; Continue is disabled on a clean profile.
- [ ] Every button has a clear hover and pressed state; the custom cursor is visible and changes over interactive elements.
- [ ] The title does not clip at 1920×1080, 1600×900, 1280×720 and a narrow window (<1000 px).
- [ ] All eleven room plates read clearly; nothing important sits outside the frame.
- [ ] Chapter 2 entry scene matches the prologue ending you just played.
- [ ] The HUD clock reads 03:33 at the landing and 04:00 at the ledger.
- [ ] Hotspots line up with visible objects (window, phone, mirror, door, etc.).
- [ ] Dialogue panel is legible over every plate; speaker label and choice buttons do not overlap.
- [ ] Typewriter reveal is smooth; click skips it without losing text.
- [ ] CRT/grain is atmospheric, not distracting, at steady sanity; it intensifies noticeably at low sanity.
- [ ] Room transitions fade without a hard flash; chapter card appears at the start.
- [ ] Phone, journal, item inspector and pause overlays cover the screen cleanly and close without leaving input blocked.
- [ ] Ending screen shows the correct title and epilogue for the route taken.

### Audio

- [ ] Menu ambience loops without a click or gap.
- [ ] Thunder arrives occasionally, not constantly.
- [ ] Room ambience crossfades on navigation — no abrupt cut, no overlapping drones.
- [ ] Knocks are directional and unsettling, not louder than the mix.
- [ ] Footsteps play on room changes and do not stack.
- [ ] Whispers appear only at low sanity.
- [ ] UI clicks/hovers are quiet and never distort when clicked rapidly.
- [ ] Master, Music, Ambience, SFX and UI sliders each affect the right bus.
- [ ] Nothing clips at 100% master with several cues at once.

### Story and systems

- [ ] Every hotspot opens a node; no hotspot does nothing.
- [ ] Locked choices appear with a reason (e.g. crowbar) and become available when the item is held.
- [ ] Phone: open from the bedroom and from inventory; read the thread; reply; re-open later.
- [ ] Mirror, photographs and clock change across visits if the design intends them to.
- [ ] The corridor feels longer on later visits (visit-count events).
- [ ] Inventory: phone, crowbar, brass key, pills, polaroids, note; icons and descriptions render.
- [ ] Using the pills restores composure and cannot be repeated infinitely.
- [ ] Journal records clues and updates.
- [ ] `Esc` pauses; save from the pause menu; Continue from the main menu restores the exact room, node and inventory.
- [ ] Autosave toast appears at checkpoints; Continue uses the manual slot.
- [ ] Reach all six prologue endings (see below) and confirm each unlocks Chapter 2.
- [ ] Reach all three Chapter 2 endings and confirm each unlocks Night Shift and offers Continue.
- [ ] In Night Shift, the duty sheet lists five required and two optional duties.
- [ ] The shift report is visibly locked until all five required duties are done; the full report is locked until four pieces of evidence are collected.
- [ ] The director only interrupts exploration, never dialogue or an overlay, and never repeats the same event twice in a row.
- [ ] CCTV shows four feeds; the compromised feed changes when the entity is active in that room; logging it adds evidence and cannot be repeated.
- [ ] The entity silhouette appears only in its bound room, can be clicked, and withdraws cleanly.
- [ ] Horror intensity and Reduce flashing change presentation without blocking progress.

### Endings to reach

1. Walk to the front door and **open it** unarmed.
2. Find the **crowbar** in the kitchen drawer, then open the door armed and raise it.
3. At the door, **hide in the bathroom**, wait, and close your eyes.
4. Open the phone and **call your own number**, then say its name.
5. Find the **brass key**, open the **service door** in the corridor.
6. Let sanity fall to zero by confronting disturbing objects and replies.

After each, return to the menu and confirm the ending was recorded and Chapter 2 is unlocked and playable.

### Night Shift endings to reach

1. Complete all five required duties, file the report with **all clear**, sign — `ch3_daybreak`.
2. Complete all five duties, collect at least four evidence items, then write everything — `ch3_truth`.
3. Open 4A and sit down — `ch3_mimic`.
4. Open 4A or return to it, then pull the door shut — `ch3_sealed`.
5. Leave the building from the shift clock — `ch3_resign`.

Confirm each ending is recorded and the full-report choice stays disabled until its evidence requirement is met.

### Save integrity

- [ ] Save, quit the game, relaunch, Continue — state is exact.
- [ ] Corrupt the save on purpose (edit `slot_1.json`), relaunch, Continue — the game refuses it without crashing and shows a load failure.
- [ ] Delete `profile.json` — endings/unlocks reset, saves still load.

Save location: `user://saves/` inside the Godot user data folder for the project.

### Mobile layout

- [ ] Run at 20:9 and 4:3 aspect ratios (or use the editor's window stretch settings).
- [ ] Touch targets are comfortably large; no hover-only information.
- [ ] Dialogue panel and choices fit without scrolling off-screen.
- [ ] Fullscreen and orientation behave when exported to Android.

---

## 8. Exporting

### Windows

1. Editor → **Manage Export Templates** → download the 4.4.x templates.
2. Project → **Export** → **Windows Desktop** → **Export Project**.
3. Output defaults to `builds/windows/WhoGoesThere.exe`.

### Android

1. Install the Android export templates and the Android SDK in Editor Settings.
2. Create a debug keystore (Godot can generate one) or supply your release keystore.
3. Project → Export → **Android** → Export APK/AAB.
4. Package id is `com.studiomire.whogoesthere`.

**Never commit** `*.keystore`, `*.jks`, `*.p12`, `*.key` or `export_credentials.cfg`. They are already git-ignored.

---

## 9. Regenerating assets (optional)

Only needed if you want to retune the art or audio.

```bash
python3 -m venv .venv
source .venv/bin/activate          # Windows: .venv\Scripts\activate
pip install pillow numpy
python tools/generate_art.py
python tools/generate_caretaker_art.py
python tools/generate_audio.py
```

Then reopen the editor so Godot reimports changed files. The scripts are deterministic enough to be safe to re-run, but commit changes only if you intend to ship the new look/sound.

---

## 10. Troubleshooting

| Symptom | Cause / fix |
| --- | --- |
| Text missing or boxes | Fonts not imported. Run the editor import once; the `.ttf` files and their `.import` metadata must both be present. |
| `Unable to load fontconfig` in headless logs | Expected in containers; all fonts are bundled, so it does not affect rendering. |
| Scenes open but are empty | Open the project through `project.godot`, not a single `.tscn`; autoloads must be active. |
| Continue is greyed out | No save exists yet, or `slot_1.json` failed its checksum. Start a New Game. |
| Audio silent | Check the Master/Music/Ambience/SFX/UI sliders and the OS output device. The game starts with music off by design and ambience on. |
| Save refuses to load after editing | Working as intended: the SHA-256 checksum detects modified saves. Delete the slot to start fresh. |
| Headless run hangs | Use the exact command `godot --headless --path . tests/qa.tscn`. The suite exits automatically; a parse error can leave the process open, so check the first lines of output. |
| Android build fails | Missing export templates or keystore. Configure both in the editor; nothing is stored in the repo. |

---

## 11. Reporting a problem

Include:

- the route and ending, or the exact hotspot/node,
- the Godot version and OS,
- the relevant lines from the console (Godot prints script errors with file and line),
- whether the QA suite still reports 1290/0.

Narrative or room data fixes usually live in `data/`, presentation fixes in `scripts/ui/` or `scripts/game/`, and engine behaviour in `scripts/autoload/`.

---

## 12. Phase 5: rendered capture and performance

These two harnesses need a real display and a real GPU. They are excluded from exports.

**Rendered screenshots** (25 shots: menus, chapter opens, twelve rooms, CCTV, evidence, journal, entity, ending):

```bash
godot --path . --rendering-method gl_compatibility tests/capture.tscn -- --out=res://artifacts/screenshots
```

The harness waits out the chapter title card before every room shot, forces the requested room, and rejects any frame that is undersized or blank.

**Performance probe** (samples presented frames while cycling six rooms):

```bash
godot --path . --rendering-method gl_compatibility tests/perf.tscn
```

Reference result on a Radeon RX 5500 XT at 1440×810: median 7.03 ms, p95 7.54 ms. The probe exits non-zero if the median exceeds 20 ms.

**Look at it.** Dark rooms are meant to be navigable, not invisible. If a room's required object is hard to find, that is a bug in the light pass, not an intended difficulty. Check the reduced-flashing setting actually stops the flicker, and check the CCTV feed still reads when its signal is low.

**Regenerating the room art** (about 90 seconds, needs Pillow + NumPy):

```bash
python tools/generate_cinematic_art.py
```

The renderer reads `data/rooms/rooms.json`, so if you move a hotspot the object is redrawn to match. Re-import in Godot afterwards.

---

## Phase 7 — what to check by hand

**Content pipeline.** Chapters 6–8 are generated from `tools/p7_*.py`. After editing any of them:

```bash
cd tools
python build_phase7.py          # rewrites data/*.json and the art palette registration
python validate_phase7.py       # structural check outside Godot: reachability, hotspots, locale parity
cd ..
python tools/generate_cinematic_art.py   # only if you added or moved a room/hotspot
```

Then re-import in Godot (`--headless --editor --quit`) before running the suite.

**Chapter transitions.** Play Chapter 5 to any ending and confirm Chapter 6 starts at the matching route:

| Chapter 5 ending | Chapter 6 opens at |
| --- | --- |
| `ch5_seal` (sealed door) | `ch6_arrive_seal` — at the steel door |
| `ch5_name` (signed the name) | `ch6_arrive_name` — already suspected |
| `ch5_four_a` (through 4A) | `ch6_arrive_four_a` — in the tunnel |
| `ch5_morning` (waited for six) | `ch6_arrive_morning` — after the shift |

The same table exists for 6→7 (`ch6_outcome_*`) and 7→8 (`ch7_outcome_*`).

**Puzzles.** The breaker board (`p_underground_power`) cannot be solved by switching the generator on alone: shed the 4B ring first, then bring `generator` and `emergency_lights` up. The pump (`p_flood_pump`) needs intake, return and both drains open with the two bypasses shut. Hints appear only after repeated attempts and are controlled by `settings.hints`.

**Transformations.** Chapter 8's changing doors and returning stairs are authored states. If a corridor ever stops offering a working exit, that is a bug, not atmosphere — the navigation suite should have caught it; note the room and the seed.

**Saves.** Phase 7 bumps the envelope to version 2. A version 1 save must still load; the QA suite writes one and loads it. If you have an old save, copy it aside first, load it, and confirm the chapter and evidence survive.

**Bengali.** New room names, hotspot labels, chapter titles, 150 nodes, 18 puzzles, 6 sequences and 55 evidence records all have Bengali text. Check line wrapping in puzzle prompts (some are long) and confirm the Noto Sans Bengali fallback is used in the evidence body.

**Audio.** Level B is deliberately quiet. If the flooded corridor's pump or the chamber's silence clips or drops out, run `python tools/validate_audio.py --root . --out artifacts/qa/audio.json` and compare with the committed report.

---

# Phase R2 — testing লোককথা

```bash
# import after pulling
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --editor --quit
# headless QA
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . tests/qa.tscn
# play just Episode 01 with real clicks
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . --rendering-method gl_compatibility tests/playthrough.tscn -- --chapter=episode_01
# screenshots
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . --rendering-method gl_compatibility tests/capture.tscn -- --out=res://artifacts/screenshots
```

In game: **Start a Tale** opens Episode 01. Settings exposes four language
tracks and a subtitles toggle. Narration is text-only in 0.10.0, so the
subtitle band is the narration; there is no audio to hear. Press `V` to replay
the last line and `X` to skip it, or use the two buttons above the subtitle on
touch. The `presence_captions` setting prints a direction caption for every
presence cue; turning sound off never blocks progress.


## Phase R3 signature checks

```bash
godot --headless --path . tests/qa.tscn
godot --path . --rendering-method gl_compatibility tests/capture.tscn -- --out=res://artifacts/screenshots
```

The suite now includes the `folk signature systems` group: data resolution,
stereo sides, caption parity, deterministic variants, tension transitions,
silence, memory flag, listening trial, bookmark persistence and narrator state
round-trip. New screenshots are `40_variant_courtyard`, `41_memory_photo`,
`42_listen_trial` and `43_storybook_marks`.

Manual pass: inspect the courtyard photograph (memory), the window, the kitchen
wall bowls and the ghat (listening), then confirm the courtyard figure changes
on a later visit. Use `V`/`X` during a line and check the subtitle disappears
cleanly. Save, quit and resume: the same narrator line and variant should
return.
