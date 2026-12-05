# GAME DESIGN DOCUMENT

**WHO GOES THERE?**
First-person, fixed-camera psychological and supernatural horror
Studio Mire — v0.6.0 (Phases 1–6)

---

## 1. Vision

A quiet apartment at 3:13 AM becomes the entire world. Later, the whole building becomes the shift: a caretaker's desk, four camera feeds, a sealed flat and a version of your life that someone else is already living.

The game is about **the moment before certainty** — the seconds between a knock and an answer, when the mind builds a visitor out of plumbing, rain and imagination. It is not about monsters jumping out of cupboards. It is about the slow realisation that the space you trust has been rearranged, and that you cannot prove it.

### Pillars

1. **Domestic uncanny.** Horror lives in ordinary objects: a clock that will not move, a photograph with one extra figure, a fridge that hums a note too low.
2. **The door as a decision.** The central interaction is not fighting; it is deciding whether to open, speak, barricade or wait. Every ending is an answer to that question.
3. **Text as texture, space as pressure.** Prose still carries the voice, but fixed-camera rooms, layered plates, light state and what moves at the edge of the frame do the spatial work. Neither layer is a visual novel backdrop.
4. **Consequence without a scoreboard.** Sanity is hidden. Flags are silent. The player feels the drift rather than reading a meter.
5. **Restraint.** Crimson is an accent, not a palette. Grain is a texture, not a filter. Silence is a sound.

### Audience and tone

Players of *Layers of Fear*, *Stories Untold*, *The House Abandon*, *Paratopic* and analog-horror short fiction. Session length for the prologue: 15–25 minutes per route. Content: psychological distress, isolation, bodily unease, implied violence. No gore, no sexual content, no jump-scare dependency.

---

## 2. Story — Prologue: "Someone at the Door"

### Premise

The protagonist wakes at 3:13 AM to knocking. Their phone shows a message from **their own number**: *"Don't open the door. It's already inside."* The apartment is familiar in layout and wrong in detail. The corridor is longer on each return. The photographs include someone who was not there. The clock never advances.

### Structure

The prologue is a hub-and-spoke graph around six rooms, with the front door as the pressure point.

```
wake → knock → corridor/hub
         ├── bedroom (phone, mirror, photos, clock, wardrobe, window)
         ├── living room (TV, window, photographs, sofa, lamp, record)
         ├── kitchen (fridge, drawer, sink, mugs, bulb)
         ├── bathroom (mirror, cabinet, tub, tap)
         ├── corridor (light, clock, service door; visit-count events)
         └── front door (peephole, locks, chain, handle, floor light)
                     ↓
        open / armed / speak / barricade / hide / call / service door
                     ↓
                  six endings
```

- **74 nodes**, of which the majority are optional exploration; the critical path is short by design, so the player's courage — not their completionism — decides the ending.
- **Three doorstep decisions** (open, open armed, do not open) branch into six outcomes.
- **Phone thread** can be read, replied to, called, or ignored. Calling the number is its own route.
- **Service door** in the corridor is a late, optional exit for players who found the brass key.
- **Sanity collapse** can end the story anywhere if the player keeps confronting what they cannot process.

### Endings

| Ending | Title | Route | Chapter 2 hand-off |
| --- | --- | --- | --- |
| `visitor` | The Visitor | Open the door unarmed | Someone wearing your face is living your life |
| `visitor_armed` | The Other Hand | Take the crowbar and open | You acted; the building keeps what it is owed |
| `three_thirty_three` | Three Thirty-Three | Hide, wait, close your eyes | The apartment keeps you, politely |
| `voice_on_the_line` | The Voice on the Line | Call your own number and answer | You become the voice that calls |
| `other_apartment` | The Other Apartment | Use the brass key on the service door | Two identical apartments, one above the other |
| `dissolution` | The Sound in the Walls | Sanity reaches zero | There was never a visitor |

