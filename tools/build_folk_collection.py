"""Wire the first লোককথা collection into the shared data files.

Authored story JSON stays hand-written (`data/narrative/folk_01.json`,
`data/narration/folk_01.json`, `data/episodes/*.json`). This script registers
the chapter's rooms, puzzle, chapter entry and bilingual interface strings
idempotently.

    python tools/build_folk_collection.py
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ROOMS = ROOT / "data" / "rooms" / "rooms.json"
PUZZLES = ROOT / "data" / "puzzles" / "puzzles.json"
CHAPTERS = ROOT / "data" / "narrative" / "chapters.json"
EN = ROOT / "data" / "localization" / "en.json"
BN = ROOT / "data" / "localization" / "bn.json"


ROOM_DEFS = {
    "shak_angin": {
        "name_key": "room.shak_angin",
        "background": "res://assets/textures/rooms/shak_angin.png",
        "ambience": "res://assets/audio/ambience/wind_loop.wav",
        "weather": "rain",
        "hotspots": [
            {"id": "pot", "label_key": "hotspot.shak_angin.pot",
             "rect": [0.115, 0.615, 0.115, 0.205],
             "action": {"type": "inspect", "node": "shk_pot"}},
            {"id": "tulsi", "label_key": "hotspot.shak_angin.tulsi",
             "rect": [0.725, 0.475, 0.135, 0.305],
             "action": {"type": "inspect", "node": "shk_tulsi"}},
            {"id": "inner", "label_key": "hotspot.shak_angin.inner",
             "rect": [0.855, 0.315, 0.115, 0.485],
             "action": {"type": "go", "room": "shak_ghar"}},
            {"id": "kitchen", "label_key": "hotspot.shak_angin.kitchen",
             "rect": [0.025, 0.335, 0.125, 0.465],
             "action": {"type": "go", "room": "shak_kitchen"}},
            {"id": "path", "label_key": "hotspot.shak_angin.path",
             "rect": [0.415, 0.705, 0.185, 0.225],
             "action": {"type": "go", "room": "shak_ghat"}},
        ],
        "exits": [
            {"room": "shak_kitchen", "label_key": "hotspot.shak_angin.kitchen"},
            {"room": "shak_ghar", "label_key": "hotspot.shak_angin.inner"},
            {"room": "shak_ghat", "label_key": "hotspot.shak_angin.path"},
        ],
    },
    "shak_kitchen": {
        "name_key": "room.shak_kitchen",
        "background": "res://assets/textures/rooms/shak_kitchen.png",
        "ambience": "res://assets/audio/ambience/room_drone.wav",
        "weather": "none",
        "hotspots": [
            {"id": "hearth", "label_key": "hotspot.shak_kitchen.hearth",
             "rect": [0.095, 0.605, 0.255, 0.235],
             "action": {"type": "inspect", "node": "shk_hearth"}},
            {"id": "vessels", "label_key": "hotspot.shak_kitchen.vessels",
             "rect": [0.525, 0.425, 0.175, 0.195],
             "action": {"type": "inspect", "node": "shk_vessels"}},
            {"id": "turmeric", "label_key": "hotspot.shak_kitchen.turmeric",
             "rect": [0.785, 0.515, 0.095, 0.135],
             "action": {"type": "inspect", "node": "shk_turmeric"}},
            {"id": "niche", "label_key": "hotspot.shak_kitchen.niche",
             "rect": [0.395, 0.195, 0.145, 0.205],
             "action": {"type": "inspect", "node": "shk_signs", "puzzle": "p_shak_signs"}},
            {"id": "back", "label_key": "hotspot.shak_kitchen.back",
             "rect": [0.895, 0.305, 0.085, 0.495],
             "action": {"type": "go", "room": "shak_angin"}},
        ],
        "exits": [
            {"room": "shak_angin", "label_key": "hotspot.shak_kitchen.back"},
        ],
    },
    "shak_ghar": {
        "name_key": "room.shak_ghar",
        "background": "res://assets/textures/rooms/shak_ghar.png",
        "ambience": "res://assets/audio/ambience/room_drone.wav",
        "weather": "none",
        "hotspots": [
            {"id": "mirror", "label_key": "hotspot.shak_ghar.mirror",
             "rect": [0.705, 0.265, 0.115, 0.185],
             "action": {"type": "inspect", "node": "shk_mirror"}},
            {"id": "shankha", "label_key": "hotspot.shak_ghar.shankha",
             "rect": [0.195, 0.495, 0.125, 0.105],
             "action": {"type": "inspect", "node": "shk_shankha"}},
            {"id": "bed", "label_key": "hotspot.shak_ghar.bed",
             "rect": [0.075, 0.625, 0.295, 0.255],
             "action": {"type": "inspect", "node": "shk_bed"}},
            {"id": "wife", "label_key": "hotspot.shak_ghar.wife",
             "rect": [0.435, 0.415, 0.185, 0.405],
             "action": {"type": "inspect", "node": "shk_wife"}},
            {"id": "back", "label_key": "hotspot.shak_ghar.back",
             "rect": [0.895, 0.315, 0.085, 0.485],
             "action": {"type": "go", "room": "shak_angin"}},
        ],
        "exits": [
            {"room": "shak_angin", "label_key": "hotspot.shak_ghar.back"},
        ],
    },
    "shak_ghat": {
        "name_key": "room.shak_ghat",
        "background": "res://assets/textures/rooms/shak_ghat.png",
        "ambience": "res://assets/audio/ambience/wind_loop.wav",
        "weather": "fog",
        "hotspots": [
            {"id": "tree", "label_key": "hotspot.shak_ghat.tree",
             "rect": [0.075, 0.175, 0.265, 0.625],
             "action": {"type": "inspect", "node": "shk_tree"}},
            {"id": "water", "label_key": "hotspot.shak_ghat.water",
             "rect": [0.405, 0.625, 0.515, 0.255],
             "action": {"type": "inspect", "node": "shk_water"}},
            {"id": "path", "label_key": "hotspot.shak_ghat.path",
             "rect": [0.855, 0.395, 0.125, 0.465],
             "action": {"type": "go", "room": "shak_angin"}},
        ],
        "exits": [
            {"room": "shak_angin", "label_key": "hotspot.shak_ghat.path"},
        ],
    },
}


PUZZLE_DEF = {
    "id": "p_shak_signs",
    "kind": "toggles",
    "room": "shak_kitchen",
    "hotspot": "niche",
    "difficulty": 2,
    "title": {"bn": "তিনটে চিহ্ন", "en": "Three Signs"},
    "prompt": {
        "bn": "ওঝার কুলুঙ্গির সামনে বসে ভাবো: ঘরের মেয়েটার মধ্যে কোন তিনটে জিনিস মানুষের নয়?",
        "en": "Sit before the ojha's niche and decide: which three things in the woman of this house are not human?",
    },
    "clue": {
        "bn": "উনুনের ছাইয়ে পোড়া পায়ের ছাপ, উঁচু তাক থেকে নামানো বাটি, আর আয়নায় দেরিতে নড়া হাত।",
        "en": "A scorched footprint in the hearth ash, a bowl taken from a high shelf, and a hand that moves late in the mirror.",
    },
    "hint": {
        "bn": "তিনটে বেছে নাও। ভেজা শাড়ি আর শাঁখা মানুষেরও হতে পারে।",
        "en": "Choose three. A wet sari and conch bangles can belong to a human too.",
    },
    "fail": {
        "bn": "কুলুঙ্গির প্রদীপ নিভে গেল। ভুল চিহ্ন বেছেছ।",
        "en": "The niche lamp gutters out. You chose the wrong signs.",
    },
    "solved_log": {
        "bn": "তিনটে চিহ্ন মিলল: পোড়া পা, লম্বা হাত, দেরিতে নড়া প্রতিবিম্ব।",
        "en": "Three signs agree: a burnt foot, a long arm, a late reflection.",
    },
    "config": {
        "count": 5,
        "labels": [
            {"bn": "ছাইয়ে পোড়া পায়ের ছাপ", "en": "A scorched footprint in the ash"},
            {"bn": "উঁচু তাক থেকে নামানো বাটি", "en": "A bowl taken from a high shelf"},
            {"bn": "আয়নায় দেরিতে নড়া হাত", "en": "A hand that moves late in the mirror"},
            {"bn": "ভেজা শাড়ি", "en": "A wet sari"},
            {"bn": "খোলা শাঁখা", "en": "Conch bangles set aside"},
        ],
        "solution": [0, 1, 2],
    },
    "reward": {"flag": "shk_signs_done", "sanity": 1.0},
}


CHAPTER_DEF = {
    "id": "folk_01",
    "order": 11,
    "episode": "folk_01",
    "title_key": "chapter.folk_01.title",
    "subtitle_key": "chapter.folk_01.subtitle",
    "file": "res://data/narrative/folk_01.json",
    "start": "shk_open",
    "start_room": "shak_angin",
    "clock": "19:20",
    "unlocked": True,
    "rooms": ["shak_angin", "shak_kitchen", "shak_ghar", "shak_ghat"],
}


LOCALIZATION = {
    "chapter.folk_01.title": ("শাকচুন্নি · The Ghostly Wife", "শাকচুন্নি"),
    "chapter.folk_01.subtitle": ("CHAPTER ONE · A GHOSTLY WIFE", "প্রথম অধ্যায় · এক ভূতুড়ে বউ"),
    "room.shak_angin": ("The Courtyard", "উঠোন"),
    "room.shak_kitchen": ("The Kitchen", "রান্নাঘর"),
    "room.shak_ghar": ("The Inner Room", "ভেতরের ঘর"),
    "room.shak_ghat": ("The Tank Ghat", "পুকুরঘাট"),
    "hotspot.shak_angin.pot": ("The water jar", "জলের কলসি"),
    "hotspot.shak_angin.tulsi": ("The tulsi", "তুলসী"),
    "hotspot.shak_angin.kitchen": ("The kitchen door", "রান্নাঘরের দরজা"),
    "hotspot.shak_angin.inner": ("The inner room", "ভেতরের ঘর"),
    "hotspot.shak_angin.path": ("The path to the tank", "পুকুরের পথ"),
    "hotspot.shak_kitchen.hearth": ("The hearth", "উনুন"),
    "hotspot.shak_kitchen.vessels": ("The brass vessels", "পিতলের বাসন"),
    "hotspot.shak_kitchen.turmeric": ("The turmeric pot", "হলুদের কৌটা"),
    "hotspot.shak_kitchen.niche": ("The ojha's niche", "ওঝার কুলুঙ্গি"),
    "hotspot.shak_kitchen.back": ("Back to the courtyard", "উঠোনে ফেরো"),
    "hotspot.shak_ghar.wife": ("Bhadra", "ভদ্রা"),
    "hotspot.shak_ghar.mirror": ("The mirror", "আয়না"),
    "hotspot.shak_ghar.shankha": ("The conch bangles", "শাঁখা"),
    "hotspot.shak_ghar.bed": ("The bed", "বিছানা"),
    "hotspot.shak_ghar.back": ("Back to the courtyard", "উঠোনে ফেরো"),
    "hotspot.shak_ghat.tree": ("The tree by the tank", "পুকুরপাড়ের গাছ"),
    "hotspot.shak_ghat.water": ("The tank water", "পুকুরের জল"),
    "hotspot.shak_ghat.path": ("The path home", "ঘরের পথ"),

    "episode.folk_01.title": ("শাকচুন্নি · The Ghostly Wife", "শাকচুন্নি"),
    "episode.folk_01.synopsis": (
        "A wife comes back from the tank with dry feet and impossible speed. Her mother-in-law has one night to decide what is sitting in her house.",
        "পুকুর থেকে ফিরে বউয়ের পায়ে কাদা নেই, কাজ শেষ হয় অসম্ভব দ্রুত। শাশুড়ির হাতে এক রাত—ঘরে বসে থাকা জিনিসটা কী, তা ঠিক করতে।",
    ),
    "episode.folk_01.duration": ("15–20 MINUTES", "১৫–২০ মিনিট"),
    "episode.folk_02.title": ("মণিহারা · The Lost Jewels", "মণিহারা"),
    "episode.folk_02.synopsis": (
        "A merchant trusts his strongroom more than his wife, and returns to find both empty.",
        "ব্যবসায়ী নিজের সিন্দুককে বউয়ের চেয়ে বেশি বিশ্বাস করে; ফিরে এসে দেখে দুটোই খালি।",
    ),
    "episode.folk_02.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.folk_03.title": ("ব্রহ্মদৈত্য · The Haunted Banyan", "ব্রহ্মদৈত্য"),
    "episode.folk_03.synopsis": (
        "A poor Brahmin befriends the ghost under the village banyan and learns what the village owes its dead.",
        "দরিদ্র ব্রাহ্মণ গ্রামের বটগাছের নিচে ব্রহ্মদৈত্যের সঙ্গে বন্ধুত্ব করে, আর জানতে পারে গ্রাম তার মৃতদের কী ঋণী।",
    ),
    "episode.folk_03.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.folk_04.title": ("কঙ্কাল · The Skeleton", "কঙ্কাল"),
    "episode.folk_04.synopsis": (
        "A medical student's skeleton asks for its bones back, one memory at a time.",
        "মেডিক্যাল ছাত্রের ঘরের কঙ্কাল একে একে তার হাড় ফেরত চায়—প্রতিটা হাড়ের সঙ্গে একটা স্মৃতি।",
    ),
    "episode.folk_04.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.folk_05.title": ("ছদ্মবেশী ভূত · The Impostor", "ছদ্মবেশী ভূত"),
    "episode.folk_05.synopsis": (
        "A ghost takes a Brahmin's place in his house and in his court case. Prove which man is alive.",
        "ভূত ব্রাহ্মণের ঘর আর মামলা—দুটোই দখল করে নেয়। প্রমাণ করতে হবে, কোন মানুষটা জীবিত।",
    ),
    "episode.folk_05.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.folk_06.title": ("ক্ষুধিত পাষাণ · The Hungry Stones", "ক্ষুধিত পাষাণ"),
    "episode.folk_06.synopsis": (
        "One night in a deserted marble palace, and a court that has waited a hundred years for its lord.",
        "পরিত্যক্ত পাথরের প্রাসাদে এক রাত, আর এক দরবার যা শ' বছর ধরে তার প্রভুর অপেক্ষায়।",
    ),
    "episode.folk_06.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.folk_07.title": ("জীবিত ও মৃত · Living or Dead?", "জীবিত ও মৃত"),
    "episode.folk_07.synopsis": (
        "A widow wakes on her own funeral pyre and walks home to a village that has decided she is a ghost.",
        "বিধবা নিজের চিতার ওপর জেগে ওঠে, আর ফিরে যায় এমন গ্রামে যেখানে সবাই তাকে প্রেত বলে ঠিক করে ফেলেছে।",
    ),
    "episode.folk_07.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.folk_08.title": ("হাড়ের প্রান্তর · The Field of Bones", "হাড়ের প্রান্তর"),
    "episode.folk_08.synopsis": (
        "Four friends keep watch while a hermit assembles a skeleton, and each watch is asked to keep a vow.",
        "চার বন্ধু পাহারা দেয়, আর এক সন্ন্যাসী হাড় জোড়া লাগায়; প্রতি প্রহরে একটা প্রতিজ্ঞা রাখতে হয়।",
    ),
    "episode.folk_08.duration": ("IN PREPARATION", "প্রস্তুতিতে"),

    "collection.heading": ("COLLECTION OF TALES", "গল্পসমগ্র"),
    "collection.subtitle": ("EIGHT TALES FROM BENGALI LITERATURE AND FOLKLORE", "বাংলা সাহিত্য ও লোককথার আটটা গল্প"),
    "collection.author": ("AUTHOR", "লেখক"),
    "collection.source": ("SOURCE", "উৎস"),
    "collection.adaptation": ("ADAPTATION", "রূপান্তর"),
    "collection.rights.public_domain": ("PUBLIC DOMAIN", "পাবলিক ডোমেইন"),
    "collection.kind.traditional_folklore": ("TRADITIONAL FOLKLORE", "প্রচলিত লোককথা"),
    "collection.kind.literary_adaptation": ("LITERARY ADAPTATION", "সাহিত্য রূপান্তর"),
    "collection.play": ("ENTER TALE", "গল্পে প্রবেশ"),
    "collection.in_development": ("IN DEVELOPMENT", "প্রস্তুতিতে"),
    "collection.endings": ("ENDINGS FOUND", "পাওয়া সমাপ্তি"),
    "collection.archive": ("ARCHIVE · WHO GOES THERE?", "সংগ্রহ · WHO GOES THERE?"),
    "collection.archive_note": ("The original ten-chapter campaign is preserved here.", "মূল দশ অধ্যায়ের অভিযান এখানে সংরক্ষিত।"),
    "collection.credits_note": (
        "Adapted from public-domain sources. No published translation is reproduced.",
        "পাবলিক ডোমেইন উৎস থেকে রূপান্তরিত। কোনো প্রকাশিত অনুবাদ ব্যবহার করা হয়নি।",
    ),
}


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def dump(path: Path, data: dict) -> None:
    with path.open("w", encoding="utf-8", newline="\n") as handle:
        handle.write(json.dumps(data, ensure_ascii=False, indent="\t") + "\n")


def main() -> int:
    rooms_data = load(ROOMS)
    rooms = rooms_data.setdefault("rooms", {})
    for room_id, room in ROOM_DEFS.items():
        rooms[room_id] = room
    dump(ROOMS, rooms_data)

    puzzles_data = load(PUZZLES)
    puzzles = puzzles_data.setdefault("puzzles", [])
    puzzles = [p for p in puzzles if p.get("id") != PUZZLE_DEF["id"]]
    puzzles.append(PUZZLE_DEF)
    puzzles_data["puzzles"] = puzzles
    dump(PUZZLES, puzzles_data)

    chapters_data = load(CHAPTERS)
    chapters = chapters_data.setdefault("chapters", [])
    chapters = [c for c in chapters if c.get("id") != CHAPTER_DEF["id"]]
    # The retired demonstration episode moves after the collection.
    for entry in chapters:
        if entry.get("id") == "episode_01":
            entry["order"] = 12
    chapters.append(CHAPTER_DEF)
    chapters_data["chapters"] = chapters
    dump(CHAPTERS, chapters_data)

    en = load(EN)
    bn = load(BN)
    for key, (english, bengali) in LOCALIZATION.items():
        en[key] = english
        bn[key] = bengali
    dump(EN, en)
    dump(BN, bn)

    print(f"rooms={len(rooms)} puzzles={len(puzzles)} chapters={len(chapters)} loc_keys={len(en)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
