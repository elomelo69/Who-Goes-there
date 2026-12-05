# লোককথা · শাকচুন্নি — narrative continuity

The canonical state of the playable tale. Update this file whenever story data,
flags or endings change.

## Premise

The guest is a distant relative who has come to a village house at the end of the
monsoon. His daughter-in-law, **Bhadra**, has not come out to greet him. His son
is away. The household insists nothing is wrong.

A woman sits in the inner room wearing Bhadra's sari and fastening her conch
bangles. She is polite. Her feet are dry though her sari is wet. In the kitchen,
the hearth is cold but six water jars stand full. In the mirror, her hand closes
a bangle a breath late.

At the tank-ghat, the old banyan has a hollow that breathes. Bhadra is inside it,
barely alive. The voice behind the guest uses Bhadra's voice but not her words.

The guest must decide whether the thing in the house is a ghost, a theft, or a
bargain — and what the household is willing to lose.

## Place and time

- Rural Bengal, a zamindar's village; late 19th century, monsoon.
- One night, clock starts **19:20**.
- Four rooms: courtyard (`shak_angin`), kitchen (`shak_kitchen`), inner room
  (`shak_ghar`), tank-ghat (`shak_ghat`).
- The house is lit by oil lamps; the courtyard and ghat are rain-wet.

## Cast

- **The guest / narrator.** First person, retrospective, unreliable only in what
  he chooses to admit. Not named on screen. He is the player's eyes.
- **Bhadra.** The son's wife. Missing, then found in the banyan hollow. She does
  not speak after being rescued.
- **The woman in the sari.** The presence. She wears Bhadra's face and name, but
  her body obeys the logic of a photograph or a reflection. She wants the house,
  the name and the bangles — not merely blood.
- **The son.** Absent. His absence is the household's vulnerability.
- **The village.** Off-screen until the wrong ending; its judgement is a force.
- **The narrator's dead sister-in-law.** Appears only in the photograph and the
  memory text. The warning on the back of the photograph is hers, or someone's.

## Routes

`schema` is not required for a route; the graph is authoritative.

### 1. Exposure — `shk_exposed` (true / evidence ending)

1. Inspect the courtyard water jar, tulsi, window.
2. Kitchen: hearth → `shk_clue_foot`; high shelf → `shk_clue_arm`; take turmeric
   → `shk_has_turmeric`.
3. Inner room: mirror → `shk_clue_mirror`; photograph → `shk_memory_photo`;
   bangles → context.
4. Kitchen wall: listening trial → `shk_listened`.
5. Kitchen niche: set feet, work, bangle → `shk_signs_done`.
6. Ghat: enter the banyan hollow, call Bhadra by name → `shk_wife_found`.
7. Return to the woman; the final test is available because all seven conditions
   hold. Burn the turmeric → `shk_test_done` → `shk_exposed`.

### 2. Wrong — `shk_wrong`

At the woman, choose to cry out / accuse before the rite. The village closes
over the household. The wrong person is punished; the presence keeps its name.
This route must remain available and must not be silently blocked.

### 3. Bargain — `shk_bargain`

At the banyan, ask the voice what it wants instead of pulling Bhadra out. It
offers the house, the name and the bangles in exchange for being kept. Accept:
a cold, heavy hand rests on the shoulder. The family remains; so does the guest's
silence.

## Required flags

| Flag | Set by |
|------|--------|
| `shk_clue_foot` | kitchen hearth inspection |
| `shk_clue_arm` | kitchen high-shelf inspection |
| `shk_clue_mirror` | inner-room mirror inspection |
| `shk_has_turmeric` | taking turmeric |
| `shk_listened` | completing the wall trial |
| `shk_memory_photo` | looking closer at the photograph |
| `shk_signs_done` | correct three-sign ritual |
| `shk_wife_found` | rescuing Bhadra from the hollow |
| `shk_test_done` | burning turmeric before the woman |

The final test requires **all** of the first eight. Do not relax this gate
without updating the design document and QA.

## Clue wording

- Foot: *the sari is wet; the feet are dry and clean.*
- Work: *six water jars are full while the hearth is still cold.*
- Mirror: *in the mirror, her bangle closes a breath after her hand.*
- Photograph: *know the name before you let it in.*
- Wall: *left, right, left — it knows I am listening.*
- Signs: *dry feet; cold hearth and full jars; bangle through the fingers.*

## Endings and consequence

| ID | Title (en) | Meaning |
|----|------------|---------|
| `shk_exposed` | The Thing in the Sari | The presence is named and driven out; the house survives, damaged. |
| `shk_wrong` | The Village Is Right | The household is judged before the truth; the wrong woman is punished. |
| `shk_bargain` | Two Wives | The presence keeps the house and the name; the guest keeps quiet. |

The ending screen records the ID in `GameState.endings` and the profile; the
collection marks endings found. There is no fourth ending and no post-credits
stinger.

## Narrator continuity

- The narrator is the guest, looking back. He knows the ending before the player.
- He never explains the supernatural mechanism; he reports what the house did.
- He repeats himself when the player lingers (`shk_n_repeat`, `shk_n_ghar_wait`).
- He goes silent when there is nothing new; silence is authored, not missing.
- He does not mock the household's faith. The ojha's signs are treated as a
  system with rules, not as superstition.
- The dead sister-in-law is not a jump scare and is never shown as a monster.

## Rights

Source: Lal Behari Day, *Folk-Tales of Bengal* (1883), “A Ghostly Wife.”
Public domain in Bangladesh and the USA. This adaptation and its English
translation are original to Lok Kotha; no published translation is reproduced.
See `data/lokkotha/collection.json` and `ASSET_LICENSES.md`.
