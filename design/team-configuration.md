# Team configuration — WHO GOES THERE?

**Scope:** configures the vendored FBGS role skills for this project. It does not
add new roles, change game code, or alter QA. Source of truth for settings is
`project.yaml`; concept facts are in `design/game-brief.md`; architecture and
narrative live in `GAME_DESIGN_DOCUMENT.md` and `NARRATIVE_CONTINUITY.md`.

## 1. Collaboration model (Freebuff Desktop reality)

- **Roles are skills, not agents.** Each role is a skill under
  `.freebuff/skills/<name>/` (mirrored to `.agents/skills/`). Load it with the
  skill tool, announce the role in one line, then work in this conversation.
- **Only `researcher-web` is a spawnable helper.** There are no independent
  parallel agents, no separate context windows, no per-role token budgets, and
  no automatic hook execution. The CCGS docs that mention spawning agents or
  agent teams describe Claude Code features that do not run here.
- **Collaboration is sequential.** For a large task, chain roles in order and
  hand each one a short brief: `narrative-director → writer →
  gameplay-programmer → code-review → qa-lead`. Collect each result before
  starting the next dependent step. Independent lookups (e.g. two unrelated
  file reads) may still be batched.
- **`team-*` and orchestration skills** that "spawn" directors in Claude Code
  run their phases sequentially here, one role at a time, in the order the
  skill lists.
- **No unilateral cross-domain edits.** A role may only modify files in its
  domain unless explicitly delegated by the producer or the relevant director.
- **Approval rules still apply.** Role protocols that say "ask before writing"
  keep that rule; this project's owner has authorized normal implementation
  work requested in a turn, but destructive, release, or authored-content
  rewrites still need confirmation.

## 2. Active role roster (prioritized)

Tier 1 — Leadership (creative/technical/production authority):

| Role | Domain | Project-specific responsibility |
|---|---|---|
| `producer` | Production management | Owns phase coordination, milestone tracking, risk, scope, and the sequential handoff between roles. Decides what runs next and when a phase is ready for QA. |
| `creative-director` | High-level vision | Guards the four pillars in `design/game-brief.md` (building is antagonist; evidence before revelation; shift must go on; restraint/accessibility). Resolves tone and pillar conflicts. |
| `technical-director` | Technical vision | Architecture decisions, engine version (4.7.2), data-driven systems, performance strategy, export templates. |

Tier 2 — Department leads:

| Role | Domain | Project-specific responsibility |
|---|---|---|
| `game-designer` | Game design | Mechanics, progression, puzzle logic, chapter structure, chapter outcomes. |
| `lead-programmer` | Code architecture | System design, code review, API design, refactoring across `scripts/`. |
| `art-director` | Visual direction | Style guide, generated-art standards, UI/UX direction, hotspot alignment. |
| `audio-director` | Audio direction | Sound palette, ambience layering, audio implementation strategy. |
| `narrative-director` | Story and writing | Story arcs, character design, dialogue strategy, continuity with `NARRATIVE_CONTINUITY.md`. |
| `qa-lead` | Quality assurance | Test strategy, bug triage, release readiness, regression planning. **Verification gate before any milestone completion.** |
| `release-manager` | Release pipeline | Build management, versioning, changelogs, export, rollbacks. |
| `localization-lead` | Internationalization | EN/BN string externalization, translation pipeline, locale testing, parity enforcement. |

Tier 3 — Specialists:

| Role | Domain | Project-specific responsibility |
|---|---|---|
| `systems-designer` | Systems design | Specific mechanic implementation, formulas, loops (electrical board, evidence connections, mimicry). |
| `level-designer` | Level design | Room layouts, pacing, encounter design, flow, navigation validity. |
| `gameplay-programmer` | Gameplay code | Feature implementation in `scripts/game/`, `scripts/autoload/`. |
| `ai-programmer` | AI systems | Entity director behaviour, stalking/mimicry state machines. |
| `technical-artist` | Tech art | Shaders, VFX, generated art pipeline, optimization. |
| `sound-designer` | Sound design | SFX design docs, audio event lists, mixing notes. |
| `writer` | Dialogue/lore | Dialogue, lore entries, resident profiles, documents. |
| `ux-designer` | UX flows | User flows, wireframes, accessibility, input handling (mouse + touch). |
| `ui-programmer` | UI implementation | UI framework, screens, widgets, data binding in `scripts/ui/`, `scenes/ui/`. |
| `qa-tester` | Test execution | Test cases, bug reports, checklists; runs `tests/qa.tscn`. |
| `performance-analyst` | Performance | Profiling, optimization recommendations, memory analysis, leak detection. |
| `devops-engineer` | Build/deploy | CI/CD, build scripts, version control workflow, GitHub Actions. |
| `accessibility-specialist` | Accessibility | Reduced flashing, readable text, remapping, text scaling, intensity controls. |

Engine specialists (Godot only — Unity and Unreal roles are vendored but out of scope):

| Role | Domain | Project-specific responsibility |
|---|---|---|
| `godot-specialist` | Godot 4 | Node/scene architecture, signals, resources, export presets, UI with Control nodes. Primary/UI specialist. |
| `godot-gdscript-specialist` | GDScript | Static typing, design patterns, signals, coroutines, performance. Code specialist. |
| `godot-shader-specialist` | Shaders/rendering | Godot shading language, visual shaders, particles, post-processing. |

