# Lok Kotha — test report

**Build:** 1.0.0 · **Date:** 2026-12-05
**Host:** Windows, Git Bash · Godot 4.7.2 stable · GL Compatibility
**GPU:** AMD Radeon RX 5500 XT (OpenGL 3.3 compatibility context)

This report records what was actually run after the Lok Kotha reset. Numbers are
from this host, not from a matrix of devices.

---

## 1. Import and parse

```
godot --headless --path . --editor --quit
exit 0
```

- All scripts parse under the project's warnings-as-errors policy.
- All scenes load and instantiate.
- No missing resource or parse error remained in the final import log.

A real defect was found during the rendered capture: `EnvironmentController`
read `GameState.environment_state`, which the clean state rewrite had removed.
Rooms rendered while logging runtime exceptions. The field is now part of
`GameState`, is serialized into the save payload, and QA covers both storage and
restore. The capture was rerun with no `SCRIPT ERROR` lines.

## 2. Headless QA

```
godot --headless --path . tests/qa.tscn
```

**Result: 198 checks, 0 failures, exit 0.**

Coverage:

- project identity, version, main scene, 11 required autoloads and removal of
  apartment autoloads;
- English/Bengali parity (341 keys each), non-empty Bengali values, no orphan
  keys, literal `Loc.t()` keys resolve;
- independent interface/story language selection;
- one playable collection entry, eight entries total, 28 story nodes, every
  `next` and choice target resolves, every node room exists, all prose and
  ending text bilingual;
- four rooms, every background/ambience file, every hotspot label and action
  destination, every exit;
- new save namespace, schema/checksum, restored flags/items/sanity/node and
  environment state, tampered save rejection, foreign-game save rejection;
- turmeric icon and item;
- real `SignsOverlay` instantiation, three correct selections, solved flag;
- real narrative playthroughs for all three endings:
  `shk_exposed`, `shk_wrong`, `shk_bargain`;
- the final test is locked without evidence and cannot be chosen;
- all scenes instantiate; all scripts compile; all literal `res://` resource
  references exist;
- five audio buses; 29 narration lines, all bilingual; text-only voice status
  reported correctly; presence, memory and three-round listen data load.

The three endings were driven through `NarrativeEngine` and the actual overlay
logic, not by setting `pending_ending` directly.

Note: the two intentional save warnings in the log are the tamper and
foreign-save tests being rejected. They are expected.

## 3. Rendered capture

```
godot --path . --rendering-method gl_compatibility --resolution 1600x900 \
  tests/capture.tscn -- --out=res://artifacts/screenshots
```

**Result: 15 shots, 0 failures, exit 0.**

| Shot | Surface |
|------|---------|
| `00_warmup` | GL warm-up |
| `01_title` | main menu over the ghat |
| `02_collection` | eight-entry collection, playable and draft states |
| `03_settings` | settings screen |
| `10_room_shak_angin` | courtyard with the new plate |
| `10_room_shak_kitchen` | kitchen, hearth, niche, table |
| `10_room_shak_ghar` | inner room, woman, photograph, mirror |
| `10_room_shak_ghat` | banyan, water, path |
| `20_narrator_courtyard` | narrator subtitle and controls |
| `21_memory_photograph` | sepia interactive photograph |
| `22_listen_trial` | three-round wall trial |
| `23_signs_ritual` | five-sign niche ritual |
| `24_journal` | journal entries |
| `30_ending_exposed` | ending screen |
| `31_collection_after_ending` | collection with ending recorded |

The capture script verifies each frame is at least 1024×576 and is not a single
flat colour before writing it. Shots are in `artifacts/screenshots/`.

Visual review found and fixed three weak surfaces: schematic collection covers
were replaced with painted story covers; the blank/grey memory plate was replaced
with a sepia photograph; the listen and sign overlays were made less opaque and
given the kitchen niche behind them. The first room plate was also replaced so
the kitchen doorway, inner door, water jar, tulsi and path actually match their
hotspots.

## 4. Performance

```
godot --path . --rendering-method gl_compatibility --resolution 1600x900 tests/perf.tscn
```

**Result (429 sampled frames while cycling all four rooms):**

- mean: **7.01 ms**
- median: **6.97 ms** (≈ **143.5 fps**)
- p95: **7.57 ms**
- max: **37.30 ms** (one-off room/first-frame hitch)
- static memory: **53.0 MB**
- object count: **1814**
- draw calls: **38**
- budget: 20 ms median → **pass**

This is a 1600×900 windowed measurement on the development GPU. It is not a
low-end laptop, integrated-GPU or Android measurement. The max spike is not
smoothed away; it is reported.

## 5. Export

```
godot --headless --path . --export-release "Windows Desktop" builds/windows/LokKotha.exe
exit 0
```

- Output: `builds/windows/LokKotha.exe`
- Size: **146 MB** (embedded PCK; the Godot Windows template accounts for most of
  the binary, the pack itself is 42 MB).
- The executable was launched with `--headless --quit-after 3`; it booted the
  embedded project and exited 0.
- `.godot/imported` was cleared and assets reimported before the final export to
  remove stale apartment resources from the pack.
- The exported binary has **not** been played through interactively on a clean
  machine or a second GPU. That remains a release check.

## 6. What was not tested

- No human click-through of the exported `.exe`; QA and capture drove scene
  methods and overlay APIs.
- No recorded voice-over exists; the narrator was verified as text-only.
- No Android build or device test; the preset exists but is unverified.
- No low-end/integrated-GPU performance measurement; the reported 143 fps is on
  the development RX 5500 XT.
- No accessibility session with real users; the features exist and are wired,
  but were not user-tested.
- No code-signing or SmartScreen verification.
- The seven draft tales have no executable content and were not played.

## 7. Reproduce

```bash
GODOT="/f/coding/Godot_v4.7.2-stable_win64_console.exe"
"$GODOT" --headless --path . --editor --quit
"$GODOT" --headless --path . tests/qa.tscn
"$GODOT" --path . --rendering-method gl_compatibility --resolution 1600x900 \
  tests/capture.tscn -- --out=res://artifacts/screenshots
"$GODOT" --path . --rendering-method gl_compatibility tests/perf.tscn
"$GODOT" --headless --path . --export-release "Windows Desktop" \
  builds/windows/LokKotha.exe
```