Each ending writes `outcome_*` flags, records a journal entry, unlocks Chapter 2 and carries its state into the next chapter's opening.

### Chapter 2 — "The Stairwell"

The building becomes the map. Each of the six prologue outcomes opens on a different arrival scene, and the story clock advances from 03:33 to 04:00 as the player descends.

- **Five rooms:** the fourth-floor landing, the stairwell, the neighbour's flat (4B), the lift and the basement.
- **86 nodes**, including the notice board, the neighbour's television and cassette deck, the lift panel, the boiler and fuse box, the ledger and the door below.
- **Two new items:** a cassette from 4B and a fire-evacuation plan that reveals a second basement. A crowbar carried from the prologue can pry the basement bar loose.
- **Three endings:** `ch2_signed` (The Register), `ch2_erased` (No One on the Fourth Floor) and `ch2_below` (Sublevel). All three unlock Chapter 3.

### Chapter 3 — "Night Shift"

The player becomes the building's night caretaker. The chapter opens in the lobby at 23:00 and runs until dawn. Every Chapter 2 outcome routes here, carrying a different piece of evidence: the signed ledger page, the fuse record from 4A, or the boiler reading from below.

- **Five rooms:** lobby, security office, fourth-floor landing, plant room and sealed flat 4A. The caretaker rooms are internally connected; the earlier chapters cannot wander into them.
- **68 nodes, five endings:** `ch3_daybreak` (The Daybreak), `ch3_truth` (The Report), `ch3_mimic` (The New Tenant), `ch3_sealed` (Sealed) and `ch3_resign` (Resignation).
- **Routine as structure.** Sign in, cycle the CCTV, check the fuse board, patrol the fourth floor and log the anomaly. The shift report is locked until all five required duties are done. The full report needs four pieces of evidence.
- **The sealed flat.** 4A is a fixed point the story circles. Listening, knocking, reading the notice and opening the seal each change what the building admits.
- **The mimic.** The entity appears in three stages, wearing the protagonist's coat and eventually their face. Sightings are room-bound and can be clicked, but the story never depends on a random appearance.
- **Safety.** The director cannot fire during dialogue or overlays, cannot repeat the previous two events, and cannot move, block or consume anything required by the report. Failure is narrative, not a dead run.

### Chapter 4 — "The Resident Who Never Left"

Every Chapter 3 outcome opens the archive at 02:10. The caretaker is no longer only an employee: the tenancy ledger lists 4A as still occupied by Amira Rahman, whose signature appears on every caretaker contract since 1974.

- **Five rooms:** archive, laundry, flat 4B, fourth-floor landing and the lobby route back. Rooms are gated by chapter allowlists, so Chapter 3 cannot wander into Chapter 5 spaces.
- **49 nodes, three endings:** `ch4_exposed` (The Name in the Ledger), `ch4_erased` (The Caretaker Who Was Never Here) and `ch4_taken` (The New Signature).
- **Investigation, not exposition.** The ledger, card index, staff photographs, desk drawer, laundry drain, 4B television, voicemail and the scratched-out caretaker carry the story. Each discovery is optional; the decision only needs enough of them to be meaningful.
- **Consequences.** Chapter 3's five outcomes change the arrival scene, the evidence already in hand and what the building admits. Chapter 4's outcome routes Chapter 5.

### Chapter 5 — "Behind the Sealed Door"

Chapter 5 opens on the fifth-floor stair at 04:10, where 4A's sealed door is one flight above the floor it should be on. The seal is not a lock; it is a name.

- **Five spaces:** fifth-floor stair, the sealed door, the pre-seal 4A memory, the archive and the lift.
- **33 nodes, four endings:** `ch5_seal` (The Seal Holds), `ch5_name` (The Name on the Line), `ch5_four_a` (4A) and `ch5_morning` (Morning, With Conditions).
- **Environmental puzzle.** Read the housing notice, compare the archive record, listen at the door, and decide whether to answer a voice using your own. The chapter never requires a random event or a hidden item.
- **The building's history and mimicry** converge: the missing resident, the repeated caretaker signature and the voice on the telephone are the same story told from three directions.

