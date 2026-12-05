# Session checkpoint — WHO GOES THERE?

**Updated:** 2026-12-05
**Branch:** `phase-7/descent-into-madness`
**Stage:** Production (`production/stage.txt`)
**Version:** 0.7.0

## State

Phase 7 (Chapters 6–8, "The Descent into Madness") is implemented, tested and
pushed; CI is green. The working tree additionally contains the FBGS framework
integration (`.freebuff/`, `.agents/skills`, `docs/`, `studio-tests/`,
`design/registry`, `project.yaml`, `FBGS.md`, this file).

## What exists

- Chapters 1–8 playable, 38 rooms, 150 Chapter 6–8 nodes (2,379 QA checks).
- Systems: narrative engine, entity director, puzzles, electrical board,
  mimicry/identity, evidence conclusions, sequences, CCTV, save v2, EN/BN.
- Docs: README, ROADMAP, DEVELOPMENT_LOG, GAME_DESIGN_DOCUMENT, TEST_REPORT,
  ASSET_LICENSES, LOCAL_TESTING_GUIDE, NARRATIVE_CONTINUITY.

## Next

- Phase 8 production work: Chapters 9–10 are not started by design.
- Framework follow-ups: decide whether cinematic art/audio should move under
  FBGS asset conventions, and whether to adopt `design/gdd/` authoring.
- FBGS steps 1–3 complete (framework, config, team). Step 4 (adopt) complete: adoption plan written, no blocking gaps at minimal tier.

## Verify

```bash
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . tests/qa.tscn
```
