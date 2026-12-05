# লোককথা · LOK KOTHA — project instructions

This file loads in every session. It routes studio work to Freebuff Game Studio
(FBGS) and records the conventions of the **current** game. *WHO GOES THERE?* is
discontinued; do not add, restore or maintain its systems.

---

## 1. Freebuff Game Studio

The studio is vendored in `.freebuff/` from
[Freebuff-Game-Studio](https://github.com/elomelo69/Freebuff-Game-Studio)
(MIT — see `.freebuff/LICENSE`). Read `FBGS.md` for the full guide.

- **Roles** are skills named after the CCGS agents, including `producer`,
  `creative-director`, `game-designer`, `lead-programmer`,
  `gameplay-programmer`, `qa-lead`, `godot-specialist`.
- **Workflow steps** are skills named after CCGS commands, including
  `brainstorm`, `design-system`, `gate-check`, `dev-story`, `code-review`,
  `perf-profile`, `release-checklist`.
- Skills live in `.freebuff/skills/` and are exposed through `.agents/skills/`.
  On this Windows host `.agents/skills` is a real directory mirror, not a symlink.
- When the user writes `FBGS: <role>` or `/fbgs`, load the `fbgs` skill (or the
  named role) before replying, announce the role in one line, then follow it.
- Resolve config with
  `bash .freebuff/hooks/yaml-helper.sh resolve_config --keys <keys>`. The
  project config is `project.yaml`.
- Only `researcher-web` is a spawnable subagent here.
- Normal implementation work requested in a turn is authorized. Ask when a change
  is destructive, touches release/publishing, or rewrites authored content the
  user did not name.

---

## 2. Project facts

- **Game:** লোককথা · LOK KOTHA — a bilingual Bengali folk-horror anthology.
- **Tagline:** গল্প শেষ হলেও, ভয় শেষ হয় না / *The story may end. The fear remains.*
- **Engine:** Godot 4.7.2 stable, GDScript, GL Compatibility. Do not migrate to
  Forward+, 3D, or another engine.
- **Target:** Windows `LokKotha.exe`; an Android preset exists but is not the
  verified target. Fully offline, no paid APIs, no accounts, no telemetry.
- **Executable content:** only `data/lokkotha/stories/folk_01/`. The other seven
  collection entries are drafts; do not wire them as playable.
- **Bilingual:** every player-facing string exists in
  `data/lokkotha/localization/en.json` and `bn.json`, and story text is
  `{bn, en}` inline. Parity is enforced by QA. Never add an English-only key.
- **Art:** painted plates in `assets/textures/rooms/`; covers in
  `assets/textures/covers/`; all generated for this project. Keep 1600×900 room
  plates and document any addition in `ASSET_LICENSES.md`.
- **Audio:** original synthesised WAVs under `assets/audio/`; `tools/generate_rain.py`
  documents the rain bed. There is no recorded voice-over.
- **Save namespace:** `user://lok_kotha/` only. Foreign saves are rejected; there
  is no migration from the discontinued game.
- **Rights:** public-domain sources recorded per entry in
  `data/lokkotha/collection.json`. Adaptations and translations are original.

## 3. Commands (Windows, Git Bash)

```bash
GODOT="/f/coding/Godot_v4.7.2-stable_win64_console.exe"

"$GODOT" --headless --path . --editor --quit
"$GODOT" --headless --path . tests/qa.tscn
"$GODOT" --path . --rendering-method gl_compatibility tests/capture.tscn -- --out=res://artifacts/screenshots
"$GODOT" --path . --rendering-method gl_compatibility tests/perf.tscn
"$GODOT" --headless --path . --export-release "Windows Desktop" builds/windows/LokKotha.exe
```

Python tools run with `PYTHONIOENCODING=utf-8`; write scripts to a file rather
than long heredocs. `builds/` is ignored by Godot resource scanning (`.gdignore`)
and by Git; artifacts/screenshots are the review output.

## 4. Working conventions

- Work on a phase branch; never reset or rewrite `main`, never force-push.
- Keep ordinary Git history. Deleted apartment content stays deleted.
- Prefer editing data over hardcoding story, rooms, signs or narration.
- Keep one authored tale excellent before expanding the collection.
- Test every substantial architectural change. At minimum: import, QA, one
  rendered capture pass, and a re-export when runtime code changes.
- Report actual checks. Do not claim recorded voice, 3D environments or a
  tested Android build when they do not exist.
- Do not stage or commit `builds/tmp`, generated screenshots, or secrets.
- Do not add paid services, online requirements or telemetry.

## 5. System map

Autoloads: `Loc`, `Settings`, `Audio`, `GameState`, `Narrative`,
`EnvironmentController`, `SaveManager`, `Router`, `Narrator`, `FolkDirector`,
`Episodes`.

- **Narrative** walks `story.json`; node views carry text, choices, effects,
  sanity, room, narration and endings.
- **Narrator** queues subtitle lines with priority and ducking. It never invents
  audio; if no recording exists it times the subtitle.
- **FolkDirector** reads presence, variants, events, memories and listen data.
- **EnvironmentController** owns per-room light/damp/flicker; it is persisted in
  the save payload.
- **GameState** is deliberately small: flags, inventory, sanity, clock, visited
  rooms/nodes, choices, journal, endings, folk/narration/environment state.
- **SaveManager** writes checksummed JSON in `user://lok_kotha/`; schema 3.
- **RoomView** paints one plate, weather/fog, variants and authored hotspot rects.
- **SignsOverlay** is the authored three-sign ritual; it is not a generic puzzle
  engine. Do not reintroduce `PuzzleEngine`.

## 6. Quality bar

- All story links, room exits and hotspot actions must resolve.
- All three endings must remain reachable through the real engine.
- Every narration line and story string must be bilingual.
- Missing assets must fail QA, not silently render a blank room.
- Keep the median frame time under 20 ms at 1600×900 on the development host.
- Browser/desktop UI must remain keyboard reachable and honour reduce-motion,
  reduce-flashing, text-size and independent language settings.
- Verify the exported `.exe` boots; a successful export alone is not a playtest.