---

## 3. Characters

- **The protagonist.** Unnamed, second-person implied through prose. An ordinary person who did not sign up for this. Their defining trait is attention: they notice, and noticing costs them.
- **The visitor.** Never fully shown. Defined by what is heard: knuckles, breath, a voice through wood, a shadow under the door. In some routes it wears the protagonist's life.
- **The voice on the line.** The protagonist's own number, patient and polite, knowing more than it should.
- **Amira Rahman.** The tenant of 4A, missing since 1974 and still on the ledger. Her handwriting recurs in caretaker contracts; her coat is in the archive; her voice is the one the building borrows.
- **Mrs. Chowdhury.** The neighbour in 4B, seen through CCTV and a television reflection, who remembers a caretaker who never left.
- **The building.** Not a character in dialogue, but an agent in rules: it changes distance, repeats sounds, keeps time wrong and rewards certain kinds of looking.

---

## 4. Core loop

1. **Read** the current node (typewriter, skippable).
2. **Choose** a reply where offered; locked options remain visible with a reason.
3. **Explore** rooms through hotspots, exits and the HUD.
4. **Inspect** objects to enter optional narrative nodes and collect items/flags.
5. **Use** items (phone, pills) or carry them into later scenes.
6. **Survive** the accumulating unease; sanity drifts with what you choose to look at.
7. **Decide** at the door; the story resolves into one of six endings.

The loop is intentionally slow. There is no timer except the one in the fiction, no chase, no fail state other than the mind giving out.

---

## 5. Systems

### 5.1 Narrative graph

Nodes are data. A node has:

- `type`: `narration`, `dialogue`, `choice`, `ending`, `auto`
- `text`: string or `{en, bn}`
- `speaker`, `room`, `next`
- `choices[]`: `text`, `next`, optional `requires`, `effects`, `sanity`
- `effects[]`, `set{}`, `auto`/`auto_delay`, `sfx[]`
- `ending{}`: id, title, epilogue, unlocks

The engine produces a **view** for the UI: localized text, filtered choices with `enabled` and a localized lock reason. The UI never reads raw JSON.

### 5.2 Conditions

`flag`, `not_flag`, `item`, `not_item`, `sanity_below`, `sanity_above`, `chapter_unlocked`, `task_done`, `evidence`, `evidence_count`, `entity_stage`, `intensity_above`, `cctv_logged`, `all`, `any`, `not`.

Conditions are used for choice availability, room entry events, and chapter gating. They are validated recursively by the QA suite.

### 5.3 Effects

`flag` (set/bool), `flag_inc` (counter), `item` (add/remove), `sanity` (delta), `room` (force move), `unlock_chapter`, `ending`, `audio`, `journal`, `checkpoint`, `task` (complete duty), `evidence` (collect document), `cctv_log`, `environment` (room key/value), `entity_stage`, `entity_withdraw`, `intensity`.

### 5.4 Flags and consequences

Flags are namespaced by intent: `outcome_*` (ending route), `visits_*` (room counters), `read_message`, `took_pills`, `bedroom_left_once`, `hallway_loop`, `became_voice`, `event_*` (one-time event markers). They persist through saves and are the contract between chapters.

### 5.5 Sanity

- Range 0–100, starts at 100, hidden from the HUD.
- Tiers: **steady** (>55), **uneasy** (26–55), **fractured** (≤25).
- Sources: confronting the impossible, certain phone replies, the mirror, the corridor events; the pills restore a little.
- Presentation: dialogue speaker colour, grain/scanline/flicker intensity, room desaturation and red shift, whisper frequency, glitch offset.
- At 0, the dissolution ending replaces the current scene. There is no game-over screen and no retry prompt beyond the standard ending screen.

### 5.6 Inventory and inspection

