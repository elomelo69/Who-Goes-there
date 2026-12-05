# লোককথা · LOK KOTHA — Game Design Document

**Version:** 1.0.0 · 2026-12-05
**Genre:** Bilingual Bengali folk-horror anthology, cinematic point-and-click
**Platform:** Windows PC (Godot 4.7.2, GL Compatibility), offline
**Scope of this release:** one playable tale, *শাকচুন্নি — The Ghostly Wife*

---

## 1. Fantasy

The player is a guest in a Bengali village house at the end of the rains. The
house is polite, lamp-lit and wrong. The horror is domestic: a daughter-in-law
who has come back from the tank with dry feet, a hearth burning without wood,
conch bangles that pass through fingers, and a voice that knows the family's
names.

Lok Kotha is not a monster chase. It is the slow discovery that a household has
made room for something it should not have admitted, and the cost of naming it.

**Tagline:** গল্প শেষ হলেও, ভয় শেষ হয় না।
*The story may end. The fear remains.*

## 2. Pillars

1. **Authentic Bengali interiority.** Mud walls, terracotta, conch bangles,
   turmeric, tulsi, banyan, monsoon, an ojha's niche. No generic Western haunted
   house.
2. **Cinematic looking.** Painted 1600×900 plates, warm practicals against teal
   dusk, rain, mist, dust, vignette and restrained parallax. The frame should
   read as a composed shot, not a tile map.
3. **A living narrator.** A storyteller who speaks in first person, interrupts,
   remembers, repeats when the player lingers, and falls silent when the room
   has nothing to say.
4. **Looking is a verb.** Clues are found by inspecting specific painted objects,
   not by walking a corridor or reading a quest log.
5. **Evidence before accusation.** The final test only unlocks after the house
   has shown three independent contradictions and Bhadra has been found.
6. **Bilingual by construction.** Bengali and English are independent tracks for
   interface, story, narration and subtitles, not a translation patched on.
7. **Consequence, not completionism.** The same evidence can produce rescue,
   wrongful accusation, or a bargain. The collection remembers which ending.

## 3. Player experience

A session is 15–20 minutes.

1. Arrive in the courtyard in rain; the narrator sets the guest's obligation.
2. Explore the courtyard: water jar, tulsi, window, kitchen door, inner room,
   path to the tank. Read the house.
3. Kitchen: hearth with a scorched footprint, high shelf, hanging vessels,
   turmeric on the table, the ojha's niche in the wall, a listening wall.
4. Inner room: mirror that lags, conch bangles, bed, old photograph, the woman
   by the bed, the rear door.
5. Tank-ghat: banyan with a breathing hollow, black water, path home.
6. Assemble the three contradictions (feet, arm, mirror), take the turmeric,
   complete the listening trial, and set the three signs in the niche.
7. Return to the woman. The final test is available. Choose to burn the
   turmeric, accuse her, or bargain.
8. Ending screen records the outcome and returns to the collection.

## 4. Story graph

`data/lokkotha/stories/folk_01/story.json` — 28 nodes, 3 endings.

### Critical flags

| Flag | Meaning |
|------|---------|
| `shk_clue_foot` | The sari is wet; the feet are dry and clean |
| `shk_clue_arm` | A wet armprint on the high shelf, impossible reach |
| `shk_clue_mirror` | The mirror hand closes a breath after her |
| `shk_has_turmeric` | Turmeric taken from the kitchen table |
| `shk_listened` | The wall trial solved |
| `shk_wife_found` | Bhadra pulled from the banyan hollow |
| `shk_signs_done` | The three true signs set in the niche |
| `shk_memory_photo` | The old photograph inspected |
| `shk_test_done` | The turmeric test performed |

### Endings

- **`shk_exposed` — The Thing in the Sari.**
  All evidence, Bhadra found, signs set, turmeric test. The sari falls empty.
  The house survives; the narrator does not pretend the dead are gone.
- **`shk_wrong` — The Village Is Right.**
  Accuse the woman before the evidence and rite. The village's judgement closes
  over the household; the wrong person is punished and the thing keeps its name.
- **`shk_bargain` — Two Wives.**
  Ask what the voice wants and let it keep the house. A cold, heavy hand rests on
  the shoulder. The family remains, and so does the guest's silence.

The endings must remain reachable by the actual engine, not by a debug jump.
QA covers all three.

## 5. Interactions

### Rooms and hotspots

