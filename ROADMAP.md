# লোককথা · LOK KOTHA — Roadmap

**Current:** v1.0.0 foundation, one complete playable tale.
The abandoned apartment campaign is not on this roadmap.

## Shipped in v1.0.0

- Official rebrand and repository reset to Lok Kotha.
- Four painted locations for *শাকচুন্নি*: courtyard, kitchen, inner room, ghat.
- 28-node story graph with three endings, all reachable.
- Evidence-gated final test requiring three contradictions, turmeric, the
  photograph, the listening trial, the sign ritual and Bhadra's rescue.
- Authored five-option sign ritual and a three-round directional listening trial.
- Interactive sepia photograph memory.
- First-person narrator with queue, priority, ducking, replay and bilingual
  subtitles; text-only fallback reported honestly.
- Independent Bengali/English interface and story languages, 342 keys per table.
- New checksummed save namespace and collection profile.
- New menus, collection screen, journal, pause, settings, credits, ending screen.
- 8 collection entries with source and rights records; one playable.
- 198-check headless suite, rendered capture pass, performance probe and Windows
  export.

## Next: make the first tale undeniable

These are polish and production tasks, not new scope for the current build.

1. **Recorded voice.** Cast one Bengali narrator and one English narrator; record
   the 29 lines, add files to `assets/audio/narration/`, set the `audio` fields in
   `narration.json`, and let `Narrator.has_voice()` become true. Keep the written
   subtitle track. Do not advertise voice before it exists.
2. **Performance capture on target hardware.** Test the exported build on a
   low-end Windows laptop at 1600×900 and 1366×768; record median/p95 frame time
   and memory. The current measurement is on the development host's RX 5500 XT.
3. **Accessibility pass with real users.** Verify text scaling with Bengali
   conjuncts, focus order, reduced motion/flashing, and the listening assist.
4. **Locale review.** Have a Bengali editor review the adaptation and an English
   editor review the translation for register, not literal fidelity.
5. **Export signing and icon.** Add a Windows icon and code-signing decision;
   verify SmartScreen behaviour on a clean machine.
6. **Android.** Build and test the existing Android preset only after Windows is
   signed off. Do not claim mobile support before a device pass.

## Then: expand the collection

Do not start a second tale until the first is signed off.

Suggested order, subject to owner approval and rights review:

1. **মণিহারা — The Lost Jewels.** A merchant, a locked chest, a wife who
   disappears into a household that keeps her jewels. Interior, economic horror.
2. **ব্রহ্মদৈত্য — The Haunted Banyan.** The ghat and banyan already exist; a
   poor Brahmin and the ghost who keeps the village's accounts.
3. **কঙ্কাল — The Skeleton.** A quieter, forensic tale; one room, one body, one
   bangle.
4. **ছদ্মবেশী ভূত — The Impostor.** Doppelgänger mechanics using the existing
   variant-figure system.
5. **ক্ষুধিত পাষাণ — The Hungry Stones.** A deserted palace; heat, hallucination
   and colonial decay.
6. **জীবিত ও মৃত — Living or Dead?** A satire of village judgement; the wrong
   ending is the point.
7. **হাড়ের প্রান্তর — The Field of Bones.** A night journey; the most visual and
   the most expensive.

Each new tale needs:

- a verified public-domain source and rights entry;
- an original Bengali adaptation and English translation;
- its own room plates and hotspot map;
- a complete story graph with at least two endings;
- narrator lines with bilingual text (recorded voice optional per production);
- QA coverage for reachability and save/load;
- an owner review before it is marked playable.

## Explicitly not planned

- Restoring the apartment campaign or its characters.
- Online accounts, cloud saves, telemetry or live-service content.
- Real-time 3D or a walkable first-person camera.
- Paid API dependencies or always-online requirements.
- Shipping a draft as playable to inflate the chapter count.
