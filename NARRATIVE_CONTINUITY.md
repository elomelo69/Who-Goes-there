# NARRATIVE CONTINUITY — Chapters 1–8

**Project:** WHO GOES THERE?
**Purpose:** the audit that had to exist before Chapters 6–8 were written, plus the continuity rules those chapters obey.
**Spoiler level:** full, through Chapter 8. Chapters 9–10 are not written.

---

## 1. What the first five chapters establish

| Chapter | Situation | What it establishes |
| --- | --- | --- |
| Prologue | 3:13 AM, a knock, a message from the protagonist's own number | The building can speak in a resident's voice before the player has met anyone |
| 2 — The Stairwell | The caretaker's first rounds | The building has more floors than the plan; the sealed flat 4A is not empty |
| 3 — Night Shift | Duties, CCTV, the plant room | The building records its staff; the entity works through infrastructure (cameras, power, phone) |
| 4 — The Resident Who Never Left | The archive, the tenancy record, the neighbour | A previous resident's life was edited out of the paperwork; the protagonist's name appears in records older than her |
| 5 — Behind the Sealed Door | 4A, the sealed door, the morning | The building offers a contract: sign, and be recorded; refuse, and be recorded anyway |

## 2. Unresolved mysteries carried forward (and what Phase 7 does with each)

| Mystery | Status after Phase 7 |
| --- | --- |
| Why does the protagonist's name appear in old records? | **Partially answered.** The register lists forty-one caretakers under one number, all with the same composite photograph, and a role called WITNESS. The protagonist is the current holder. The reason the building needs a witness is withheld. |
| Who is the entity? | **Function named, origin withheld.** It is not a ghost wearing a resident: it is the building's recording habit, and it wears whoever is recorded. Chapter 8 shows it stepping out of the air in Amira's shape. What it was before the building is Chapter 9 material. |
| What happened in 4A? | **Answered in outline.** The sealed flat is one of eleven on a floor that was removed from the plans; Amira Rahman has been the recorded tenant since 1974. |
| What happened to the child? | **Answered.** Rukhsana "Rukhi" Haque went into the vent tunnel to fetch a dropped fuse in 1974. The level door closed on the level, not on her. She was never registered as missing because no register admitted she lived there. |
| Why is the building's plan wrong? | **Answered.** Level B was built in 1973, a year before opening, then removed from the 1974 drawings; the 1993 "as built" set keeps the omission. |
| What does the morning caretaker know? | **Deliberately unresolved.** She is a real, unreliable human: her uniform hangs with ten older ones, and the ledger lists her first signature in 1981. She is not supernatural and not innocent. |

## 3. Contradictions found in the Phase 1–5 material

1. **The floor count.** Chapter 2 says the stairwell has floors the plan does not; Chapter 4's archive treats the plan as authoritative. Resolved by making the plan the *edited* document, not the true one: 3 ¾ and Level B exist on paper only in the 1973 set.
2. **The caretaker number.** Earlier chapters treat "C-04" as the protagonist's number. The register in Chapter 7 shows it has been reused forty-one times; the protagonist's line is bright because it is current. No earlier line needed changing.
3. **4A's status.** Chapter 2 calls 4A sealed; Chapter 5 lets the player through it. Chapter 7 explains the seal was administrative (2015, "no access"), not physical, and that the lock is maintained by whoever holds the caretaker's keys.
4. **Entity behaviour.** Phase 5 read the entity as a presence that follows. Phase 6's director made it attention-driven. Phase 7 keeps the director and adds no new rules — the apparent "new" behaviours (false guidance, misdirection) are the same selection weights under higher pressure.
5. **The child's name.** An early note used "Rukhi" as a nickname without a full name. The exercise book supplies Rukhsana Haque and keeps the nickname as her mother's usage.

## 4. Characters

| Character | Identity | Motivation | Secret | Reliability |
| --- | --- | --- | --- | --- |
| The protagonist (C-04) | Night caretaker, newest holder of a reused number | Finish the shift, understand the records | Her signature already exists on documents she has not signed | Unreliable narrator by pressure, not by malice |
| Amira Rahman | Recorded tenant of 3 ¾ since 1974 | Keep her daughter's existence on paper | She has signed the contract repeatedly to keep Rukhi recorded | Truthful, but her account is fifty-two years long and she edits |
| Rukhsana "Rukhi" Haque | Amira's daughter, eleven in 1974 | Fetch the fuse, come back | She is the reason the tunnel is bricked and the reason the coat is dry | Absent; present only in objects |
| The morning caretaker | Human colleague, C-04 before the protagonist | Keep the shift staffed, keep the building quiet | She signed the register in 1981 and has been handing the number on since | Unreliable without being supernatural |
| The entity | The building's recording habit | Be witnessed | It cannot record what is not written down | Deceptive by function |

New characters in Phase 7 are evidence-first: the player meets Amira through a warm kettle and a photograph before she speaks, and meets Rukhi only through a coat, a school book and thirty drawings.

## 5. Documents and their dependencies

- **Level B plate (1973)** → **manifest for a fifth floor** → **three plans (1973/1974/1993)** → conclusion *A level that was built and unbuilt*.
- **Fuel log** → **caretaker register** → **first ledger** → **witness line** → conclusion *The shift has always had a witness*.
- **Child's coat** → **exercise book** → **drawings** → conclusion *The child in the coat*.
- **Exit sign address** → **taxi fare** → conclusion *The exit is inside*.
- **Dead extension 3 ¾** links the Phase 5 phone system to Chapter 6's tunnel and Chapter 7's floor.

Every link resolves: `tests/qa_runner.gd` fails the build if an evidence record points at a missing id.

