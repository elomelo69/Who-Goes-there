"""Wire Episode 01 (নিশির ডাক) into the shared data files.

This is the reusable story-production step: authored episode JSON and narration
JSON stay hand-written, while room wiring, puzzle registration, chapter
registration and bilingual interface strings are applied idempotently here.

    python tools/build_episode_01.py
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
    "nishir_ghar": {
        "name_key": "room.nishir_ghar",
        "background": "res://assets/textures/rooms/nishir_ghar.png",
        "ambience": "res://assets/audio/ambience/room_drone.wav",
        "weather": "rain",
        "hotspots": [
            {"id": "window", "label_key": "hotspot.nishir_ghar.window",
             "rect": [0.615, 0.175, 0.265, 0.325],
             "action": {"type": "inspect", "node": "ep1_window"}},
            {"id": "lantern", "label_key": "hotspot.nishir_ghar.lantern",
             "rect": [0.095, 0.415, 0.085, 0.125],
             "action": {"type": "light"}},
            {"id": "calendar", "label_key": "hotspot.nishir_ghar.calendar",
             "rect": [0.395, 0.195, 0.095, 0.145],
             "action": {"type": "inspect", "node": "ep1_calendar"}},
            {"id": "net", "label_key": "hotspot.nishir_ghar.net",
             "rect": [0.215, 0.575, 0.265, 0.305],
             "action": {"type": "inspect", "node": "ep1_net"}},
            {"id": "door", "label_key": "hotspot.nishir_ghar.door",
             "rect": [0.855, 0.295, 0.115, 0.555],
             "action": {"type": "go", "room": "nishir_uthon"}},
        ],
        "exits": [
            {"room": "nishir_uthon", "label_key": "hotspot.nishir_ghar.door"}
        ],
    },
    "nishir_uthon": {
        "name_key": "room.nishir_uthon",
        "background": "res://assets/textures/rooms/nishir_uthon.png",
        "ambience": "res://assets/audio/ambience/wind_loop.wav",
        "weather": "fog",
        "hotspots": [
            {"id": "well", "label_key": "hotspot.nishir_uthon.well",
             "rect": [0.615, 0.545, 0.225, 0.265],
             "action": {"type": "inspect", "node": "ep1_well"}},
            {"id": "tulsi", "label_key": "hotspot.nishir_uthon.tulsi",
             "rect": [0.155, 0.575, 0.145, 0.225],
             "action": {"type": "inspect", "node": "ep1_tulsi"}},
            {"id": "shed", "label_key": "hotspot.nishir_uthon.shed",
             "rect": [0.035, 0.355, 0.165, 0.305],
             "action": {"type": "inspect", "node": "ep1_shed"}},
            {"id": "lamps", "label_key": "hotspot.nishir_uthon.lamps",
             "rect": [0.395, 0.715, 0.225, 0.125],
             "action": {"type": "inspect", "node": "ep1_lamps", "puzzle": "p_nishi_lamps"}},
            {"id": "gate", "label_key": "hotspot.nishir_uthon.gate",
             "rect": [0.795, 0.435, 0.165, 0.425],
             "action": {"type": "go", "room": "nishir_pukur"}},
            {"id": "house", "label_key": "hotspot.nishir_uthon.house",
             "rect": [0.295, 0.295, 0.145, 0.345],
             "action": {"type": "go", "room": "nishir_ghar"}},
        ],
        "exits": [
            {"room": "nishir_pukur", "label_key": "hotspot.nishir_uthon.gate"},
            {"room": "nishir_ghar", "label_key": "hotspot.nishir_uthon.house"},
        ],
    },
    "nishir_pukur": {
        "name_key": "room.nishir_pukur",
        "background": "res://assets/textures/rooms/nishir_pukur.png",
        "ambience": "res://assets/audio/ambience/wind_loop.wav",
        "weather": "fog",
        "hotspots": [
            {"id": "water", "label_key": "hotspot.nishir_pukur.water",
             "rect": [0.195, 0.545, 0.605, 0.305],
             "action": {"type": "inspect", "node": "ep1_water"}},
            {"id": "boat", "label_key": "hotspot.nishir_pukur.boat",
             "rect": [0.615, 0.615, 0.245, 0.185],
             "action": {"type": "inspect", "node": "ep1_boat"}},
            {"id": "banyan", "label_key": "hotspot.nishir_pukur.banyan",
             "rect": [0.025, 0.115, 0.305, 0.605],
             "action": {"type": "inspect", "node": "ep1_banyan"}},
            {"id": "path", "label_key": "hotspot.nishir_pukur.path",
             "rect": [0.855, 0.455, 0.125, 0.445],
             "action": {"type": "go", "room": "nishir_uthon"}},
        ],
        "exits": [
            {"room": "nishir_uthon", "label_key": "hotspot.nishir_pukur.path"}
        ],
    },
}


PUZZLE_DEF = {
    "id": "p_nishi_lamps",
    "kind": "toggles",
    "room": "nishir_uthon",
    "hotspot": "lamps",
    "difficulty": 2,
    "title": {"bn": "উঠোনের প্রদীপ", "en": "The Courtyard Lamps"},
    "prompt": {
        "bn": "উঠোনের চার কোণে চারটা মাটির প্রদীপ। গ্রামের নিয়ম মেনে শুধু একই উচ্চতার প্রদীপগুলো জ্বালাও।",
        "en": "Four clay lamps at the courtyard corners. By village custom, light only the lamps on the same level.",
    },
    "clue": {
        "bn": "দুটো প্রদীপ উঁচু কাঠের আসনে, দুটো নিচে মাটিতে। মাটির প্রদীপগুলোই একই উচ্চতায়।",
        "en": "Two lamps stand on high wooden seats, two sit on the ground. The ones on the ground share the same level.",
    },
    "hint": {
        "bn": "দুটো জ্বালাতে হবে। নিচের দুটো বেছে নাও।",
        "en": "Light two. Choose the two that sit low.",
    },
    "fail": {
        "bn": "শিখাগুলো কেঁপে ওঠে, তারপর নিভে যায়। উঠোনের বাতাস ঠান্ডা হয়ে আসে।",
        "en": "The flames shiver and go out. The courtyard air turns cold.",
    },
    "solved_log": {
        "bn": "নিচের দুই প্রদীপ জ্বালালে উঠোনের বাতাস স্থির হলো।",
        "en": "Lighting the two low lamps steadied the courtyard air.",
    },
    "config": {
        "count": 4,
        "labels": [
            {"bn": "উঁচু আসন · পূর্ব", "en": "High seat · east"},
            {"bn": "মাটি · পূর্ব", "en": "Ground · east"},
            {"bn": "উঁচু আসন · পশ্চিম", "en": "High seat · west"},
            {"bn": "মাটি · পশ্চিম", "en": "Ground · west"},
        ],
        "solution": [1, 3],
    },
    "reward": {"flag": "ep1_lamps_done", "sanity": 1.0},
}


CHAPTER_DEF = {
    "id": "episode_01",
    "order": 11,
    "episode": "episode_01",
    "title_key": "chapter.ep1.title",
    "subtitle_key": "chapter.ep1.subtitle",
    "file": "res://data/narrative/episode_01.json",
    "start": "ep1_open",
    "start_room": "nishir_ghar",
    "clock": "23:40",
    "unlocked": True,
    "rooms": ["nishir_ghar", "nishir_uthon", "nishir_pukur"],
}


LOCALIZATION = {
    "app.title": ("লোককথা", "লোককথা"),
    "app.subtitle": ("A BENGALI FOLK-HORROR ANTHOLOGY", "বাংলার ভয়ের গল্পসমগ্র"),
    "app.tagline": ("Stories told after dark, by someone who was there.", "অন্ধকারের পরে বলা গল্প, যিনি সেখানে ছিলেন তাঁর মুখে।"),
    "app.build": ("BUILD 0.10.0 · PHASE R2", "বিল্ড ০.১০.০ · ধাপ R2"),
    "menu.new_game": ("START A TALE", "গল্প শুরু করুন"),
    "menu.continue": ("CONTINUE", "চালিয়ে যান"),
    "menu.chapters": ("COLLECTION OF TALES", "গল্পসমগ্র"),
    "menu.folklore": ("FOLKLORE", "লোকবিশ্বাস"),
    "chapter.ep1.title": ("The Midnight Caller", "নিশির ডাক"),
    "chapter.ep1.subtitle": ("EPISODE ONE · A VOICE OUTSIDE", "প্রথম পর্ব · বাইরের ডাক"),
    "episode.collection.title": ("COLLECTION OF TALES", "গল্পসমগ্র"),
    "episode.collection.subtitle": ("BENGALI FOLK HORROR · ANTHOLOGY", "বাংলা লোকভয় · গল্পসমগ্র"),
    "episode.status.playable": ("PLAYABLE", "খেলা যায়"),
    "episode.status.draft": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.rights.original": ("ORIGINAL STORY", "মৌলিক গল্প"),
    "episode.01.title": ("নিশির ডাক · The Midnight Caller", "নিশির ডাক"),
    "episode.01.synopsis": (
        "A voice outside a village house calls a name that is almost your own. Three writings, one well, and a lamp that should not be burning.",
        "গ্রামের বাড়ির বাইরে থেকে একটা কণ্ঠ এমন একটা নাম ধরে ডাকে, যা প্রায় তোমারই। তিনটে লেখা, একটা কুয়ো, আর একটা প্রদীপ যা জ্বলছে না থাকার কথা।",
    ),
    "episode.01.duration": ("15–25 MINUTES", "১৫–২৫ মিনিট"),
    "episode.02.title": ("শেষ নৌকা · The Last Boat", "শেষ নৌকা"),
    "episode.02.synopsis": ("A night crossing where the far bank keeps moving.", "রাতের নৌকায় পারাপার, যেখানে ওপারের চর সরে যায়।"),
    "episode.02.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.03.title": ("কুয়াশার স্টেশন · The Station in the Mist", "কুয়াশার স্টেশন"),
    "episode.03.synopsis": ("A rural platform, two timetables, and one train that is never listed.", "গ্রামের প্ল্যাটফর্ম, দুটো সময়সূচি, আর এমন এক ট্রেন যা কোনো তালিকায় নেই।"),
    "episode.03.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.04.title": ("বন্ধ দরজার ওপারে · Beyond the Locked Door", "বন্ধ দরজার ওপারে"),
    "episode.04.synopsis": ("A sealed room in the family house, and a photograph with one more person in it than there should be.", "পৈতৃক বাড়ির বন্ধ ঘর, আর একটা ছবি যেখানে থাকার কথা নয় এমন একজন আছে।"),
    "episode.04.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.05.title": ("আলেয়া · Lights Across the Marsh", "আলেয়া"),
    "episode.05.synopsis": ("Lights cross the marsh at night, keeping pace with anyone who walks.", "রাতে বিলের ওপরে আলো জ্বলে, যার সঙ্গে পথচারীর তাল মেলে।"),
    "episode.05.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.06.title": ("বটগাছের ছায়া · The Banyan Tree's Shadow", "বটগাছের ছায়া"),
    "episode.06.synopsis": ("Two families remember the same night differently, and the tree remembers both.", "দুটো পরিবার একই রাত আলাদা করে মনে রাখে, আর গাছটা দুটোই মনে রাখে।"),
    "episode.06.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.07.title": ("হারানো উঠান · The Forgotten Courtyard", "হারানো উঠান"),
    "episode.07.synopsis": ("An abandoned household tells its story through what was left behind.", "পরিত্যক্ত বাড়ি তার গল্প বলে যা পড়ে ছিল তার মধ্য দিয়ে।"),
    "episode.07.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "episode.08.title": ("কথকের শেষ গল্প · The Storyteller's Final Tale", "কথকের শেষ গল্প"),
    "episode.08.synopsis": ("The narrator finally tells one story in his own voice.", "কথক অবশেষে নিজের গলায় একটা গল্প বলেন।"),
    "episode.08.duration": ("IN PREPARATION", "প্রস্তুতিতে"),
    "room.nishir_ghar": ("The Village House", "গ্রামের ঘর"),
    "room.nishir_uthon": ("The Courtyard", "উঠোন"),
    "room.nishir_pukur": ("The Pond at Night", "রাতের পুকুর"),
    "hotspot.nishir_ghar.window": ("The window", "জানালা"),
    "hotspot.nishir_ghar.lantern": ("The hurricane lantern", "হারিকেন"),
    "hotspot.nishir_ghar.calendar": ("The wall almanac", "দেয়ালের পঞ্জিকা"),
    "hotspot.nishir_ghar.net": ("The mosquito net", "মশারি"),
    "hotspot.nishir_ghar.door": ("The courtyard door", "উঠোনের দরজা"),
    "hotspot.nishir_uthon.well": ("The well", "কুয়ো"),
    "hotspot.nishir_uthon.tulsi": ("The tulsi", "তুলসী"),
    "hotspot.nishir_uthon.shed": ("The shed", "চালাঘর"),
    "hotspot.nishir_uthon.lamps": ("The courtyard lamps", "উঠোনের প্রদীপ"),
    "hotspot.nishir_uthon.gate": ("The path to the pond", "পুকুরের পথ"),
    "hotspot.nishir_uthon.house": ("Back inside", "ঘরে ফেরো"),
    "hotspot.nishir_pukur.water": ("The pond water", "পুকুরের জল"),
    "hotspot.nishir_pukur.boat": ("The boat", "নৌকা"),
    "hotspot.nishir_pukur.banyan": ("The banyan tree", "বটগাছ"),
    "hotspot.nishir_pukur.path": ("The path back", "ফেরার পথ"),
    "narrator.subtitle": ("NARRATION", "কথকের কথা"),
    "narrator.replay": ("REPLAY", "আবার শোনো"),
    "narrator.skip": ("SKIP", "এড়িয়ে যাও"),
    "narrator.voiced": ("VOICED", "কণ্ঠসহ"),
    "narrator.text_only": ("TEXT NARRATION", "লিখিত কথন"),
    "settings.ui_language": ("INTERFACE LANGUAGE", "ইন্টারফেসের ভাষা"),
    "settings.story_language": ("STORY LANGUAGE", "গল্পের ভাষা"),
    "settings.narration_language": ("NARRATOR LANGUAGE", "কথকের ভাষা"),
    "settings.subtitle_language": ("SUBTITLE LANGUAGE", "সাবটাইটেলের ভাষা"),
    "settings.narration_volume": ("NARRATION VOLUME", "কথকের স্বর"),
    "settings.narration_autoplay": ("PLAY NARRATION", "কথন বাজাও"),
    "settings.subtitles": ("SUBTITLES", "সাবটাইটেল"),
}


def load(path: Path) -> dict:
    return json.loads(path.read_text(encoding="utf-8"))


def dump(path: Path, data: dict) -> None:
    path.write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")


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
