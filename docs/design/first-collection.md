# First collection — design record

Version 0.11.0 · branch `phase-reimagined/folk-horror`

## Collection shape

Eight chapters, fixed order, adapted from public-domain sources. The player
enters through **Collection of Tales**, picks a chapter, and plays it
independently. Chapter 1 is complete; Chapters 2–8 are structured drafts that
are visible, credited and labelled **IN DEVELOPMENT**, but have no play button.

| # | Chapter | Author | Classification |
| --- | --- | --- | --- |
| 01 | শাকচুন্নি · The Ghostly Wife | Lal Behari Day | Traditional folklore |
| 02 | মণিহারা · The Lost Jewels | Rabindranath Tagore | Literary adaptation |
| 03 | ব্রহ্মদৈত্য · The Haunted Banyan | Lal Behari Day | Traditional folklore |
| 04 | কঙ্কাল · The Skeleton | Rabindranath Tagore | Literary adaptation |
| 05 | ছদ্মবেশী ভূত · The Impostor | Lal Behari Day | Traditional folklore |
| 06 | ক্ষুধিত পাষাণ · The Hungry Stones | Rabindranath Tagore | Literary adaptation |
| 07 | জীবিত ও মৃত · Living or Dead? | Rabindranath Tagore | Literary adaptation |
| 08 | হাড়ের প্রান্তর · The Field of Bones | Lal Behari Day | Traditional folklore |

## Chapter 1 — শাকচুন্নি

**Player role:** the Brahmin's mother, who has one night to decide whether the
woman in her courtyard is her son's wife.

**Rooms (4):** courtyard (`shak_angin`), kitchen (`shak_kitchen`), inner room
(`shak_ghar`), tank ghat (`shak_ghat`).

**Clues (3):** a scorched footprint by the hearth (`shk_clue_foot`); a bowl put
back on a shelf no one could reach (`shk_clue_arm`); a reflection that arrives
late (`shk_clue_mirror`). Each clue is inspectable in Bengali and English and
sets its own flag.

**Item:** turmeric (`turmeric`, flag `shk_has_turmeric`), taken from the kitchen
once its shelf is understood.

**Puzzle:** `p_shak_signs`, a toggle puzzle on the kitchen wall. Three hanging
leaf bundles must be cut in the order the three signs were found; the answer is
`[0, 1, 2]` and the reward flag is `shk_signs_done`. The puzzle is not a lock on
the plot — it is the household's own protective charm, and solving it changes
what the mother is willing to say out loud.

**Hidden wife:** the tree at the ghat (`shk_tree`) opens the hollow and sets
`shk_hollow_known` and `shk_wife_found`. Without this, the mother has no witness.

**Confrontation:** the gated test (`shk_test`) is only enabled when all three
clues, turmeric, the solved charm and the hidden wife are present. Accusing
without the test is always available and leads to the wrong ending.

**Endings (3):**
- `shk_exposed` — the turmeric test is complete; the shakchunni is named and the
  wife restored. The last line admits the door still opens at night.
- `shk_wrong` — the accusation is made early; the household breaks and the
  wrong woman is driven out.
- `shk_bargain` — the mother chooses not to decide; the household keeps two
  wives and the village keeps its story.

**Narration:** 16 written lines, bilingual, with six used as scene voice-over
(opening, the tree, the test, and the three endings) and the rest reserved for
the voice-production pass. Audio maps are intentionally empty.

## Chapters 2–8 drafting standard

Each entry in `data/episodes/drafts.json` carries: logline, themes, source work
and URL, acts with scenes, locations, an interaction or puzzle idea, planned
endings, and a production note. The draft must be convertible into the same
narrative JSON schema Chapter 1 uses without changing the engine.

## UI rules

1. Adaptations are listed before the archive; the archive is clearly separate.
2. Every card shows author, source title, year and public-domain status.
3. Classification chips are explicit: **TRADITIONAL FOLKLORE** or
   **LITERARY ADAPTATION**. Nothing claims a story is a true event.
4. Playable chapters get an **ENTER TALE** button; drafts get **IN DEVELOPMENT**
   and no button.
5. The archive cards keep their original titles and progression.
6. Progression, endings and saves are per chapter; entering Chapter 1 never
   touches archive progress.

## Data and tools

- `data/episodes/catalog.json` — collection registry (schema 2).
- `data/episodes/drafts.json` — seven structured outlines.
- `tools/build_folk_collection.py` — idempotent writer for rooms, puzzle,
  chapter registration and 70 bilingual localization keys.
- `tools/generate_cinematic_art.py` — rooms, including `draw_folk_prop` for
  matkas, chulha, tulsi, niche, conch, banyan, tank and hanging charms.
- `tools/generate_episode_covers.py` — eight textless 800×450 covers.

## Open design work

- Chapters 2–8 need scene-by-scene node graphs, puzzles and endings.
- No Bengali voice actor has recorded the 16 Chapter 1 lines.
- Chapter 1's canonical ending is data-complete and tested by flag gating, but
  the automated click driver only reaches `shk_wrong`; no human has played the
  full canonical route yet.
