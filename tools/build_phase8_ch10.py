#!/usr/bin/env python3
"""Build Phase 8 continuation (Chapter 10) content."""

from __future__ import annotations
import json
from pathlib import Path

import p8_chapter_10

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

def read(path):
    return json.loads(path.read_text(encoding="utf-8"))

def write(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")

ch10 = p8_chapter_10.CHAPTER
nodes = ch10["nodes"]
write(DATA / "narrative" / "chapter_10.json", {
    "chapter": ch10["chapter"], "title": ch10["title"],
    "start": ch10["start"], "start_room": ch10["start_room"],
    "clock": ch10["clock"], "nodes": nodes,
})

# chapter registry
chapters = read(DATA / "narrative" / "chapters.json")
chapters["chapters"] = [c for c in chapters["chapters"] if c.get("id") != "chapter_10"]
chapters["chapters"].append({
    "id": "chapter_10", "order": 10, "title_key": "chapter.ch10.title",
    "subtitle_key": "chapter.ch10.subtitle", "unlocked": False,
    "file": "res://data/narrative/chapter_10.json", "start": "ch10_arrive_default",
    "start_room": "origin_core", "clock": "07:30", "caretaker": True,
    "rooms": ["origin_core", "final_threshold", "witness_origin"],
    "entry_routes": [
        {"requires": {"flag": "ch9_outcome_map"}, "node": "ch10_arrive_map"},
        {"requires": {"flag": "ch9_outcome_sign"}, "node": "ch10_arrive_sign"},
        {"requires": {"flag": "ch9_outcome_refuse"}, "node": "ch10_arrive_refuse"},
        {"requires": {"flag": "ch9_outcome_witness"}, "node": "ch10_arrive_witness"},
        {"requires": {"flag": "ch9_outcome_leave"}, "node": "ch10_arrive_leave"},
        {"requires": {}, "node": "ch10_arrive_default"},
    ],
})
write(DATA / "narrative" / "chapters.json", chapters)

# ch9 endings unlock chapter_10 (including leave)
ch9 = read(DATA / "narrative" / "chapter_9.json")
for node_id in ("ch9_ending_leave", "ch9_ending_sign", "ch9_ending_refuse", "ch9_ending_witness"):
    if node_id in ch9["nodes"]:
        ending = ch9["nodes"][node_id].get("ending", {})
        if isinstance(ending, dict):
            ending["unlocks"] = ["chapter_10"]
            ending.setdefault("set", {}).setdefault("ch9_outcome_" + node_id.replace("ch9_ending_", ""), True)
write(DATA / "narrative" / "chapter_9.json", ch9)

# rooms
rooms_data = read(DATA / "rooms" / "rooms.json")
rooms = rooms_data["rooms"]
ROOMS = {
 "origin_core": {
    "name_key": "room.origin_core",
    "background": "res://assets/textures/rooms/anomaly_chamber.png",
    "ambience": "res://assets/audio/ambience/room_drone.wav", "fog": 0.20,
    "entity_anchor": [0.50, 0.30, 1.1],
    "exits": [{"label_key": "room.final_threshold", "room": "final_threshold"}],
    "hotspots": [
        {"id": "plinth", "label_key": "hotspot.origin_core.plinth", "rect": [0.40, 0.55, 0.20, 0.18],
         "action": {"type": "inspect", "node": "ch10_core_intro"}},
        {"id": "names", "label_key": "hotspot.origin_core.names", "rect": [0.10, 0.20, 0.14, 0.40],
         "action": {"type": "inspect", "node": "ch10_names"}},
        {"id": "marks", "label_key": "hotspot.origin_core.marks", "rect": [0.76, 0.60, 0.18, 0.16],
         "action": {"type": "inspect", "node": "ch10_marks"}},
        {"id": "ring", "label_key": "hotspot.origin_core.ring", "rect": [0.44, 0.40, 0.12, 0.12],
         "action": {"type": "inspect", "node": "ch10_ring"}},
    ],
 },
 "final_threshold": {
    "name_key": "room.final_threshold",
    "background": "res://assets/textures/rooms/false_exit.png",
    "ambience": "res://assets/audio/ambience/ventilation.wav", "fog": 0.28,
    "entity_anchor": [0.50, 0.34, 1.0],
    "exits": [{"label_key": "room.origin_core", "room": "origin_core"},
              {"label_key": "room.witness_origin", "room": "witness_origin"}],
    "hotspots": [
        {"id": "stone", "label_key": "hotspot.final_threshold.stone", "rect": [0.38, 0.48, 0.24, 0.24],
         "action": {"type": "inspect", "node": "ch10_stone_read"}},
        {"id": "door", "label_key": "hotspot.final_threshold.door", "rect": [0.82, 0.26, 0.12, 0.40],
         "action": {"type": "inspect", "node": "ch10_step"}},
        {"id": "field", "label_key": "hotspot.final_threshold.field", "rect": [0.12, 0.30, 0.16, 0.24],
         "action": {"type": "inspect", "node": "ch10_threshold_intro"}},
    ],
 },
 "witness_origin": {
    "name_key": "room.witness_origin",
    "background": "res://assets/textures/rooms/anomaly_chamber.png",
    "ambience": "res://assets/audio/ambience/entity_breath.wav", "fog": 0.32,
    "entity_anchor": [0.50, 0.30, 1.1],
    "exits": [{"label_key": "room.final_threshold", "room": "final_threshold"}],
    "hotspots": [
        {"id": "book", "label_key": "hotspot.witness_origin.book", "rect": [0.38, 0.48, 0.24, 0.20],
         "action": {"type": "inspect", "node": "ch10_witness_origin"}},
        {"id": "pen", "label_key": "hotspot.witness_origin.pen", "rect": [0.30, 0.40, 0.12, 0.10],
         "action": {"type": "inspect", "node": "ch10_witness_origin"}},
        {"id": "page", "label_key": "hotspot.witness_origin.page", "rect": [0.62, 0.20, 0.18, 0.16],
         "action": {"type": "inspect", "node": "ch10_secret_check"}},
    ],
 },
}
for rid, room in ROOMS.items():
    rooms[rid] = room
write(rooms_path := DATA / "rooms" / "rooms.json", rooms_data)

# evidence
ev = read(DATA / "evidence" / "evidence.json")
new_entries = [
 {"id": "ch10_names", "title": {"en": "The forty-one names", "bn": "একচল্লিশটা নাম"},
  "body": {"en": "C-01 to C-40, and then C-04 again and again. C-04 is not a number. It is a door.",
           "bn": "সি-০১ থেকে সি-৪০, আর তারপর সি-০৪ বারবার। সি-০৪ নম্বর নয়। এটা একটা দরজা।"},
  "room": "origin_core"},
 {"id": "ch10_marks", "title": {"en": "The teeth in the floor", "bn": "মেঝের দাঁত"},
  "body": {"en": "Forty-one teeth set into the floor. The building has been chewing the watch for fifty years.",
           "bn": "মেঝেতে বসানো একচল্লিশটা দাঁত। বাড়ি পঞ্চাশ বছর ধরে দেখা চিবাচ্ছে।"},
  "room": "origin_core"},
 {"id": "ch10_stone", "title": {"en": "The stone at the threshold", "bn": "থ্রেশহোল্ডের পাথর"},
  "body": {"en": "THE WATCHER IS THE WATCHED. THE WATCHED IS THE WATCHER. THE DOOR IS THE MOUTH.",
           "bn": "দেখন দেখা হয়। দেখা দেখন। দরজা মুখ।"},
  "room": "final_threshold"},
]
new_ids = {e["id"] for e in new_entries}
ev["entries"] = [e for e in ev["entries"] if e["id"] not in new_ids] + new_entries
write(DATA / "evidence" / "evidence.json", ev)

# environments
env = read(DATA / "horror" / "environments.json")
env.setdefault("rooms", {})
for rid, values in {
    "origin_core": {"light": 0.40, "fog": 0.15},
    "final_threshold": {"light": 0.35, "damp": 0.30},
    "witness_origin": {"light": 0.20, "sealed": 1.0},
}.items():
    merged = dict(env["rooms"].get(rid, {}))
    merged.update(values)
    env["rooms"][rid] = merged
write(DATA / "horror" / "environments.json", env)

# locales
loc_en = read(DATA / "localization" / "en.json")
loc_bn = read(DATA / "localization" / "bn.json")
room_names = {
 "origin_core": ("Origin core", "অরিজিন কোর"),
 "final_threshold": ("Final threshold", "ফাইনাল থ্রেশহোল্ড"),
 "witness_origin": ("Witness origin", "উইটনেস অরিজিন"),
}
hotspot_labels = {
 "origin_core.plinth": ("Plinth", "প্লিন্থ"),
 "origin_core.names": ("Names", "নামগুলো"),
 "origin_core.marks": ("Marks", "দাগগুলো"),
 "origin_core.ring": ("Iron ring", "ইস্পাতের রিং"),
 "final_threshold.stone": ("Stone", "পাথর"),
 "final_threshold.door": ("Door", "দরজা"),
 "final_threshold.field": ("Field", "মাঠ"),
 "witness_origin.book": ("The book", "বই"),
 "witness_origin.pen": ("The pen", "কলম"),
 "witness_origin.page": ("Loose page", "ঢিলা পাতা"),
}
chapter_keys = {
 "chapter.ch10.title": ("The Last Watch", "শেষ দেখা"),
 "chapter.ch10.subtitle": ("The watch ends where it began.", "দেখা যেখানে শুরু, সেখানেই শেষ।"),
}
for rid, (en, bn) in room_names.items():
    loc_en["room." + rid] = en
    loc_bn["room." + rid] = bn
for key, (en, bn) in hotspot_labels.items():
    loc_en["hotspot." + key] = en
    loc_bn["hotspot." + key] = bn
for key, (en, bn) in chapter_keys.items():
    loc_en[key] = en
    loc_bn[key] = bn
write(DATA / "localization" / "en.json", loc_en)
write(DATA / "localization" / "bn.json", loc_bn)

# art registration
ART = ROOT / "tools" / "generate_cinematic_art.py"
art = ART.read_text(encoding="utf-8")
PALETTE = {"origin_core": "sealed", "final_threshold": "sealed", "witness_origin": "sealed"}
FORM = {"origin_core": "sealed", "final_threshold": "sealed", "witness_origin": "sealed"}
for name, mapping in (("ROOM_PALETTE", PALETTE), ("ROOM_FORM", FORM)):
    start = art.index(name + " = {")
    end = art.index("\n}", start)
    block = art[start:end]
    additions = "".join('\n    "%s": "%s",' % (k, v) for k, v in mapping.items() if ('"%s"' % k) not in block)
    art = art[:end] + additions + art[end:]
ART.write_text(art, encoding="utf-8")

# ch9 leave unlock already patched above
print("phase 8 (chapter 10) content written")