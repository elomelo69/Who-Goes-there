# Asset provenance register — লোককথা 0.10.0

Every asset shipped in this build, with its origin and rights. Companion to
`ASSET_LICENSES.md`, which holds the full license texts and font attributions.

## 1. Environment art (47 room plates)

- **Files:** `assets/textures/rooms/*.png`, including the three Phase R2 plates
  `nishir_ghar.png`, `nishir_uthon.png`, `nishir_pukur.png`.
- **Author:** generated for this project by `tools/generate_cinematic_art.py`
  (Pillow + NumPy), from the hotspot rectangles in `data/rooms/rooms.json`.
- **Input:** none. No photographs, scans, stock textures or AI image services.
- **License:** CC0 1.0 / project-owned. Redistribution with the project is
  permitted; no attribution required.
- **Modification:** regenerate at will; the script is deterministic per room.

## 2. UI textures

- `assets/textures/ui/*` — cursors, grain tile, dust mote, slider grabbers,
  boot texture. Same generator family, same terms.

## 3. Audio (55 WAV files)

- **Author:** synthesised by `tools/generate_audio.py` from oscillators and
  filtered noise.
- **Input:** none; no sample libraries or field recordings.
- **License:** CC0 1.0 / project-owned.
- **R2 change:** no new audio files. Episode 01 uses existing ambience and SFX
  through `data/horror/environments.json`.

## 4. Narration

- **Files:** none. There are **no voice recordings or TTS renders** in this
  build.
- `data/narration/episode_01.json` carries 18 written lines with empty `audio`
  maps. `Narrator.voice_coverage("bn")` reports `voiced: 0`.
- The narrator identity is a written storytelling voice, not a real person and
  not a cloned voice.
- Any future recording must record: speaker, consent, date, microphone, script
  version and license. Any future TTS must record: model, version, license,
  voice provenance and commercial-use terms. Neither has been done.

## 5. Fonts

| Font | File | License | Source |
| --- | --- | --- | --- |
| Noto Sans Bengali | `assets/fonts/NotoSansBengali-Variable.ttf` | SIL OFL 1.1 | Google Fonts |
| Cormorant Garamond | `assets/fonts/CormorantGaramond-Variable.ttf` | SIL OFL 1.1 | Google Fonts / Catharsis Fonts |
| IBM Plex Mono | `assets/fonts/IBMPlexMono-{Regular,Medium}.ttf` | SIL OFL 1.1 | Google Fonts / IBM |
| Share Tech Mono | `assets/fonts/ShareTechMono-Regular.ttf` | SIL OFL 1.1 | Google Fonts / Carrois Apostrophe |

License texts: `assets/fonts/licenses/`. Font files unmodified.

## 6. Writing and code

| Item | Rights |
| --- | --- |
| Episode 01 script, narration lines, glossary | Original, project-owned |
| Archived ten-chapter campaign | Original, project-owned |
| All GDScript, shaders, JSON data, tools | Original, project-owned |
| Research sources | Cited in `docs/research/RESEARCH_INDEX.md`; no text reproduced |

## 7. Third-party software (not redistributed)

Godot 4.7.2 (MIT), Python 3 (PSF), Pillow (HPND), NumPy (BSD-3). Development
only except Godot, which the player installs or which is embedded in the
exported executable under its own license.

## 8. Assets deliberately not shipped

- No StoryMirror or other copyrighted story text.
- No photographs of real people or places presented as documentation.
- No AI-generated external imagery.
- No paid sound packs, music libraries or voice APIs.