Each room is one painted plate with authored normalized hotspot rectangles. A
faint dot marks a hotspot; hover reveals its name and cursor brackets; click
performs one typed action: `inspect`, `go`, `window`, `memory`, `listen`,
`signs`, or `use`.

Hotspot actions, not free movement, are the interaction grammar. The player can
see the whole room at once and choose what to look at. This keeps the composition
cinematic and the pacing authored.

### Sign ritual

The ojha's niche offers five signs; exactly three belong to a living wife:

- feet — wet sari, dry feet
- work — six full water jars, cold hearth
- bangle — conch bangles pass through fingers

The other two (shadow, voice) are plausible but false. The correct three set
`shk_signs_done`, add a journal entry and open the final test. A wrong set costs
one point of composure and clears the selection. The ritual is deliberately not
a generic puzzle engine.

### Listening trial

Three panned cues arrive from the left or right wall. The player answers
left/right; assist text is always available, so the trial is completable muted or
by a deaf player. Solving sets `shk_listen_done` and feeds the sign gating.

### Interactive memory

The old photograph in the bedroom crossfades from the present courtyard to a
sepia wedding-year photograph. Looking closer yields the clue:
*"Know the name before you let it in."* The memory is a painted plate and a text
document, not a 3D reconstruction.

### Journal

`J` opens the journal. Entries are authored clue summaries, not an objective
checklist. The journal is the player's record of what the house has admitted.

## 6. Narrator

The narrator is the guest's retrospective voice. Lines live in
`narration.json` with Bengali and English text, optional speaker, audio path and
priority. The queue:

- never blocks exploration;
- ducks ambience while speaking;
- supports replay and skip;
- times the subtitle to reading length when no recording exists;
- can be cancelled on scene change and restored from a save;
- reports honestly whether a real recording exists.

There is **no recorded voice** in this release. The UI says *read* rather than
*voiced*; QA asserts the absence so it cannot be accidentally advertised.

## 7. Visual direction

- Palette: deep teal night, wet earth, amber oil light, oxblood accents, bone
  type. Avoid saturated Halloween orange/purple.
- Composition: one strong vanishing point or lit doorway per room; foreground
  object (water jar, hearth, bed, banyan root) anchors scale.
- Camera: fixed eye-level, subtle mouse parallax only on layered plates; no
  first-person walking.
- Weather: rain in courtyard and ghat; interior dust and hearth glow.
- Typography: Cormorant Garamond for display; IBM Plex Mono for interface;
  Noto Sans Bengali fallback for Bengali; Share Tech Mono used sparingly.
- UI: thin rules, small caps, restrained red, no mobile-game chrome.

## 8. Audio direction

- Ambience: monsoon bed in the courtyard, low room drone in kitchen and inner
  room, open wind at the ghat.
- SFX: footsteps, door creak, bamboo, knocks, drips, whispers, conch/lock
  click, ending swell.
- Directional presence cues are authored per room and panned; every cue has a
  written direction assist.
- Music is sparse; the title uses the rain bed rather than a theme tune.
- No voice files, no online streaming, no paid sample libraries.

## 9. Bilingual architecture

- Interface language and story language are separate settings.
- `Loc.t(key)` resolves UI keys; `Loc.resolve({bn, en})` resolves inline story
  text.
- Every key exists in both `en.json` and `bn.json`; QA checks parity, missing
  values, orphan keys and literal `Loc.t()` usage.
- Bengali is the primary language; English is an original translation written
  for this adaptation.

## 10. Save and consequence

- New namespace `user://lok_kotha/`; no old-game migration.
- Checksummed payload; foreign game and tampered files rejected.
- Persists flags, inventory, composure, clock, visited rooms/nodes, choices,
  journal, endings, folk state, narrator state and environment state.
- Profile persists endings and collection bookmarks across runs.
- The ending screen returns to the collection and marks the tale's endings found.

## 11. Accessibility

- Independent interface/story language.
- Text size scaling; no text baked into images.
- Reduce motion stops parallax, dust and breathing shader.
- Reduce flashing suppresses light flicker.
- Hotspot visibility toggle; names appear on hover and focus.
- Listening trial has a written direction assist.
- Keyboard focus for menus and hotspots; `Esc` closes overlays.
- Subtitles for every narrator line.

## 12. Out of scope for v1.0.0

- Recorded Bengali/English voice-over.
- Real-time 3D, walkable first-person camera or photoreal assets.
- Playable drafts 2–8.
- Android device build and store packaging.
- Online services, accounts, telemetry or cloud saves.
