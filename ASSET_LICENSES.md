# ASSET LICENSES

**WHO GOES THERE?** ships no third-party images, audio samples, music or 3D assets. Every visual and every sound was generated for this project by scripts committed in `tools/`. The only external assets are four open-licensed font families.

---

## 1. Generated visual assets

**Files:** `assets/textures/**` (74 PNG files)

- `rooms/` — bedroom, living_room, kitchen, bathroom, corridor, front_door, title, landing, stairwell, neighbor, lift, basement_landing, plus `lobby`, `security_office`, `night_landing`, `plant_room`, `sealed_4a`, `archive`, `laundry`, `flat_4b`, `stair_5`, `room_4a_past` and their `_back`/`_mid`/`_fore` layers (15 files for the five new rooms)
- `cctv/` — eight camera stills (lobby, office, fourth floor, plant room, archive, flat 4B, fifth-floor stair, pre-seal 4A)
- `photos/` — three polaroids
- `items/` — phone, crowbar, key, pills, polaroid, photograph, note, candle, cassette, floor_plan
- `ui/` — two cursors, grain/noise tile, dust mote, boot texture
- `memories/shak_angin_past.png` — sepia historical derivative of the original
  courtyard plate, made by `tools/generate_folk_signature_assets.py` (Pillow).

**Source:** `tools/generate_art.py`, `tools/generate_caretaker_art.py`,
`tools/generate_chapter45_art.py` and `tools/generate_folk_signature_assets.py`
(Pillow + NumPy).
**Note:** the Chapter 4–5 generator preserves alpha in the `_mid`/`_fore` plates; flattening them to RGB hides the room behind a black foreground.
**Origin:** Original procedural work created for this project. No photographs, textures, scans or stock imagery were used as input.
`assets/audio/sfx/bamboo_creak.wav` is synthesized by
`tools/generate_folk_signature_assets.py` through the existing
`tools/generate_audio.py` DSP; it is original project audio, CC0.

**License:** CC0 1.0 / project-owned, as stated in the generator header. You may use, modify and redistribute them with the project without attribution.

---

## 2. Generated audio assets

**Files:** `assets/audio/**` (55 WAV files)

| Folder | Files |
| --- | --- |
| `ambience/` | breathing, fridge_hum, fluorescent_buzz, menu_drone, night_lobby, rain_loop, room_drone, stairwell_hum, wind_loop, cctv_hum, entity_breath, archive_hum, laundry_hum, flat_hum, room_4a_memory, ventilation |
| `music/` | prologue_theme |
| `sfx/` | chain_rattle, door_creak, drip, ending_swell, footsteps, heartbeat, knock_five, knock_single, knock_triple, lift_chime, lock_click, neighbor_tv, phone_dial, phone_ping, phone_vibrate, pipe_knock, stinger, switch, thunder_close, thunder_far, tv_static, whisper_1, whisper_2, whisper_3, task_chime, camera_switch, wind_gust, distant_footsteps, whisper_crowd, phone_interference, ventilation |
| `ui/` | back, click, error, hover, page, type |

**Source:** `tools/generate_audio.py` (synthesis from noise and oscillators).
**Origin:** Original synthesized work. No sample libraries, field recordings, foley packs or commercial loops were used.
**License:** CC0 1.0 for the soundtrack, as stated in the generator header.

The bus layout (`assets/audio/default_bus_layout.tres`) is project configuration, not a licensed asset.

---

## 3. Fonts

All fonts are bundled in `assets/fonts/` with their license texts in `assets/fonts/licenses/`.

| Font | Files | License | Source |
| --- | --- | --- | --- |
| Cormorant Garamond | `CormorantGaramond-Variable.ttf` | SIL Open Font License 1.1 — `licenses/cormorantgaramond-OFL.txt` | Google Fonts (Catharsis Fonts) |
| IBM Plex Mono | `IBMPlexMono-Regular.ttf`, `IBMPlexMono-Medium.ttf` | SIL Open Font License 1.1 — `licenses/ibmplexmono-OFL.txt` | Google Fonts (IBM) |
| Share Tech Mono | `ShareTechMono-Regular.ttf` | SIL Open Font License 1.1 — `licenses/sharetechmono-OFL.txt` | Google Fonts (Carrois Apostrophe) |
| Noto Sans Bengali | `NotoSansBengali-Variable.ttf` | SIL Open Font License 1.1 — `licenses/notosansbengali-OFL.txt` | Google Fonts (Google) |

The SIL Open Font License permits bundling and redistribution with software. The fonts are **not** sold separately, and the license texts are retained as required. No modification was made to the font files.

---

## 4. Engine and tooling

| Component | License | Notes |
| --- | --- | --- |
| Godot Engine 4.4.1 | MIT | Not redistributed in this repository; the user installs the engine separately. |
| Python 3 | PSF License | Development only; not shipped. |
| Pillow | HPND License | Development only, used by `generate_art.py`. |
| NumPy | BSD 3-Clause | Development only, used by both generators. |

No Python code or Python runtime is required to play the game.

---

## 5. Shaders and code

All GDScript, shaders (`.gdshader`), scenes, JSON data and documentation in this repository are original work created for **WHO GOES THERE?** during Phases 1–3, including the six caretaker systems, layered room renderer, entity silhouette and overlay interfaces. No code was copied from asset packs, tutorials or other projects.

The CRT, fog, rain and room shaders are hand-written GLSL for Godot 4 and use no external texture inputs beyond the project's own noise tile.

---