Nine items across three chapters. Items have localized names, descriptions, icons and optional `use` data. The inspector shows a large plate, prose, and a use affordance when applicable. The phone is always carried; pills can be taken once; the crowbar and brass key unlock choices at the door, the service door and the basement; the cassette and building plan unlock Chapter 2 choices.

### 5.7 Rooms and hotspots

Twenty-one rooms across five chapters. The ten caretaker rooms use separate back/mid/fore layers, parallax, environmental tint, drifting dust particles and a room-bound entity anchor with positional breath; legacy rooms keep a single plate. All rooms share normalized hotspots, ambience, exits and entry events. Hotspot rectangles are normalized, so the same data works across resolutions. Hotspots reveal their label on hover/focus, and can be highlighted from Settings. Entry events are one-time or repeatable, with optional flag requirements and thresholds.

### 5.8 Caretaker systems

- **Director.** A seeded `RandomNumberGenerator` drives weighted encounter selection. Intensity bands, a 15-sanity fairness floor, per-event cooldowns and a four-event history prevent repeats. Context must be `exploration`.
- **Entity.** Three stages, each with its own guise, appearance rule and sighting anchors. The silhouette can be inspected to trigger a sighting node, then withdraws.
- **Environment.** Default light/damp/screen/flicker values are overridden per room and persisted.
- **Duties and evidence.** Required and optional duties; documents with source and related links. Report gates are conditions, not scripted checks.
- **CCTV.** Eight feeds with camera IDs, live and delayed timestamps, signal loss, static, motion detection, entity-only figures, one anomaly entry per camera and contradiction notes where footage disagrees with the room.
- **Psychology.** A hidden pressure value rises with entity stage, low sanity, unmet duties and intensity. Anchors (evidence, duties, the log) lower it. Pressure can swap ambient words, drift the displayed clock and produce marked hallucinations; it never writes a flag, removes evidence or blocks a required action.
- **Behaviours.** The entity escalates through dormant, observing, stalking, mimicking, manipulating, manifesting and hunting, then retreats. A timer withdraws it even if the player does nothing.
- **Accessibility.** Horror intensity scales encounter frequency and intensity drift; reduce-flashing suppresses the caretaker's hard light pulse while preserving state changes.

### 5.9 Save, checkpoints, endings

Manual save, autosave checkpoints at key beats, and a profile of unlocks. The story clock is part of the saved state. Endings are recorded by id; the ending screen shows title, epilogue, sanity, playtime and choice count. Prologue endings unlock Chapter 2 and offer Continue; Chapter 2 endings unlock Chapter 3, Chapter 3 endings unlock Chapter 4, and all three Chapter 4 outcomes unlock Chapter 5. The caretaker chapters add duty, evidence, environment, entity, psychology and CCTV state to the same checksummed save envelope.

---

## 6. Interface and presentation

### Visual language

- Near-black grounds (`#080A0C`–`#12161A`), bone text, muted ash for secondary text.
- Crimson (`#B8343A` family) reserved for emphasis, rules, focus and danger.
- Serif display (Cormorant Garamond) for titles and room names; terminal mono (IBM Plex Mono / Share Tech Mono) for body, phone and clocks; Noto Sans Bengali for Bengali.
- Hairline rules, generous negative space, small uppercase labels, numbered menu entries.
- CRT grain, scanlines and vignette kept subtle at steady sanity and allowed to bloom at low sanity.

### Screens

Boot → Main Menu → (New Game / Continue / Chapter Selection / Settings / Credits / Exit) → Game (HUD, dialogue, phone, journal, inspector, pause) → Ending.

- **Main menu:** title plate with drifting fog, breathing background, distant thunder, flickering title, a clock frozen at 03:13, numbered entries, save hint, disabled Continue with an explanation.
- **Chapter selection:** five playable chapter cards. Each card names its rooms and endings; locked cards explain the unlock condition instead of offering a dead action.
- **Settings:** audio (master, music, ambience, SFX, UI), display (fullscreen, V-Sync), game (text speed, reduce motion, hotspot highlight, custom cursor), language (English/বাংলা), reset defaults.
- **Ending:** title, epilogue, sanity/playtime/choices, retry chapter and return to menu.

