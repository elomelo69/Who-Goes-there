# লোককথা · LOK KOTHA

> **গল্প শেষ হলেও, ভয় শেষ হয় না।**
> *The story may end. The fear remains.*

A bilingual Bengali folk-horror anthology of cinematic point-and-click tales.
One night, one household, one wife who came back from the tank with dry feet.

**Version 1.0.0** · Godot 4.7.2 · Windows (`LokKotha.exe`) · fully offline

---

## Status

This repository was officially reset from *WHO GOES THERE?* to **Lok Kotha** on
2026-12-05. The apartment campaign is no longer an active product and its
systems, rooms, data and assets have been removed. Ordinary Git history is kept
for recovery only.

The first collection contains eight tales. **Exactly one is playable**:
*শাকচুন্নি — The Ghostly Wife*. The other seven are rights-cleared development
drafts and are labelled *in development* in the collection screen.

The current release is a complete, finishable 15–20 minute tale with three
endings, a working ritual, a listening trial, an interactive photograph, a
journal, bilingual UI/story text and a new save namespace. It is **text-narrated,
not voice-acted**; see [Known limits](#known-limits).

---

## The playable tale

A guest arrives at a village house in the rain. His daughter-in-law, Bhadra, is
not in her room. In the kitchen the hearth is hot with no wood; in the bedroom a
woman sits fastening conch bangles that pass through her fingers.

Gather what the house has shown you, set the three true signs in the ojha's
niche, find Bhadra inside the hollow of the banyan, and decide what the thing
wearing a wife's face is allowed to keep.

- Four painted locations: courtyard, kitchen, inner room, tank-ghat.
- Three clues and one key item (turmeric) gate the final test.
- Authored sign ritual replaces the removed apartment puzzle engine.
- Three endings: **The Thing in the Sari**, **The Village Is Right**,
  **Two Wives**.
- The ending screen records the ending in the collection profile.

---

## Collection and rights

| # | Tale | Author | Source | Year | Status |
|---|------|--------|--------|------|--------|
| 1 | শাকচুন্নি · The Ghostly Wife | Lal Behari Day | *Folk-Tales of Bengal* | 1883 | **playable** |
| 2 | মণিহারা · The Lost Jewels | Rabindranath Tagore | *Galpaguchchha* | 1898 | draft |
| 3 | ব্রহ্মদৈত্য · The Haunted Banyan | Lal Behari Day | *Folk-Tales of Bengal* | 1883 | draft |
| 4 | কঙ্কাল · The Skeleton | Rabindranath Tagore | *Galpaguchchha* | 1892 | draft |
| 5 | ছদ্মবেশী ভূত · The Impostor | Lal Behari Day | *Folk-Tales of Bengal* | 1883 | draft |
| 6 | ক্ষুধিত পাষাণ · The Hungry Stones | Rabindranath Tagore | *Galpaguchchha* | 1895 | draft |
| 7 | জীবিত ও মৃত · Living or Dead? | Rabindranath Tagore | *Galpaguchchha* | 1892 | draft |
| 8 | হাড়ের প্রান্তর · The Field of Bones | Lal Behari Day | *Folk-Tales of Bengal* | 1883 | draft |

All eight sources are public domain in Bangladesh and the USA on the recorded
basis. Lok Kotha writes its own Bengali adaptation and its own English
translation; no published translation is reproduced. Drafts have no executable
content and no recorded voice. See `ASSET_LICENSES.md` and
`data/lokkotha/collection.json` for the per-entry rights record.

---

## Run it

Requirements: Godot **4.7.2 stable** (the project was developed against the
Windows console build), no online services, no paid APIs.

```bash
# Import assets and scripts
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --editor --quit

# Play from source
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . --rendering-method gl_compatibility

# Release executable
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . \
  --export-release "Windows Desktop" builds/windows/LokKotha.exe
```

The exported binary is `builds/windows/LokKotha.exe`. It embeds its PCK and runs
without an installer or network connection.

### Controls

| Input | Action |
|-------|--------|
| Left click | Interact, advance narration, choose |
| Mouse hover | Reveal a hotspot and its name |
| `J` | Open the journal |
| `Esc` | Close an overlay / open pause |
| `F11` | Toggle fullscreen |
| Arrow keys / `Tab` | Move keyboard focus |

Settings expose separate **interface** and **story** languages, text size,
narration volume, ambience, SFX, reduce motion, reduce flashing and hotspot
visibility. Text-only narration always has a written subtitle; the listening
trial always has a written direction assist.

---

## Architecture

The reset deliberately kept the good bones and deleted the apartment game.

| System | Decision | Notes |
|--------|----------|-------|
| Narrative engine | **KEEP / UPGRADE** | Data-driven graph, now reads `data/lokkotha/chapters.json` |
| Loc + bilingual tracks | **KEEP / UPGRADE** | Independent UI and story languages |
| Narrator queue | **KEEP / UPGRADE** | Priority queue, ducking, replay, text fallback |
| AudioManager | **KEEP** | Buses, crossfades, UI presets; obsolete cues removed |
| RoomView / hotspots | **KEEP / UPGRADE** | One painted plate per room, authored rects |
| FolkDirector | **KEEP / UPGRADE** | Presence cues, variants, tension, listening trial |
| EnvironmentController | **UPGRADE** | Per-room state now persisted in the new save payload |
| SaveManager | **REBUILD** | `user://lok_kotha/`, checksum, `game: lok_kotha` |
| Apartment horror systems | **REMOVE** | Director, entity, psychology, tasks, evidence, CCTV, electrical, mimic, puzzle engine |
| Main menu / collection | **REBUILD** | Folk-only; no archive or chapter select of the old game |

Autoloads: `Loc`, `Settings`, `Audio`, `GameState`, `Narrative`,
`EnvironmentController`, `SaveManager`, `Router`, `Narrator`, `FolkDirector`,
`Episodes`.

### Data map

```
data/lokkotha/
  collection.json          eight entries, rights, status, covers
  chapters.json            the one executable tale
  items.json               turmeric
  localization/{en,bn}.json
  stories/folk_01/
    story.json             28 nodes, 3 endings
    rooms.json             4 rooms, hotspots, exits
    narration.json         29 narrator lines (bn + en)
    presence.json          directional cues
    listen.json            three-round wall trial
    memories.json          interactive photograph
    signs.json             five options, three correct
    variants.json          room states
    events.json            authored room events
    environment.json       per-room light/damp/flicker
```

No runtime content outside `data/lokkotha/` is loaded. The old `data/`
directories were deleted.

### Saves

- Root: `user://lok_kotha/`; slots `saves/tale_01.json`, `saves/autosave.json`.
- Profile: `user://lok_kotha/profile.json` (endings, bookmarks).
- Envelope: `game: "lok_kotha"`, `version: 1`, `schema: 3`, SHA-256 payload.
- Foreign or tampered saves are rejected. There is **no migration** from
  *WHO GOES THERE?* saves.
- Environment state is part of the payload, so an opened window stays open.

---

## Verification

```bash
# 198 headless content/integration checks
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . tests/qa.tscn

# 15 rendered captures of every room and interface
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . \
  --rendering-method gl_compatibility --resolution 1600x900 tests/capture.tscn \
  -- --out=res://artifacts/screenshots

# Render performance, cycling all four rooms
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . \
  --rendering-method gl_compatibility tests/perf.tscn
```

The QA suite covers every story link, room destination, localization key
(literal and data), resource reference, save/load/tamper/foreign rejection, the
sign ritual, and all three endings through the real narrative engine.

See `TEST_REPORT.md` for measured results and limitations.

---

## Known limits

- **No recorded Bengali or English voice-over.** The narrator is a text subtitle
  system with timing, priority, ducking and replay; `Narrator.has_voice()` is
  false for both languages. The code path for recorded lines exists, but no
  audio exists in this build.
- The environments are **painted cinematic plates**, not real-time 3D. There is
  no walkable first-person camera and no photoreal 3D claim.
- Seven collection entries are **drafts**. They have no rooms, story graphs or
  playable content.
- The Android preset remains configured but was **not built or device-tested**
  in this pass. Windows is the verified target.
- Images were produced with an image-generation model for this project; they are
  original assets, not photographs or scanned paintings.
- The project is offline by design. There is no telemetry, account, store or
  online dependency.
