# Adoption Plan — WHO GOES THERE?

> **Generated:** 2026-12-05
> **Branch:** `phase-7/descent-into-madness` (HEAD `9b2c57f`)
> **Project phase:** Production (configured in `project.yaml` and `production/stage.txt`; observed artifacts agree)
> **Engine:** Godot 4.7.2, GDScript, GL Compatibility
> **Workflow tier:** `minimal` (from `modes.rigor: minimal`)
> **Template version:** v1.0+ (FBGS 1.2.0)

Work through these steps in order. Re-run `/adopt` anytime to re-check.

---

## 1. Detected stage

**Production.** Configured and observed stages agree.

Observed evidence:
- 45 GDScript files under `scripts/`, 18 autoloads, 11 scenes, 25 data files, 10 chapters' worth of content through Chapter 8.
- Chapters 1–8 playable; 38 rooms; 150 Chapter 6–8 narrative nodes; 32 puzzles.
- Headless QA suite: **2,379 checks, 0 failures** (last run 2026-12-05).
- CI: `.github/workflows/ci.yml` (QA, audio, boot smoke, screenshots, Windows export).
- Version 0.7.0; save schema v2 with v1 migration.

Stage confidence: **PASS**.

## 2. Artifact inventory

Present:
- Source: `scripts/` (autoload, core, game, ui), `scenes/`, `assets/`, `data/` (10 subsystems), `tools/`, `tests/`.
- Docs: `README.md`, `ROADMAP.md`, `DEVELOPMENT_LOG.md`, `GAME_DESIGN_DOCUMENT.md`, `TEST_REPORT.md`, `ASSET_LICENSES.md`, `LOCAL_TESTING_GUIDE.md`, `NARRATIVE_CONTINUITY.md`.
- Narrative: `data/narrative/`, `data/residents/`, `data/evidence/`.
- Infrastructure: `docs/architecture/tr-registry.yaml` (empty), `docs/engine-reference/godot/VERSION.md`, `production/stage.txt`, `project.yaml`.
- Studio: `.freebuff/`, `.agents/skills/` (FBGS, integrated 2026-12-05), `design/game-brief.md`, `design/team-configuration.md`.

Absent (expected at this tier — not gaps):
- `design/gdd/*.md` (0), `design/gdd/systems-index.md`, `docs/architecture/adr-*.md` (0), `production/epics/` stories (0).
- `docs/architecture/control-manifest.md`, `production/sprint-status.yaml`.

## 3. Format compliance (minimal tier)

At `workflow: minimal`, only the engine-reference row is audited as a gap; GDDs, ADRs, UX specs, epics, sprint plans, control manifest and TR registry are **not on the minimal path**.

- v1.0 migration check: not needed — `project.yaml` exists and legacy files mirror it (`migrate-v1-config.sh --dry-run` → exit 0).
- Engine reference: present and pinned to the installed editor (4.7.2).
- `tr-registry.yaml`: present but empty (`requirements: []`). Not a gap at this tier; becomes useful if rigor is raised.
- No blocking or high gaps at this tier.

## 4. Systems inventory (observed)

Autoloads (18): Loc, Settings, Audio, GameState, Narrative, HorrorDirector, EntityController, PsychologicalSystem, EnvironmentController, ShiftTasks, EvidenceManager, CCTVSystem, SaveManager, ElectricalSystem, PuzzleEngine, MimicSystem, HorrorSequences, Router.

Core systems: narrative engine (data-driven nodes/conditions/effects/choices/flags), horror director (seeded, intensity bands, cooldowns), entity controller (8 behaviours, 4 guises), psychological system (pressure, anchors, unreliable observations), electrical system (10 circuits, 32A board), puzzle engine (32 puzzles, 8 widget families), mimic/identity system, evidence journal (connections, conclusions, resident profiles), CCTV system, inventory (inspection, rotation, combining), save/load (v2, atomic, checksums), localization (EN/BN, 511 keys, full parity), settings (intensity, reduced flashing, volume, touch).

Chapters: 1–8 (Chapter 1 prologue 74 nodes/6 endings; Ch.2 86/3; Ch.3 68/5; Ch.4 49/3; Ch.5 33/4; Ch.6 50/4; Ch.7 50/4; Ch.8 50/4). Chapters 9–10 not started (by design).

## 5. Critical defects, incomplete features, technical debt (observed)

No critical defects: QA 2,379/0; audio validation 54/54; Windows export verified.

Incomplete / pending (from ROADMAP, carried honestly):
- Human visual, audio and device review of rooms, entity, CCTV, mix.
- Native-speaker Bengali review and line-break tuning.
- Android signed build and device matrix.
- Store page, content warning card, trailer capture.
- Door/monitor/entity entrance animation pass.
- Expanded save slots with thumbnails; room map / physical evidence wall.
- Controller navigation for overlays.
- Chapters 9–10 and definitive endings (next production phase, by design).

Backlog (small, deferred):
- Clear cached theme resources on shutdown (ObjectDB exit warning).
- Replace sanity-collapse `call_deferred` with a queued transition.
- `--qa` command-line flag (run suite without a separate scene).
- Chapter card skip on input, not only timeout.
- Per-room ambience randomisation.

Optional (only if rigor is raised):
- Empty `tr-registry.yaml`; no ADRs/GDDs. Adopting fuller rigor would require `/map-systems`, `/architecture-review`, `/create-control-manifest`.

## 6. Migration plan (minimal tier)

No blocking or high items. Plan is intentionally short at this tier.

Optional, in order, only if adopting fuller rigor:
1. Raise `modes.rigor` to `standard` (or `full`) in `project.yaml`.
2. Run `/map-systems` to create `design/gdd/systems-index.md`.
3. Run `/architecture-review` to bootstrap `tr-registry.yaml`.
4. Run `/create-control-manifest`.
5. Re-run `/adopt` to verify.

Otherwise, continue production work on the brief's build order.

## 7. Recommended next steps

1. Cut `phase-8/...` from `phase-7/descent-into-madness` and begin Chapters 9–10 (strongest revelations reserved).
2. Human playtest/visual/audio/Bengali pass on Chapters 1–8.
3. Android export + device matrix; store page and content warning.
4. Keep QA green (2,379 checks) and add coverage for any new chapter content.
5. Optionally raise rigor and bootstrap GDDs/ADRs/TR registry.

## 8. What was not changed

No gameplay, system, data or scene changes. This audit added `docs/adoption-plan-2026-12-05.md` and a short FBGS note to `ROADMAP.md`. Framework config from FBGS steps 1–3 remains uncommitted. QA baseline unchanged: 2,379 checks, 0 failures.