## 3. Role selection guidance

- **Architecture or engine question** → `godot-specialist`, escalating to `technical-director` for version/addon decisions.
- **GDScript implementation** → `godot-gdscript-specialist` for patterns, then `gameplay-programmer` for feature code.
- **New mechanic or system** → `game-designer` → `systems-designer` → `gameplay-programmer`.
- **New room/chapter content** → `level-designer` → `narrative-director` → `writer`.
- **Visual work** → `art-director` → `technical-artist`.
- **Audio work** → `audio-director` → `sound-designer`.
- **UI work** → `ux-designer` → `ui-programmer`, validated by `godot-specialist`.
- **Story/lore** → `narrative-director` → `writer`, gated by `ND-CONSISTENCY`.
- **Performance concern** → `performance-analyst` with `godot-specialist`.
- **Build/release** → `devops-engineer` → `release-manager`.
- **Accessibility** → `accessibility-specialist` with `ux-designer`.
- **Localization** → `localization-lead` with `writer`.

## 4. Sequential collaboration protocol

1. **Producer opens the phase.** States scope, risks, and the ordered list of roles needed. Sets the handoff order.
2. **Each role loads its skill**, announces itself in one line, and does its work within its domain.
3. **Handoff brief** (3–6 lines): what was decided, what files changed, what the next role needs, open questions.
4. **Directors gate when applicable.** Under `modes.review_mode: solo` (current, from `modes.rigor: minimal`), director gates are skipped; `team-narrative` still runs `ND-CONSISTENCY`. Raise rigor to `standard`/`full` to enable gates — see `settings-guidance.md`.
5. **QA lead closes the phase.** Runs the QA suite and reports verdict before milestone completion. No milestone is marked complete without QA lead sign-off.

### Standard chains

- **New chapter (content):** `producer → creative-director → narrative-director → level-designer → writer → gameplay-programmer → ui-programmer → qa-tester → qa-lead`
- **New mechanic (system):** `producer → game-designer → systems-designer → technical-director → gameplay-programmer → code-review → qa-tester → qa-lead`
- **Visual/audio pass:** `art-director/technical-artist` or `audio-director/sound-designer` → `performance-analyst` → `qa-lead`
- **Release:** `devops-engineer → release-manager → qa-lead`

## 5. Producer responsibilities

- Coordinate development phases and milestone tracking.
- Own scope, risk, and change propagation across domains (coordination rule 4).
- Set the sequential handoff order and brief each role.
- Escalate conflicts: design conflicts to `creative-director`, technical to `technical-director`.
- Decide when a phase is ready for QA; do not mark complete without QA lead sign-off.
- Keep `production/session-state/active.md` and the seven project documents current.

## 6. QA lead responsibilities

- Define test strategy and regression planning for the phase.
- Verify before milestone completion: run `godot --headless --path . tests/qa.tscn` (exit 0, zero failures) and any targeted checks.
- Triage bugs and block completion on critical defects.
- Preserve the existing QA bar: `qa.level: standard`, all five `testing.strict.*` categories blocking. Minimal rigor must not lower it.
- Report what was actually run and what was not; never fabricate or weaken assertions.

## 7. Out of scope

- Unity and Unreal role skills are vendored for completeness but must not be proposed for this project. `engine.name` is Godot, `specialists` names only Godot roles, and there is no Unity/Unreal layout or build pipeline.
- `godot-csharp-specialist` and `godot-gdextension-specialist` are not used: this project is GDScript-only with no C#/.NET or native extension. Do not propose them without `technical-director` sign-off.
- Agent teams (experimental, multi-session) are not enabled. Do not propose them as a default workflow.

## 8. Guardrails

- Preserve existing development instructions in `AGENTS.md` sections 1–5 and `project.yaml`; this document adds to them, it does not replace them.
- Keep `modes.rigor: minimal` unless scope genuinely warrants raising it (see `settings-guidance.md`).
- Keep QA at `qa.level: standard` with all `testing.strict.*` true.
- All player-facing strings remain bilingual (EN/BN); parity enforced by QA.
- No paid assets, paid APIs, or copyrighted game artwork (see `design/game-brief.md` asset budget).
- Do not begin Chapters 9–10 during Phase 7; strongest revelations are reserved for the next production phase.
- Do not weaken, skip, or fabricate QA assertions.

## 9. References

- `AGENTS.md` — routing, project facts, commands, conventions, framework provenance.
- `project.yaml` — effective settings (engine, specialists, QA, naming, performance).
- `design/game-brief.md` — concept facts, pillars, references, asset budget.
- `GAME_DESIGN_DOCUMENT.md` — architecture and systems.
- `NARRATIVE_CONTINUITY.md` — story audit and chapter handover.
- `.freebuff/docs/agent-roster.md` — full CCGS roster.
- `.freebuff/docs/coordination-rules.md` — vertical delegation, conflict resolution.
- `.freebuff/docs/director-gates.md` — gate IDs and review modes.