### Responsive behaviour

Base canvas 1600×900, `canvas_items` stretch with `expand`. Margins, title size, clock visibility and warning copy reflow below 1000 px. Touch uses tap-to-inspect and tap-to-advance; the layout avoids hover-only information.

### Accessibility

Reduced motion disables breathing, flicker, glitch displacement and typewriter ticking; text speed is adjustable; hotspots can be permanently highlighted; all critical information is text, not colour alone. Known gap: no subtitle size control yet (roadmap).

---

## 7. Audio direction

- **Ambience:** room drone, fridge hum, wind and rain, distant thunder, building settle.
- **Music:** sparse, low, unresolved beds used at the menu and at endings; never during exploration to avoid telling the player how to feel.
- **SFX:** knocks (three distinct patterns), footsteps, door chain, locks, phone vibration, whispers (three), breath, electrical tick, water, paper.
- **UI:** click, hover, page, back, error, type tick.
- **Mix:** five buses, Master limiter, per-bus user volume, de-duplicated SFX, 2–4 second crossfades between ambiences. No sound should ever stack into clipping.

Full provenance and licensing: [ASSET_LICENSES.md](ASSET_LICENSES.md).

---

## 8. Localization

English and Bengali, 330 keys each, complete parity. UI strings live in JSON; narrative prose carries both languages inline so a line and its translation never drift apart. The language switch is live and persists. Bengali uses Noto Sans Bengali with a bundled font, so no system font dependency exists.

Known limitation: the Bengali text has not been reviewed by a native speaker, and mixed-script line breaking should be checked on device.

---

## 9. Technical architecture

```
Autoloads (Loc → Settings → Audio → GameState → Narrative → HorrorDirector →
           EntityController → EnvironmentController → ShiftTasks →
           EvidenceManager → CCTVSystem → SaveManager → Router)
        │
        ├── data/*.json  (chapters, rooms, items, phone, localization)
        │
        ├── scenes/ui    (boot, menu, settings, credits, chapters, ending)
        └── scenes/game  (game + overlays)
                 │
                 ├── GameController — session, rooms, overlays, endings
                 ├── RoomView/Hotspot — normalized interaction layer
                 ├── DialoguePanel/TypewriterLabel — prose presentation
                 └── HUD — chapter, room, inventory, exits, toasts
```

- **Engine:** Godot 4.4, GL Compatibility, 2D only.
- **Save format:** JSON envelope `{version, payload, checksum}` with SHA-256; atomic temp-file replace; profile separate.
- **Data validation:** runtime guards plus a 1,532-check headless suite.
- **No addons, no plugins, no network calls.**

---

## 10. Content and production constraints

- Every image and sound is generated by in-repo scripts; fonts are OFL.
- No external runtime dependencies.
- The prologue must remain playable end-to-end without Chapter 2.
- New chapters must be addable by dropping a JSON file and registering it — no engine rewrite.
- The game must run on integrated GPUs and mid-range Android phones at 60 fps with the CRT shader enabled.

---

## 11. Success criteria for Phase 3

- [x] Night Shift playable from all three Chapter 2 outcomes and a default lobby entry
- [x] Five caretaker rooms with layered plates, environment state and entity anchors
- [x] Five required duties, report lock, four-evidence full-report lock
- [x] Seeded director with context suppression, cooldowns, history and a sanity floor
- [x] CCTV, evidence and duty overlays reachable from the HUD
- [x] All five Chapter 3 endings reachable and tested
- [x] 1,290 automated checks pass headless, including a live Chapter 3 scene boot
- [ ] Human visual, audio and device review (see the testing guide)

## 11c. Success criteria for Phase 4

