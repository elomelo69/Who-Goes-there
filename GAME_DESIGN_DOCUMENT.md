# GAME DESIGN DOCUMENT

**WHO GOES THERE?**
Text-driven psychological horror
Studio Mire — v0.2.0 (Phases 1–2)

---

## 1. Vision

A quiet apartment at 3:13 AM becomes the entire world. There is a door, a phone, and a version of your life that someone else is already living.

The game is about **the moment before certainty** — the seconds between a knock and an answer, when the mind builds a visitor out of plumbing, rain and imagination. It is not about monsters jumping out of cupboards. It is about the slow realisation that the space you trust has been rearranged, and that you cannot prove it.

### Pillars

1. **Domestic uncanny.** Horror lives in ordinary objects: a clock that will not move, a photograph with one extra figure, a fridge that hums a note too low.
2. **The door as a decision.** The central interaction is not fighting; it is deciding whether to open, speak, barricade or wait. Every ending is an answer to that question.
3. **Text as texture.** Prose is the primary rendering of fear. Typewriter cadence, sentence length and what is *not* described do the work.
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

- **Chapter 3 — The Tenant Below.** The building's history, the basement, and the convergence of all routes.

---

## 3. Characters

- **The protagonist.** Unnamed, second-person implied through prose. An ordinary person who did not sign up for this. Their defining trait is attention: they notice, and noticing costs them.
- **The visitor.** Never fully shown. Defined by what is heard: knuckles, breath, a voice through wood, a shadow under the door. In some routes it wears the protagonist's life.
- **The voice on the line.** The protagonist's own number, patient and polite, knowing more than it should.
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

`flag`, `not_flag`, `item`, `not_item`, `sanity_below`, `sanity_above`, `chapter_unlocked`, `all`, `any`, `not`.

Conditions are used for choice availability, room entry events, and chapter gating. They are validated recursively by the QA suite.

### 5.3 Effects

`flag` (set/bool), `flag_inc` (counter), `item` (add/remove), `sanity` (delta), `room` (force move), `unlock_chapter`, `ending`, `audio`, `journal`, `checkpoint`.

### 5.4 Flags and consequences

Flags are namespaced by intent: `outcome_*` (ending route), `visits_*` (room counters), `read_message`, `took_pills`, `bedroom_left_once`, `hallway_loop`, `became_voice`, `event_*` (one-time event markers). They persist through saves and are the contract between chapters.

### 5.5 Sanity

- Range 0–100, starts at 100, hidden from the HUD.
- Tiers: **steady** (>55), **uneasy** (26–55), **fractured** (≤25).
- Sources: confronting the impossible, certain phone replies, the mirror, the corridor events; the pills restore a little.
- Presentation: dialogue speaker colour, grain/scanline/flicker intensity, room desaturation and red shift, whisper frequency, glitch offset.
- At 0, the dissolution ending replaces the current scene. There is no game-over screen and no retry prompt beyond the standard ending screen.

### 5.6 Inventory and inspection

Nine items across two chapters. Items have localized names, descriptions, icons and optional `use` data. The inspector shows a large plate, prose, and a use affordance when applicable. The phone is always carried; pills can be taken once; the crowbar and brass key unlock choices at the door, the service door and the basement; the cassette and building plan unlock Chapter 2 choices.

### 5.7 Rooms and hotspots

Eleven rooms across two chapters, each with a background plate, ambience, optional weather, exits, entry events and hotspots. Hotspot rectangles are normalized, so the same data works across resolutions. Hotspots reveal their label on hover/focus, and can be highlighted from Settings. Entry events are one-time or repeatable, with optional flag requirements and thresholds.

### 5.8 Save, checkpoints, endings

Manual save, autosave checkpoints at key beats, and a profile of unlocks. The story clock is part of the saved state. Endings are recorded by id; the ending screen shows title, epilogue, sanity, playtime and choice count. Prologue endings unlock Chapter 2 and offer a Continue action; Chapter 2 endings unlock Chapter 3.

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
- **Chapter selection:** playable prologue and Chapter 2 cards with play actions; Chapter 3 clearly marked in development, not clickable.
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

English and Bengali, 211 keys each, complete parity. UI strings live in JSON; narrative prose carries both languages inline so a line and its translation never drift apart. The language switch is live and persists. Bengali uses Noto Sans Bengali with a bundled font, so no system font dependency exists.

Known limitation: the Bengali text has not been reviewed by a native speaker, and mixed-script line breaking should be checked on device.

---

## 9. Technical architecture

```
Autoloads (Loc → Settings → Audio → GameState → Narrative → SaveManager → Router)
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
- **Data validation:** runtime guards plus a 1,009-check headless suite.
- **No addons, no plugins, no network calls.**

---

## 10. Content and production constraints

- Every image and sound is generated by in-repo scripts; fonts are OFL.
- No external runtime dependencies.
- The prologue must remain playable end-to-end without Chapter 2.
- New chapters must be addable by dropping a JSON file and registering it — no engine rewrite.
- The game must run on integrated GPUs and mid-range Android phones at 60 fps with the CRT shader enabled.

---

## 11. Success criteria for Phase 2

- [x] Chapter 2 opens correctly from all six prologue outcomes and a default route
- [x] All eleven rooms, all hotspots and all nine endings reachable and tested
- [x] Story clock advances in data, persists through save/load and appears in the HUD
- [x] No broken narrative destinations, missing assets or unwired buttons
- [x] Chapter selection, Continue and the ending screen reflect what is actually playable
- [x] Full EN/BN key parity across 211 keys
- [x] 1,009 automated checks pass in a headless environment
- [ ] Human visual, audio and device review (see the testing guide)
