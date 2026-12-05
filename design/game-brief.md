# Game brief — WHO GOES THERE?

**One page.** Minimal rigor keeps this the concept document; the full design lives
in `GAME_DESIGN_DOCUMENT.md` and the story audit in `NARRATIVE_CONTINUITY.md`.

---

## Identity

- **Title:** WHO GOES THERE?
- **Studio:** Studio Mire
- **Version:** 0.7.0 (Chapters 1–8 playable)
- **Genre:** Psychological and supernatural horror
- **Perspective:** First-person fixed-camera point-and-click
- **Engine:** Godot 4.7.2, GDScript, GL Compatibility renderer
- **Platforms:** Windows PC (primary) and Android
- **Session shape:** one night shift, 15–40 minutes per chapter, 60–120 minutes
  for a full Chapter 1–8 run

## Premise

3:13 AM. Someone is knocking at the caretaker's door, and the phone buzzes with a
message from her own number. Across eight chapters the shift becomes an
investigation into a building that records its tenants: a removed third floor, a
maintenance level built a year before the building opened, a reused caretaker
number, and an entity that wears whoever the records admit.

## Pillars

1. **The building is the antagonist.** Horror comes from architecture, records
   and routine, not from gore or jump scares. The entity works through
   infrastructure first: phones, cameras, power, doors.
2. **Evidence before revelation.** Every supernatural claim is backed by a
   document, a photograph, a recording or a physical object the player can find
   and connect. Conclusions are earned, and a wrong conclusion is recoverable.
3. **The shift must go on.** Duties, puzzles and rounds create ordinary pressure
   that the supernatural interrupts. The player is always allowed to keep
   working, and no failure state ends the run.
4. **Restraint and accessibility.** Adjustable horror intensity, reduced
   flashing, readable bilingual text, opt-in hints, keyboard/mouse and touch.

## Creative references

*The House* (2019) and *The Mortuary Assistant* (2022) for pacing, ritualised
work, escalating domestic wrongness and the "one more room" pull. No assets,
characters, storylines or terminology are taken from either; all content is
original to this project.

## Development strategy

**Implementation-focused.** Build playable content on the existing data-driven
systems, prove it with the headless QA suite and rendered capture, and keep
documentation terse (FBGS `modes.rigor: minimal`) while holding the QA bar at
`qa.level: standard` with all `testing.strict` categories blocking. Prefer
extending `data/*.json` and reusing Phase 5–7 systems over new paradigms.

## Asset budget

**Free and appropriately licensed assets only.** No paid assets, paid APIs, or
copyrighted game artwork. Current position: all art and audio are generated
in-repo by `tools/generate_cinematic_art.py` and `tools/generate_audio.py`;
fonts are SIL OFL 1.1 (Cormorant Garamond, IBM Plex Mono, Share Tech Mono, Noto
Sans Bengali); no third-party runtime dependencies. See `ASSET_LICENSES.md`.

## Scope now

- Chapters 1–8 are complete and tested (2,379 QA checks).
- Chapters 9–10 and the definitive endings are **not started** and are the next
  production phase.
- No 3D migration, no engine change, no new gameplay paradigm without design
  review.

## Success test

A player finishes a chapter able to say what they found, what it contradicted,
and what they chose — and the building's next move follows from the records they
did or did not read.