## 6. Entity rules (unchanged, now with chapter-specific weights)

1. It cannot enter a room the player is looking at directly; it uses infrastructure first (cameras, phones, power, doors).
2. It records what is written. Names, signatures and tenant numbers are its materials.
3. It mimics the recorded, not the remembered: an unrecorded person cannot be worn.
4. It retreats after intense contact. Phase 6's `retreating` behaviour still caps pressure.
5. It cannot kill. The worst outcome is a lost shift, a lost record or a lost witness.
6. It is bound by the building's own geometry: Level B, 3 ¾ and the chamber are places it can be, not places it can leave.

## 7. Previous decisions carried into Chapters 6–8

| Decision | Effect in Phase 7 |
| --- | --- |
| Chapter 4 ending | Alters which records the protagonist is willing to read; the archive conclusion gate |
| Chapter 5 ending | Selects the Chapter 6 entry route (`ch6_arrive_*`) and colours the first conversation |
| Naming the mimic in Phase 6 | Gates the Chapter 7 accusation dialogue and the "wrong" ending |
| Collecting four or more conclusions | Unlocks the Chapter 8 witness ending |
| Signing the contract in Chapter 5 | Adds a signature the entity can use in Chapter 8's feed |

## 8. Endings and handover

| Chapter | Endings | Unlocks |
| --- | --- | --- |
| 5 | `ch5_seal`, `ch5_name`, `ch5_four_a`, `ch5_morning` | `chapter_6` |
| 6 | `ch6_sealed`, `ch6_tunnel`, `ch6_records`, `ch6_flood` | `chapter_7` |
| 7 | `ch7_exposed`, `ch7_wrong`, `ch7_silent`, `ch7_ward` | `chapter_8` |
| 8 | `ch8_map`, `ch8_witness`, `ch8_quiet`, `ch8_stay` | none |

## 9. Withheld for Chapters 9–10

- What the building was before it was a building.
- Why a witness is required, and what happens when a witness stops watching.
- Whether the protagonist's earlier signatures belong to her.
- The definitive fate of Amira and Rukhi.
- Any ending that closes the story rather than the shift.

Phase 7 must not answer these, and Chapter 8's chamber scene is written to end on the question rather than the answer.

---

# লোককথা continuity (Phase R2)

The anthology is framed as tales told by one narrator. The ten archived
chapters are one such tale; নিশির ডাক is another. No archived ending is
retconned and no archived character appears in Episode 01.

## Episode 01 canon

- **Place:** an unnamed village, one night, monsoon heat.
- **Witness:** an adult returning to the family house; gender unspecified.
- **Clues:** the well's iron plate bears a nearly worn name and warm air; the
  wall almanac's Shraban page carries the same name in pencil with the line
  "It does not call the name. It wears it."; the banyan trunk by the pond has
  the name carved complete.
- **Puzzle:** four courtyard lamps, two on high wooden seats and two on the
  ground; village custom says light only the pair at the same level, so the two
  ground lamps must be lit.
- **Endings:** `ep1_answer` (answered the call), `ep1_silence` (said nothing),
  `ep1_name` (named it; requires all three clues).
- **Narration:** the narrator speaks in past tense, as memory, and never
  confirms what the caller was.

---

# First collection canon (0.11.0)

The anthology is now a fixed first collection of eight adaptations from
public-domain Bengali literature and collected folklore. Chapter order is
canonical; the archived WHO GOES THERE? campaign sits outside it as an archive,
not as chapter nine.

## Chapter 1 — শাকচুন্নি / The Ghostly Wife (playable)

Adapted from Lal Behari Day, *Folk-Tales of Bengal* (1883), "A Ghostly Wife".
The player is the Brahmin's mother. Bhadra returns from the tank with dry feet;
a shakchunni has taken her place and hidden the real wife in a tree hollow.
Three signs (a scorched footprint, a bowl taken from a high shelf, a late
reflection) plus turmeric and the ojha's test expose it. Endings:
`shk_exposed` (restored, with a door that still opens), `shk_wrong` (the
accusation without proof), `shk_bargain` (the household keeps two wives).

## Chapters 2–8 (structured drafts)

2. মণিহারা — the merchant, the strongroom and the river.
3. ব্রহ্মদৈত্য — the banyan, the funeral rite and the poor Brahmin.
4. কঙ্কাল — the medical student and the bones that remember.
5. ছদ্মবেশী ভূত — two identical Brahmins and a court that must choose.
6. ক্ষুধিত পাষাণ — one night in the marble palace.
7. জীবিত ও মৃত — the widow who wakes on her pyre.
8. হাড়ের প্রান্তর — four watches and a skeleton assembled bone by bone.

Each draft keeps its source, author, rights, themes, acts, locations, puzzle
idea and planned endings in `data/episodes/drafts.json`. Nothing in a draft is
presented in-game as playable.


## Narrator persona (Phase R3)

The narrator is not a god and not a ghost: an old rememberer who has watched the
courtyard for decades and speaks to the player as a returning witness. Address
is intimate, never jocular. The narrator knows more than the player but not
everything; lines may be wrong about motive while accurate about detail.

Authored behaviour:

- Hesitation before naming the wife.
- Repeats a warning once, then goes quiet rather than nagging.
- Comments on a second look at an object ("You have looked at this before").
- Never states the turmeric test or the wife's location before the player has
  the matching clues.
- Falls silent when `shk_wife_found` is set; the silence lasts through the
  reveal and is broken only by the ending.
- At `shk_test_done`, the narrator speaks once with plain relief, then stops.

Voice status: text and subtitles only. No recorded or synthesized performance
ships; do not describe the narration as voiced. Bengali and English narration
tracks exist as settings but both are silent.