## 6. What is deliberately absent

- No stock photography or AI-generated external imagery.
- No downloaded music, ambience or SFX packs.
- No icon packs; item icons are generated.
- No trademarked logos, brands or real phone interfaces. The phone UI is an original fictional design.
- No user data, telemetry or third-party SDKs.

If a future phase introduces an external asset, it must be recorded here with its author, source URL, license and the date it was added, and its license file must be committed alongside it.

---

## 5. Phase 5 additions

**New renderer:** `tools/generate_cinematic_art.py` regenerates all 21 room plates plus their `_back`/`_mid`/`_fore` layers, and now draws every prop from the hotspot rectangles in `data/rooms/rooms.json`. It supersedes the room-plate output of `generate_art.py`, `generate_caretaker_art.py` and `generate_chapter45_art.py`; those scripts remain in the repository for the item, CCTV, photo and UI textures they still produce. Same terms: original procedural work, no photographic or stock input, CC0 1.0 / project-owned.

**New textures:** `assets/textures/ui/slider_grab.png` and `slider_grab_highlight.png` — 14×14 UI grabbers generated inline during this phase, original work, CC0 1.0. They exist so the theme no longer builds runtime `ImageTexture` resources that survive into `RenderingServer` teardown.

**New shaders** (project code, not licensed assets): `assets/shaders/room_light.gdshader` (multiplicative room lighting), `assets/shaders/cctv_feed.gdshader` (feed degradation).

**Audio:** unchanged — still 54 files, all synthesised by `tools/generate_audio.py`. No new external assets were used, purchased or downloaded in Phase 5.


---

## 6. Phase 6 additions

Phase 6 introduced **no new third-party assets**. The puzzle overlays, sequence overlay, observe panel and rebuilt evidence journal are drawn entirely with the project's existing theme, fonts and generated textures; the new observation beats reuse existing room plates (`bathroom.png`, `neighbor.png`, `corridor.png`) rather than commissioning art. New interactions reuse existing generated SFX (`lock_click`, `switch`, `task_chime`, `phone_interference`, `door_creak`, `camera_switch`), so the 55-file audio set, its license position and the technical validator results are unchanged.

The only new textual content is authored in-repository in English and Bengali, under the same project license as the rest of the writing.

---

## 7. Phase 7 additions

Phase 7 introduced **no third-party assets and no new downloads**.

**Environment art:** the 17 new room plates were rendered by `tools/generate_cinematic_art.py` into `assets/textures/rooms/` (basement_plant_stair, flooded_corridor, generator_room, underground_store, maintenance_office, sealed_tunnel, forgotten_floor, old_caretaker_flat, records_office, communal_room, child_bedroom, endless_corridor, repeating_stair, inverted_apartment, distorted_office, false_exit, anomaly_chamber). The renderer is project code using Pillow/NumPy; the output is original and carries the project's license. Each plate is driven by the room's authored hotspots, so the drawn props match the clickable rectangles.

**Observation puzzles** (`p_drawings`, `p_inverted_object`) point at those generated plates rather than at photographs, so no stock imagery entered the repository.

**Audio:** unchanged — the same generated library. The new rooms map to existing ambience loops with per-room mix values in `data/horror/environments.json`; no new samples, no paid sound packs.

**Fonts:** unchanged (Cormorant Garamond, IBM Plex Mono, Share Tech Mono, Noto Sans Bengali — SIL OFL 1.1, license texts already committed).

**Writing:** Chapters 6–8, 55 evidence records, 4 conclusions, 18 puzzles, 6 sequences and all Bengali localisation were authored in-repository for this phase.

---

## 8. Phase R2 additions (লোককথা 0.10.0)

**New art:** three room plates — `nishir_ghar`, `nishir_uthon`, `nishir_pukur` —
rendered by `tools/generate_cinematic_art.py` with the new `village` and
`marsh` palettes. Original procedural work, no photographic or stock input,
CC0 1.0 / project-owned. Total room plates: 47.

**Narration:** no audio assets. `data/narration/episode_01.json` holds written
lines with empty `audio` maps; the narrator system reports zero voiced lines.
No TTS model output and no human recording is shipped.

**Fonts, audio library, code and writing:** unchanged terms; new writing is
original and project-owned. Glossary terms are folk vocabulary, not copied text.

**Research sources** are cited in `docs/research/RESEARCH_INDEX.md`; asset
provenance is detailed in `docs/provenance/ASSET_REGISTER.md`.

---

## 9. First collection additions (লোককথা 0.11.0)

**New room art:** `shak_angin`, `shak_kitchen`, `shak_ghar`, `shak_ghat` —
rendered by `tools/generate_cinematic_art.py` from the chapter's authored
hotspots, using the existing `village` and `marsh` palettes. Original
procedural work, no photographic or stock input, CC0 1.0 / project-owned.
Total room plates: 51.

**New covers:** `assets/textures/covers/folk_01..08.png` — procedurally drawn
800×450 mood plates by `tools/generate_episode_covers.py` (Pillow). Textless,
original, CC0 1.0 / project-owned. Titles and author credits are drawn by the
UI so they remain translatable.

**Source literature:** the eight chapters adapt public-domain works by Lal
Behari Day (d. 1894) and Rabindranath Tagore (d. 1941). No source text,
published translation, audiobook or film material is stored in the repository.
See `docs/research/RIGHTS_REGISTER.md`.

**Narration:** still no audio. `data/narration/folk_01.json` has 16 written
lines with empty audio maps.
