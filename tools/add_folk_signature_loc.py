"""Add the Phase R3 bilingual interface strings and extend the glossary."""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

STRINGS = {
    "presence.knock_left": ("বাঁ দিকের দেওয়ালে একটা ঠোকা।", "A knock on the left wall."),
    "presence.knock_right": ("ডান দিকের দেওয়ালে তিনবার ঠোকা।", "Three knocks on the right wall."),
    "presence.steps_far": ("দূরে, উঠোনের ওপারে পায়ের শব্দ।", "Footsteps, far off beyond the courtyard."),
    "presence.whisper_left": ("বাঁ দিক থেকে কে যেন ফিসফিস করে।", "Someone is whispering from the left."),
    "presence.bamboo_right": ("ডান দিকে বাঁশঝাড় নড়ে ওঠে।", "The bamboo stand stirs to the right."),
    "presence.door_behind": ("পেছনে দরজা খোলার শব্দ।", "Behind me, a door opens."),
    "presence.listen_prompt": ("দেওয়ালে কান পেতে শোনো।", "Put your ear to the wall."),
    "interaction.window_open": ("জানালা খুললাম। বাইরের বাতাস ভেতরে ঢুকে ঘরটা আরও খালি করে দিল।",
                                "I opened the window. The outside air came in and made the room emptier."),
    "interaction.window_close": ("জানালা বন্ধ করলাম। শব্দটা তবু কমল না।",
                                 "I closed the window. The sound did not stop."),
    "interaction.lantern_on": ("প্রদীপ জ্বালালাম। ছায়াগুলো লম্বা হলো।",
                               "I lit the lantern. The shadows grew longer."),
    "interaction.lantern_off": ("প্রদীপ নিভালাম। অন্ধকারটা আগের চেয়ে চেনা লাগছে।",
                                "I put the lantern out. The dark feels more familiar than before."),
    "memory.title": ("স্মৃতি", "MEMORY"),
    "memory.shk_photo.title": ("পুরোনো ছবি", "THE OLD PHOTOGRAPH"),
    "memory.shk_photo.body": (
        "ছবিটা আমার বিয়ের বছরের। উঠোনে তখনো ওই আমগাছটা ছিল। আমার পাশে দাঁড়ানো মেয়েটি আমার ননদ, "
        "যে বিয়ের প্রথম বছরেই জ্বরে মারা যায়। ছবির পিছনে কারো হাতে লেখা: “ঘরে ঢোকার আগে নাম জেনো।”",
        "The photograph is from my wedding year, when the mango tree still stood in the courtyard. "
        "The girl beside me is my husband's sister, who died of fever in her first year of marriage. "
        "On the back, in someone else's hand: “Know the name before you let it in.”",
    ),
    "memory.shk_photo.clue": (
        "নাম জানতে হবে। ভূত শুধু মুখ নয়, নামও ধার করে।",
        "A name has to be known. A ghost borrows not only a face but a name.",
    ),
    "memory.look_closer": ("আরও খুঁটিয়ে দেখো", "LOOK CLOSER"),
    "memory.close": ("ফিরে যাও", "STEP BACK"),
    "listen.title": ("দেওয়ালের শব্দ", "THE SOUND IN THE WALL"),
    "listen.intro": (
        "তিনবার শব্দ হবে। প্রতিবার জানাও শব্দটা কোন দিক থেকে এল। শব্দ না শুনলেও “দিক দেখাও” চেপে লেখা দেখতে পারো।",
        "Three sounds will come. Say which side each one came from. If you cannot hear it, press “show direction” for a written clue.",
    ),
    "listen.progress": ("শব্দ %d / %d", "SOUND %d / %d"),
    "listen.left": ("বাঁ দিক", "LEFT"),
    "listen.right": ("ডান দিক", "RIGHT"),
    "listen.correct": ("ঠিক।", "Right."),
    "listen.wrong": ("ভুল দিক। আবার শোনো।", "Wrong side. Listen again."),
    "listen.replay": ("আবার শোনাও", "PLAY AGAIN"),
    "listen.help": ("দিক দেখাও (সহায়তা)", "SHOW DIRECTION (ASSIST)"),
    "listen.help_left": ("শব্দটা বাঁ দিক থেকে এসেছিল।", "The sound came from the left."),
    "listen.help_right": ("শব্দটা ডান দিক থেকে এসেছিল।", "The sound came from the right."),
    "listen.done": ("তিনটে শব্দ। দেওয়াল এখন চুপ।", "Three sounds. The wall is quiet now."),
    "listen.close": ("বন্ধ করো", "CLOSE"),
    "collection.glossary": ("লোকবিশ্বাস", "FOLKLORE"),
    "collection.bookmark": ("চিহ্নিত করো", "BOOKMARK"),
    "collection.bookmarked": ("চিহ্নিত", "BOOKMARKED"),
    "collection.progress": ("পাঠ %d%%", "READ %d%%"),
    "collection.hidden_page": ("লুকোনো পাতা", "HIDDEN PAGE"),
    "collection.commentary": (
        "তিনটে শেষ দেখার পর কথক একটা কথা বলে, যা প্রথম পাঠে বলা যায় না।",
        "After all three endings, the storyteller says something that cannot be said on a first reading.",
    ),
    "narration.replay": ("আবার শোনাও", "REPLAY NARRATION"),
    "narration.skip": ("এড়িয়ে যাও", "SKIP NARRATION"),
    "settings.reduce_startle": ("কম চমকে দেওয়া", "REDUCE STARTLES"),
    "settings.presence_captions": ("অশরীরি শব্দের লেখা", "PRESENCE CAPTIONS"),
    "folklore.term_5": (
        "শাঁখচুন্নি — বিয়ের বাসনায় বাঁধা, শাঁখা-সিঁদুরে চেনা যায়, জল এড়িয়ে চলে।",
        "SHAKCHUNNI — bound to the marriage it never had; known by conch bangles and vermilion; avoids water.",
    ),
    "folklore.term_6": (
        "ব্রহ্মদৈত্য — মৃত ব্রাহ্মণের আত্মা, যা সৎকার না পেলে গাছের নিচে থাকে।",
        "BRAHMADAITYA — the spirit of a dead Brahmin that waits under a tree until the rites are done.",
    ),
    "folklore.term_7": (
        "কঙ্কাল — হাড়, যা নাম ধরে ডাকে এবং ভুলে যাওয়া ঋণ মনে করিয়ে দেয়।",
        "KANKAL — bones that call a name and remind the living of a debt they forgot.",
    ),
    "folklore.term_8": (
        "ক্ষুধিত পাষাণ — পাথর নয়, একটা খিদে; পুরোনো প্রাসাদে রাত কাটালে সে জেগে ওঠে।",
        "KSHUDITA PASHAN — not a stone but a hunger; it wakes when a night is spent in the old palace.",
    ),
    "folklore.term_9": (
        "ছদ্মবেশী — যে অন্যের মুখ পরে; চেনা যায় কণ্ঠ, ছায়া আর আচারে।",
        "CHHADMABESHI — the one who wears another face; known by voice, shadow and ritual.",
    ),
    "folklore.term_10": (
        "জীবিত ও মৃত — সীমান্তটা সবসময় পরিষ্কার নয়; শ্মশান আর ঘরের মধ্যে একটা পথ থাকে।",
        "JIBITO O MRITO — the border is not always clear; there is a path between the pyre and the house.",
    ),
    "folklore.term_11": (
        "হাড়ের প্রান্তর — চার প্রহরের জাগরণ, যেখানে হাড় জোড়া লাগে আর নাম নেয়।",
        "HARER PRANTAR — four watches of keeping awake, where bones assemble and take a name.",
    ),
}


