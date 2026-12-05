# Lok Kotha — local testing guide

Everything here runs offline on Windows. Commands are for Git Bash.

```bash
GODOT="/f/coding/Godot_v4.7.2-stable_win64_console.exe"
```

## 1. First import

```bash
"$GODOT" --headless --path . --editor --quit
```

This builds `.godot/imported/` from PNG, WAV, TTF and JSON. The exit code must be
0. If you changed a source image or WAV, run this again before capturing or
exporting.

If imports look stale after deleting assets:

```bash
rm -rf .godot/imported
"$GODOT" --headless --path . --editor --quit
```

Only the cache is removed; source assets and `.import` files stay.

## 2. Headless QA

```bash
"$GODOT" --headless --path . tests/qa.tscn
```

Expected final line:

```
QA SUMMARY: 198 checks, 0 failures
```

Exit code must be 0.

The suite:

- validates project identity, autoloads and removed apartment autoloads;
- checks 341 keys in each localization table, including every literal
  `Loc.t("…")` used by scripts;
- walks all 28 story nodes and every choice/next/room link;
- checks all four rooms, plates, ambience, hotspot labels and exits;
- exercises the real sign overlay, the save namespace, tamper rejection and
  foreign-save rejection;
- drives all three endings through `NarrativeEngine`;
- instantiates every scene and compiles every script;
- checks every literal `res://` asset path.

Expected warnings are the two deliberate save rejections. Any `SCRIPT ERROR` or
`Parse Error` is a failure even if the summary is green.

QA writes only `user://lok_kotha/saves/qa_slot.json` and deletes it. It does not
touch `tale_01.json`, `autosave.json` or the profile.

## 3. Rendered capture

Needs a real display/GPU, not `--headless`.

```bash
rm -rf artifacts/screenshots
"$GODOT" --path . --rendering-method gl_compatibility --resolution 1600x900 \
  tests/capture.tscn -- --out=res://artifacts/screenshots
```

Expected: `CAPTURE SUMMARY: 15 shots, 0 failures`, exit 0. Inspect the PNGs in
`artifacts/screenshots/`. The script rejects frames under 1024×576 or frames with
only one colour.

Shots cover: main menu, collection, settings, all four rooms, narrator subtitle,
memory photograph, listen trial, sign ritual, journal, one ending and the
collection after that ending.

## 4. Performance

```bash
"$GODOT" --path . --rendering-method gl_compatibility --resolution 1600x900 tests/perf.tscn
```

It loads the real game, skips the chapter card, cycles the four rooms and prints:

```
PERF frames=... mean=...ms median=...ms p95=...ms max=...ms (... fps median)
PERF memory_static=...MB objects=... draw_calls=...
```

Pass condition: **median ≤ 20 ms**. The current development-host reading is
6.97 ms median / 7.57 ms p95 / 38 draw calls. Do not compare this number to a
different GPU without saying which GPU produced it.

## 5. Manual play check

```bash
"$GODOT" --path . --rendering-method gl_compatibility
```

1. Boot card → main menu. Check the title is লোককথা, tagline present, no old
   apartment copy.
2. **Collection of Tales**: eight entries. Only শাকচুন্নি has **ENTER TALE** and
   **PLAYABLE**. The others say **IN DEVELOPMENT** and cannot be opened.
3. Start the tale. Courtyard: hover the water jar, tulsi, window, kitchen door,
   inner door and path. Check each label matches the painted object.
4. Kitchen: hearth, high shelf, turmeric, niche, wall. Take turmeric; it appears
   in the inventory with its icon.
5. Inner room: mirror, bangles, bed, photograph, woman. Open the photograph and
   press **LOOK CLOSER**; the sepia plate is legible.
6. Wall trial: answer three left/right cues. Use **SHOW DIRECTION (ASSIST)** if
   audio is off. It must complete with the assist.
7. Niche: select exactly three signs and confirm. A wrong set costs composure.
   Correct set is feet, work, bangle.
8. Ghat: pull Bhadra from the hollow. Return to the woman. The turmeric choice
   only appears enabled when all seven conditions are met.
9. Burn the turmeric → exposure ending. Check the ending screen, then return to
   the collection; the ending count updates.
10. Repeat from a save or new game for the accusation and bargain endings.
11. Open the journal (`J`); check entries are readable and bilingual settings
    switch UI/story independently.
12. Pause menu: save, load, settings, return to menu. Check an opened window
    remains open after load.

## 6. Save checks

Saves live in the Godot user directory:

```
%APPDATA%\Godot\app_userdata\লোককথা · LOK KOTHA\lok_kotha\
```

(The exact app-data folder follows `project.godot`'s application name.) Only
`lok_kotha/` is used. You may delete that folder to start fresh; do not delete
other projects' data.

Expected envelope:

```json
{ "game": "lok_kotha", "version": 1, "schema": 3, "checksum": "…", "payload": "…" }
```

Changing the payload without updating the checksum must make the load fail
cleanly. A save with `"game": "who_goes_there"` must be rejected.

## 7. Export

```bash
mkdir -p builds/windows
"$GODOT" --headless --path . --export-release "Windows Desktop" \
  builds/windows/LokKotha.exe
```

Expected: exit 0, `builds/windows/LokKotha.exe` exists (about 146 MB with the
embedded PCK). Boot it once:

```bash
./builds/windows/LokKotha.exe --headless --quit-after 3
```

Exit 0 confirms the embedded pack loads. A headless boot is not a visual
playtest; run the `.exe` normally for that.

## 8. Troubleshooting

| Symptom | Fix |
|---------|-----|
| `Parse Error` / `SCRIPT ERROR` | Fix the script; warnings are errors in this project |
| Blank room / missing texture | Check the path in `rooms.json`; rerun import |
| QA localization failure | Add the key to **both** `en.json` and `bn.json` |
| Capture black frames | Use a real display, not `--headless`; check GPU driver |
| Export packs old files | `rm -rf .godot/imported` then reimport and export |
| Save rejected | It is foreign, edited or from the discontinued game; delete that slot |
| Audio missing | Run import; check the file exists under `assets/audio/` and the bus is not muted |

## 9. What not to do

- Do not run old apartment tests, scenes or data; they were deleted.
- Do not restore *WHO GOES THERE?* assets or saves to make QA pass.
- Do not add voice claims, screenshots or test counts that were not produced.
- Do not commit `builds/tmp`, captures or user saves.