- [x] Five chapters and 21 rooms playable from the chapter registry
- [x] Chapters 4–5 route from every prior outcome and expose seven new endings
- [x] Entity has eight behaviours, four guises and a non-punitive withdraw timer
- [x] 43 encounters with cooldowns, anti-repetition and world consequences
- [x] Eight-camera CCTV with delay, signal loss, contradictions and evidence capture
- [x] Hidden psychology that cannot corrupt flags, evidence, inventory or saves
- [x] Full EN/BN parity at 330 keys and 19 linked evidence documents
- [x] 1,532 automated checks pass headless, including chapter graph validation and live chapter boots
- [ ] In-game rendering, audio mix and device review (blocked in the cloud container; see TEST_REPORT.md)

## 11b. Success criteria for Phase 2

- [x] Chapter 2 opens correctly from all six prologue outcomes and a default route
- [x] All eleven rooms, all hotspots and all nine endings reachable and tested
- [x] Story clock advances in data, persists through save/load and appears in the HUD
- [x] No broken narrative destinations, missing assets or unwired buttons
- [x] Chapter selection, Continue and the ending screen reflect what is actually playable
- [x] Full EN/BN key parity across 211 keys
- [x] 1,009 automated checks pass in a headless environment
- [ ] Human visual, audio and device review (see the testing guide)

---

## 12. Presentation direction — Phase 5

The environment is the primary storytelling surface. Text explains only what the room cannot.

### Visual language

- **Near-black ink, bone text, one restrained crimson.** No second accent colour is introduced.
- **Fixed camera, layered plates.** Rooms are composed as a back wall, a floor plane and a receding depth of props. The camera drifts a few pixels with the pointer; it never cuts.
- **Light is the mood.** Each room has one practical key light placed on a fixture you can actually see, plus a cold window spill where a window exists. Darkness is shaped, not painted over: shadows fall away from the key, corners drop, and the floor stays readable.
- **Aged, not ruined.** Plaster mottles, wood darkens, grout discolours, pipes rust at the joints. Nothing is decorative for its own sake.

### Interaction truth

A hotspot is drawn where its object is, because the art generator places the object from the hotspot rectangle itself. There are no permanent interaction markers; a faint dot and thin crimson corner brackets appear on hover. This keeps the frame clean and makes misalignment a rendering bug rather than an art ambiguity.

### Restraint in horror

The entity is a presence, not a mascot. Most paranormal events are environmental, quiet and self-clearing. Flicker is an unsteady ballast, never a strobe, and every rapid-light effect collapses to nothing under the reduced-flashing setting. No manifestation can block an exit, a duty or a puzzle.

### CCTV as an object

The console is equipment inside the building: a bezel, a blinking REC lamp, a signal meter, a timestamp that is not always right. The picture degrades the way a real feed degrades — grain, tearing, a rolling sync bar — and drops to black rather than to a frozen frame when the signal fails.


---

## 18. Phase 6 — Interaction design

### 18.1 The mechanism principle

A lock is not a dialogue option. Every mandatory obstacle in the building is a mechanism the player operates: keys that beep, breakers that trip, dials that click, photographs that slide, a mirror you have to look into. Prose still frames the moment, but the moment itself is physical.

The framework is data-driven (`data/puzzles/puzzles.json`): a puzzle declares a kind, a room, a hotspot, generated content, a clue, a hint, a failure line and rewards. Eight widget families cover the fourteen puzzles, and the overlay never reveals the solution.

### 18.2 Fairness rules

1. **Rewards, not gates.** A solved puzzle yields evidence, an item, a flag, a duty or an environment change. Failing or closing it never blocks the story.
2. **Every solution is discoverable.** Each puzzle has an authored clue placed in the world, and a hint that costs nothing but pride.
3. **No dead ends.** The board resets, spares are finite but generous, and an unsolved mechanism can be reopened.
4. **Seeded, not random.** Generation is a function of the run seed, so a reported bug can be reproduced exactly and a save preserves the state you left.