def main() -> None:
    for code, index in (("en", 1), ("bn", 0)):
        path = ROOT / f"data/localization/{code}.json"
        data = json.loads(path.read_text(encoding="utf-8"))
        for key, pair in STRINGS.items():
            data[key] = pair[index]
        path.write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")

    path = ROOT / "scripts/ui/folklore_screen.gd"
    text = path.read_text(encoding="utf-8")
    old = '''\t["ব্রহ্মদৈত্য", "BRAHMADAITYA"],
]'''
    new = '''\t["ব্রহ্মদৈত্য", "BRAHMADAITYA"],
\t["কঙ্কাল", "KANKAL"],
\t["ক্ষুধিত পাষাণ", "KSHUDITA PASHAN"],
\t["ছদ্মবেশী", "CHHADMABESHI"],
\t["জীবিত ও মৃত", "JIBITO O MRITO"],
\t["হাড়ের প্রান্তর", "HARER PRANTAR"],
\t["সিঁদুর", "SINDUR"],
]'''
    if old in text:
        text = text.replace(old, new)
    path.write_text(text, encoding="utf-8")

    path = ROOT / "scripts/ui/settings_screen.gd"
    text = path.read_text(encoding="utf-8")
    old = '''\t_toggle_row(body, "reduce_flashing", "settings.flashing")'''
    new = '''\t_toggle_row(body, "reduce_flashing", "settings.flashing")
\t_toggle_row(body, "reduce_startle", "settings.reduce_startle")
\t_toggle_row(body, "presence_captions", "settings.presence_captions")'''
    if old in text:
        text = text.replace(old, new)
    path.write_text(text, encoding="utf-8")
    print(f"localization: +{len(STRINGS)} keys; glossary and settings extended")


if __name__ == "__main__":
    main()
