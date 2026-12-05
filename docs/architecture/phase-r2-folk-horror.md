# Phase R2 — লোককথা anthology architecture

**Version 0.10.0 · branch `phase-reimagined/folk-horror` · Godot 4.7.2**

The Phase R1 rebrand did not exist in the repository when R2 began. This phase
created the branch, the anthology layer, Episode 01 and the narrator, and kept
the archived WHO GOES THERE? campaign intact as data.

## 1. What was preserved

- The data-driven narrative engine: rooms (`data/rooms/rooms.json`), narrative
  graphs (`data/narrative/*.json`), puzzles, hotspots, localization, save/load,
  evidence, entity director and the fixed-camera renderer.
- All ten archived chapters and their tests. They remain reachable from the
  collection screen; `MainMenu` now opens Episode 01 for a new game.
- The art, audio and font pipeline (`tools/generate_cinematic_art.py`,
  `tools/generate_audio.py`, `assets/fonts/`).

## 2. Anthology layer

`data/episodes/catalog.json` is the single source of truth for the collection:

| Field | Meaning |
| --- | --- |
| `id` | Stable episode id (`episode_01` … `episode_08`) |
| `title` | `{ "bn", "en" }` |
| `synopsis` | `{ "bn", "en" }` |
| `status` | `playable` or `draft` |
| `chapter` | Narrative chapter id, empty for drafts |
| `rights` | `original` / `unfinished` |
| `classification` | `fiction` (never presented as documented history) |
| `voice_status` | `unvoiced` until real recordings exist |
| `research` | Free-text note pointing at the research index |

`Episodes` (autoload) loads the catalogue and exposes `playable()`, `drafts()`,
`is_playable()` and `get_episode()`. A draft cannot advertise itself as
playable because it has no `chapter`; QA enforces that.

An episode is **data, not code**: three rooms in `rooms.json`, one puzzle, one
chapter entry in `chapters.json`, one narrative graph, one narration script and
localization keys. Adding episode 02 means adding those files and a catalogue
entry, with no GDScript changes.

## 3. Narration system

`Narrator` (autoload, `scripts/autoload/narrator.gd`):

- Loads `data/narration/<episode>.json`; each line has `text {bn,en}` and an
  `audio {bn,en}` map (empty today by design).
- Queue with priorities, one line at a time, no duplicate playback.
- `say()`, `cancel()`, `cancel_for_scene()`, `pause()`, `resume()`, `skip()`,
  `replay_last()`.
- Emits `line_started(id, text, language)` and `line_finished(id)`; the game
  controller renders the subtitle band from these signals.
- Text-only fallback: with no audio the line is timed from its text length and
  shown as a subtitle. It never fakes a voice.
- Ambience ducking through a dedicated `Narration` bus; the duck level is
  remembered once and tweened by setter, so overlapping lines cannot stack.
- `snapshot()` / `restore()` for save-state restoration; `voice_coverage()`
  reports how many lines actually have audio, which is `0` in 0.10.0.
- Deterministic and offline: no network calls, no paid API.

The narrative engine's `narrate` effect (`{"type":"narrate","line":"…",
"priority":1}`) is the only authoring hook needed inside a story graph.

## 4. Four independent language tracks

`Loc` holds `language` (interface), `story_language`, `narration_language` and
`subtitle_language`. `Loc.t()` uses the interface language; `Loc.resolve()`
uses the story language for inline `{bn,en}` prose; `Loc.t_in(key, code)`
serves the glossary. `SettingsManager` persists all four plus
`narration_volume`, `narration_autoplay` and `subtitles`, and the settings
screen exposes each one as its own row.

This makes the four required combinations configuration, not code paths. The
narrator picks its subtitle language from `subtitle_language` and its voice
language from `narration_language`.

## 5. Story production pipeline

- `tools/build_episode_01.py` is idempotent and demonstrates the import path:
  it registers rooms, the puzzle, the chapter and localization keys, then
  prints `rooms/puzzles/chapters/loc_keys` totals.
- `data/narration/episode_01.json` is the narration script format.
- `docs/research/RESEARCH_INDEX.md` and `docs/provenance/ASSET_REGISTER.md` are
  the rights registers.
- Validators: the headless suite checks room references, choice targets,
  hotspot destinations, unreachable nodes, ending entrances, missing
  translations, narration-effect line references and unvoiced status. The
  playthrough harness proves the episode can be finished with real clicks.

## 6. Episode 01 — নিশির ডাক / The Midnight Caller

- **Rooms:** `nishir_ghar` (bedroom), `nishir_uthon` (courtyard),
  `nishir_pukur` (pond ghat).
- **Graph:** 26 nodes, 18 narration lines, three clues (the well, the calendar,
  the banyan), one gated true-name choice.
- **Puzzle:** `p_nishi_lamps` — relight the courtyard lamps in the right order.
- **Endings:** `ep1_answer`, `ep1_silence`, `ep1_name`.
- **Text:** Bengali authored first, English written as an equal, not a gloss.

## 7. Art

`tools/generate_cinematic_art.py` renders every plate from the room's authored
hotspots, so prop positions and click rectangles agree. Three new plates
(`nishir_ghar`, `nishir_uthon`, `nishir_pukur`) use new `village` and `marsh`
palettes. These are stylized painted compositions — layered, lit, textured, but
**not photorealistic** and not claimed as such.

## 8. Testing

- Headless: `godot --headless --path . tests/qa.tscn` → 2,682 checks, 0 failures.
- Graphical: `tests/playthrough.tscn -- --chapter=episode_01` reaches
  `ep1_answer` with 83 clicks. The harness now visits inspectable hotspots
  before exits and rotates exits across visits, so both courtyard doors are
  exercised.
- Screenshots: `tests/capture.tscn` renders the menu, settings, collection,
  every room plate and a narration subtitle frame into `artifacts/screenshots/`.

## 9. Known limitations

- No voice recordings: narration is text-only by design, not simulated.
- The three plates are procedural and stylized, not realistic renders.
- Episode 01 is a demonstration, shorter than the 15–25 minute target.
- No human playtesting has been performed.
- GitHub Actions is updated but has not been observed running for this branch.