### 18.3 The building as a system

The distribution board is the clearest expression of the game's thesis: the building was wired for a smaller building. Eight circuits, 32A, and a sealed flat that still draws 9A. To power the ring you must decide what goes dark — the lift, the archive, the other flat. There is no correct answer, only a choice you can live with, and the entity can take a circuit away while you are deciding.

### 18.4 Identity as an investigation

One resident is not who the records say. The impostor's records contradict each other; the other three corroborate. The player compares records pairwise, builds conclusions, and eventually names someone. Naming needs only two records, so the game permits a wrong accusation — it costs composure and can be revised. The horror is not that the monster is obvious; it is that the evidence is thin and the shift ends anyway.

### 18.5 Attention as the entity's senses

The entity no longer manifests on a timer. It keeps a ledger: which rooms you return to, how long you spend in the dark, what you photograph, which disturbances you ignore, how often you hide behind the cameras, which duties you finish. Those counters weight its behaviour. A player who hides in the security office teaches it to interfere with the cameras; a player who works in darkness teaches it to manifest. It withdraws after intense contact, so pressure has a shape rather than a slope.

### 18.6 Sequences

Five sequences, each narration → observation → decision, each with two or three authored outcomes. They are short by design: the building's horror is cumulative, and a sequence that overstays becomes a cutscene. No outcome kills; the worst is a near-collapse that leaves a mark on the run.

---

## 19. Phase 7 — Descent into Madness

### 19.1 Story spine

Chapter 6 goes down. The plant room's hatch leads to a Level B that was built in 1973, a year before the building opened, and then removed from every plan. Chapter 7 goes to 3 ¾: a third floor with eleven flats, all of them rented to Amira Rahman, a caretaker's flat with fifty-two years of unwashed crockery, and a child's red coat that is dry in a flooded building. Chapter 8 goes nowhere: the ground floor stops behaving like a place, and the entity stops pretending it is a resident.

The Phase 1–5 rule holds: no new supernatural concept. Everything in Chapter 8 is an extension of rules already visible in Phase 5 and 6 — the building records tenants, the entity wears the recorded, the caretaker signs and leaves.

### 19.2 The underground level

Level B is the building's first design, kept as a service level. Its evidence chain is deliberately mundane: a brass plate dated 1973, a 1973 manifest with a pencilled "ONE FURTHER FLOOR — SHELL ONLY", three survey prints (five floors in 1973, four in 1974, "as built" in 1993), and a bricked turn in a vent tunnel leading to a plot that was never built on.

The Chapter 6 puzzle set is maintenance work, not magic: restore the board (which requires shedding the 4B ring), re-open the pump's intake and drains with both bypasses shut, match fuel deliveries to drums, rebuild the return meter's needle order, order the store's delivery sheets, pair plans to their stamps, and key a four-digit tunnel code derived from the level's build year.

### 19.3 Identity as history

Chapter 7 turns the Phase 6 mimicry mechanic into a historical investigation. The impostor question is no longer "which of these four people is not a person" but "why does one woman hold every tenancy on a floor that does not exist, and why does the register list the same caretaker number forty-one times?" The player can conclude wrongly: accusing the caretaker identifies a person who is, physically, there — and the run marks the misreading.

Amira's flat is the chapter's emotional centre. The kettle is warm, two cups are out, the child's height marks all read 1974, and the caretaker's uniforms come in three sizes with one number. Rukhsana's exercise book ends with a line pressed through the page.

### 19.4 Architectural horror with rules

Chapter 8's transformations are authored states, not random events:

- **Door counts** change only in the ground-floor corridor, only between visits, and never while the player is clicking a door.
- **The stair** returns the player to a floor they have already visited; every landing keeps one exit that works, and the chapter's exits are all reachable from the stairwell.
- **The inverted flat** is a mirror-only state; the room itself stays navigable.
- **The false exit** opens onto a wall, a lobby, or the protagonist's bedroom, and always lets the player turn around.
- **The centre** is a fixed chamber with one authored way out.

