# WHO GOES THERE? — project instructions

This file is loaded in every session. It does two things: it routes studio
requests to Freebuff Game Studio (FBGS), and it records the conventions this
repository already had before FBGS was added.

---

## 1. Freebuff Game Studio

The studio is vendored in `.freebuff/` from
[Freebuff-Game-Studio](https://github.com/elomelo69/Freebuff-Game-Studio)
(fork of Claude Code Game Studios, MIT — see `.freebuff/LICENSE`). Read
`FBGS.md` for the full guide.

- **Roles** are skills named after the CCGS agents: `producer`,
  `creative-director`, `game-designer`, `lead-programmer`,
  `gameplay-programmer`, `qa-lead`, `godot-specialist`, and 42 more.
- **Workflow steps** are skills named after the CCGS commands: `brainstorm`,
  `design-system`, `gate-check`, `dev-story`, `code-review`, `perf-profile`,
  `release-checklist`, and so on.
- Skills live in `.freebuff/skills/` and are exposed through `.agents/skills/`.
  On this Windows host `.agents/skills` is a **real directory mirror** of
  `.freebuff/skills` (no symlink), so refresh it after changing the framework.

When the user writes `FBGS: <role>` or `/fbgs`, names a role, or asks for
studio work:

1. Load the `fbgs` skill with the skill tool (or the named role skill directly)
   before replying.
2. Announce the acting role in one line, then follow that skill and `FBGS.md`.
3. The CCGS docs in `.freebuff/docs/` are authoritative — do not invent studio
   process from memory.
4. Resolve config with
   `bash .freebuff/hooks/yaml-helper.sh resolve_config --keys <keys>`; the
   project config is `project.yaml`.
5. Only `researcher-web` is a spawnable subagent here. Everything else is done
   in this conversation by loading the right skill.
6. File-writing approval rules in a role protocol still apply. This project's
   owner has authorized normal implementation work requested in a turn; ask when
   a change is destructive, touches release/publishing, or rewrites authored
   content the user did not name.

---

## 2. Project facts

- **Game:** WHO GOES THERE? — first-person fixed-camera psychological horror,
  Windows PC + Android.
- **Engine:** Godot 4.7.2 stable, GDScript, GL Compatibility renderer. Do not
  migrate to Forward+, 3D, or another engine.
- **Data-driven:** narrative nodes, rooms, puzzles, sequences, evidence,
  electrical circuits, localization and horror environments are JSON under
  `data/`. Gameplay code reads data; prefer editing data over hardcoding.
- **Bilingual:** every player-facing string exists in
  `data/localization/en.json` and `bn.json`. Parity is enforced by QA — never
  add an English-only key.
- **Art and audio are generated in-repo** by `tools/generate_cinematic_art.py`
  and `tools/generate_audio.py`. Do not add paid or third-party game assets.
- **Save compatibility:** bump `SaveManager.SAVE_VERSION` only with a migration
  that loads older saves; `tests/qa_runner.gd` covers it.

## 3. Commands (Windows, Git Bash)

```bash
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --editor --quit   # import
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . tests/qa.tscn     # QA, exit 0 only at 0 failures
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . --rendering-method gl_compatibility tests/capture.tscn -- --out=res://artifacts/screenshots
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --path . --rendering-method gl_compatibility tests/perf.tscn
"/f/coding/Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" builds/windows/WhoGoesThere.exe
```

Python tools run with `PYTHONIOENCODING=utf-8`; write scripts to a file rather
than long heredocs. Long writes hit the output limit — split generated content
into modules under `tools/`.

## 4. Working conventions

- Branch per phase (`phase-N/name`) off the last verified development branch;
  never reset or rewrite `main`.
- Do not weaken or delete QA assertions to get a pass. If a count changes, raise
  it to the new authored total and explain why.
- Keep every completed phase's content and routes intact; later chapters must
  not invalidate earlier endings.
- Update the seven project documents (`README.md`, `ROADMAP.md`,
  `DEVELOPMENT_LOG.md`, `GAME_DESIGN_DOCUMENT.md`, `TEST_REPORT.md`,
  `ASSET_LICENSES.md`, `LOCAL_TESTING_GUIDE.md`) when a phase changes what they
  describe, and keep `NARRATIVE_CONTINUITY.md` current for story work.
- Report what was actually run and what was not; do not claim visual or audio
  verification that did not happen.

---

## 5. Framework provenance and maintenance

- Vendored from `elomelo69/Freebuff-Game-Studio` at commit `c008841`
  (2026-10-20), framework version 1.2.0, MIT, copyright Donchitos. The license
  text is at `.freebuff/LICENSE`; attribution is also recorded in
  `ASSET_LICENSES.md`.
- `.freebuff/` is generated upstream from CCGS `.claude/`. **Do not hand-edit
  generated skills** — change the framework in its own repository, then copy
  the regenerated `.freebuff/` and mirror it to `.agents/skills`.
- The upstream `.claude/` source tree is deliberately **not** vendored here, so
  `scripts/fbgs.py check` (which asserts a symlink and drift against `.claude`)
  is not the validator for this install. Validate structure directly: every
  directory under `.agents/skills` has a `SKILL.md`, its frontmatter `name`
  matches the directory, its `description` is non-empty, and no ported skill
  still references `.claude` paths.
- `python3 scripts/fbgs.py sync --source <CCGS checkout>` still works if a full
  CCGS checkout is provided later; it will replace the `.agents/skills` symlink
  logic, so re-create the directory mirror afterwards on Windows.
- Freebuff does not run the CCGS hooks automatically. Everything under
  `.freebuff/hooks/` is callable on demand only; `update-check.sh` is the one
  script that makes a network request (GitHub releases API) and is not invoked
  by any session or skill.

---

## 6. Studio configuration (effective)

`project.yaml` is the source of truth; `design/game-brief.md` holds the concept
facts that have no schema key (perspective, references, asset budget,
implementation-first strategy).

| Setting | Value |
|---|---|
| Project | WHO GOES THERE? 0.7.0, `genre: Psychological Horror`, `kind: game`, `stage: Production` |
| Engine | Godot 4.7.2 stable (`4.7.2.stable.official.ed1daf0bf`), GDScript, Compatibility renderer, Godot Physics 2D |
| Specialists | `godot-specialist` (primary/UI), `godot-gdscript-specialist` (code), `godot-shader-specialist` (shaders) — no Unity or Unreal specialists |
| Platforms | PC + Mobile; keyboard/mouse primary, touch partial, no gamepad, no multiplayer/online |
| Rigor | `minimal` (terse docs, solo review, coarse stories) |
| QA | `qa.level: standard`, all five `testing.strict.*` categories `true` — rigor must not lower the game's test bar |
| Naming | GDScript conventions: PascalCase classes, snake_case functions/variables/files, SCREAMING_SNAKE constants, past-tense signals |
| Accessibility | `standard` |
| Performance | 60 fps target, 16.67 ms budget, `enforce: warn` |
| Commands | `test`: `godot --headless --path . tests/qa.tscn` · `build`: Windows export preset · `run`: gl_compatibility |

**Engine pin:** `docs/engine-reference/godot/VERSION.md` records the installed
editor (4.7.2). Godot specialist roles must read that file before proposing
version-qualified APIs.

**Rule paths adapted to this repository.** CCGS rules are path-scoped with
`paths:` frontmatter. The vendored copies now also match this project's layout:

| Rule | Added globs |
|---|---|
| `gameplay-code.md` | `scripts/game/**` |
| `engine-code.md` | `scripts/core/**`, `scripts/autoload/**` |
| `ui-code.md` | `scripts/ui/**`, `scenes/ui/**` |
| `data-files.md` | `data/**/*.json` |
| `narrative.md` | `data/narrative/**`, `data/localization/**`, `data/evidence/**`, `data/residents/**` |
| `design-docs.md` | `design/**`, `GAME_DESIGN_DOCUMENT.md`, `NARRATIVE_CONTINUITY.md` |
| `test-standards.md` | `tools/validate_*.py` |
| `skill-authoring.md` | `.agents/skills/**` |
| `scene-files.md`, `shader-code.md`, `test-standards.md` | already matched `**/*.tscn`, `**/*.tres`, `**/*.gdshader`, `tests/**` |

These are **local adaptations** to these generated copies. Re-apply them after
re-vendoring `.freebuff/rules/` from the framework repository.

**Unity / Unreal are not enabled.** `engine.name` is Godot, `specialists` names
only Godot roles, and this project has no Unity/Unreal directory layout or
build pipeline. Their role skills remain vendored but are out of scope; do not
propose Unity, Unreal, C#, or GDExtension work for this game.

---

## 7. Studio team configuration

The 25 prioritized roles and how they map to this project's architecture and
creative direction are documented in `design/team-configuration.md`. Read it
before acting as any role.

- **Collaboration is sequential**, not parallel: roles are skills loaded in this
  conversation. Only `researcher-web` is a spawnable helper. Do not claim that
  role skills run as independent parallel agents.
- **Producer** owns phase coordination, milestone tracking, risk, and the
  handoff order between roles.
- **QA lead** is the verification gate before any milestone completion: run
  `godot --headless --path . tests/qa.tscn` and report the actual result.
- **Out of scope:** Unity/Unreal roles, `godot-csharp-specialist`,
  `godot-gdextension-specialist`, and experimental agent teams. Do not propose
  them.
- Preserve the existing instructions in sections 1–6; this section adds to them.