No transformation can soft-lock: `tests/qa_runner.gd` walks every chapter to every ending from a clean state, and the navigation suite visits all 38 rooms.

### 19.5 Endings and handover

Four endings per chapter, each setting a `chN_outcome_*` flag and (for 6 and 7) unlocking the next chapter. Chapter 5 now hands over to Chapter 6 through four route flags, so the run's tone at the sealed door decides whether Chapter 6 begins in the plant room, at the tunnel, or already under suspicion. Chapter 8's endings unlock nothing: Chapters 9–10 remain unbuilt.

### 19.6 Audio and restraint

The new rooms reuse the generated ambience library with per-room mixes rather than new loud assets: underground ventilation and distant machinery under Level B, water and pump cycling in the flooded corridor, structural creak and distant conversation on 3 ¾, interference and screen hum in the distorted office, and near-silence in the chamber. Sound supports the transformation states instead of announcing them.

---

# লোককথা — anthology design (Phase R2)

লোককথা is a first-person folk-horror anthology. A narrator recounts each tale;
the player inhabits the witness. The archived WHO GOES THERE? campaign remains
as a ten-chapter story inside the collection.

## Episode 01 — নিশির ডাক / The Midnight Caller

A remote Bengali village, a humid summer night, and a voice outside calling
residents in familiar tones. The player moves between a tin-roof bedroom, a
mud courtyard and a pond ghat, gathering three clues (the name chiselled into
the well's iron plate, the almanac page where the same name is pencilled in an
unknown hand, and the banyan trunk where the name is finally complete),
lighting the two ground-level lamps among the courtyard's four, and finally
deciding whether to answer, stay silent, or — with all three clues — call the
presence by its true name.

The horror is restraint: no combat, no chase, no jump-scare chain. Sound,
darkness and the possibility that the voice is a neighbour's are the pressure.

## Tone rules

- Bengali first; English written as an equal, never a gloss.
- Folk terms keep their names and are explained in the glossary.
- The supernatural is never proven; the epilogue stays ambiguous.
- No real village, family or death is presented as documented.


---

# Signature systems (Phase R3)

## The narrator is a character, not a UI feature

The narrator in লোককথা is an unnamed village rememberer: patient, often
addressing the player as someone who has come back to a house they should not
know. Lines are short, concrete and Bengali-first. The director may withhold a
line entirely; silence is an authored event, not a missing one.

Rules live in `data/narration/folk_01_events.json`: event type, priority,
cooldown, once flag, flag/room/puzzle conditions. The director never chooses a
line whose puzzle prerequisite is unmet, so it cannot spoil the turmeric test or
the wife's location.

## Presence without a monster

`data/horror/folk_01.json` defines six cues. Each has a room set, stereo side,
distance attenuation, cooldown, localized caption and an optional tension
state. A cue fires on room entry, repeated inspection or a story flag. Visual
equivalent: a soft vision-edge pulse on the cued side, suppressed by
reduce-startle/reduce-flashing.

## Rooms remember

`data/horror/folk_variants.json` gives each room a list of variants. Visit count
selects the variant deterministically; variant data only moves or adds props and
changes fog/tint/light, never removes an authored hotspot or exit. The courtyard
gains the remembered figure and the gramophone; the kitchen gains the turned
bowl; the ghat gains the folded sari.

## Memory and listening

The photograph opens `shk_mem_photo`: a sepia historical plate of the same
courtyard, three narrator lines, a clickable detail and the `shk_memory_photo`
flag. The listening trial plays a knock on one side and asks the player to
choose; correct answers set `shk_listened`, which the tension ladder reads.

## Tension ladder

calm → unease (one clue) → suspicion (two clues) → escalation (turmeric and
signs) → dread (the wife is found) → revelation (the test is done) → recovery
(after an ending). Each state carries light energy, tint and flicker values;
the room view blends them without touching clickable geometry.
