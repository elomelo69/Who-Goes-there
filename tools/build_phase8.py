#!/usr/bin/env python3
"""Build Phase 8 (Chapter 9) content into the project's data files.

    python tools/build_phase8.py
"""

from __future__ import annotations
import json
from pathlib import Path

import p8_chapter_9

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

def read(path):
    return json.loads(path.read_text(encoding="utf-8"))

def write(path, data):
    path.write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")

def C(en, bn, nxt, **kw):
    choice = {"text": {"en": en, "bn": bn}, "next": nxt}
    choice.update(kw)
    return choice

# ---------------------------------------------------------------- chapter 9
ch9 = p8_chapter_9.CHAPTER
nodes = ch9["nodes"]
# fix any missing next for nodes that have choices but no next (fine)

write(DATA / "narrative" / "chapter_9.json", {
    "chapter": ch9["chapter"], "title": ch9["title"],
    "start": ch9["start"], "start_room": ch9["start_room"],
    "clock": ch9["clock"], "nodes": nodes,
})

# chapter registry
chapters = read(DATA / "narrative" / "chapters.json")
chapters["chapters"] = [c for c in chapters["chapters"] if c.get("id") != "chapter_9"]
chapters["chapters"].append({
    "id": "chapter_9", "order": 9, "title_key": "chapter.ch9.title",
    "subtitle_key": "chapter.ch9.subtitle", "unlocked": False,
    "file": "res://data/narrative/chapter_9.json", "start": "ch9_arrive_default",
    "start_room": "witness_chamber", "clock": "06:40", "caretaker": True,
    "rooms": ["witness_chamber", "first_foundation", "origin_room", "lobby"],
    "entry_routes": [
        {"requires": {"flag": "ch8_outcome_map"}, "node": "ch9_arrive_map"},
        {"requires": {"flag": "ch8_outcome_witness"}, "node": "ch9_arrive_witness"},
        {"requires": {"flag": "ch8_outcome_quiet"}, "node": "ch9_arrive_quiet"},
        {"requires": {"flag": "ch8_outcome_stay"}, "node": "ch9_arrive_stay"},
        {"requires": {}, "node": "ch9_arrive_default"},
    ],
})
write(DATA / "narrative" / "chapters.json", chapters)

# chapter 8 endings hand over to chapter 9
ch8_path = DATA / "narrative" / "chapter_8.json"
ch8 = read(ch8_path)
outcome_map = {"ch8_map": "map", "ch8_witness": "witness", "ch8_quiet": "quiet", "ch8_stay": "stay"}
for node_id, ending_id in {
    "ch8_ending_map": "ch8_map", "ch8_ending_witness": "ch8_witness",
    "ch8_ending_quiet": "ch8_quiet", "ch8_ending_stay": "ch8_stay",
}.items():
    if node_id in ch8["nodes"]:
        ending = ch8["nodes"][node_id]["ending"]
        ending["unlocks"] = ["chapter_9"]
        flags = ending.setdefault("set", {})
        flags["ch8_outcome_" + outcome_map[ending_id]] = True
write(ch8_path, ch8)

# rooms
rooms_path = DATA / "rooms" / "rooms.json"
rooms_data = read(rooms_path)
rooms = rooms_data["rooms"]

ROOMS = {
 "witness_chamber": {
    "name_key": "room.witness_chamber",
    "background": "res://assets/textures/rooms/distorted_office.png",
    "ambience": "res://assets/audio/ambience/room_drone.wav", "fog": 0.18,
    "entity_anchor": [0.50, 0.32, 1.0],
    "exits": [{"label_key": "room.lobby", "room": "lobby"},
              {"label_key": "room.first_foundation", "room": "first_foundation"}],
    "hotspots": [
        {"id": "desk", "label_key": "hotspot.witness_chamber.desk", "rect": [0.34, 0.46, 0.26, 0.20],
         "action": {"type": "inspect", "node": "ch9_desk"}},
        {"id": "signatures", "label_key": "hotspot.witness_chamber.signatures", "rect": [0.06, 0.22, 0.14, 0.40],
         "action": {"type": "inspect", "node": "ch9_signatures"}},
        {"id": "door", "label_key": "hotspot.witness_chamber.door", "rect": [0.84, 0.26, 0.10, 0.40],
         "action": {"type": "inspect", "node": "ch9_foundation_door"}},
        {"id": "clock", "label_key": "hotspot.witness_chamber.clock", "rect": [0.46, 0.16, 0.08, 0.10],
         "action": {"type": "inspect", "node": "ch9_chamber_intro"}},
    ],
 },
 "first_foundation": {
    "name_key": "room.first_foundation",
    "background": "res://assets/textures/rooms/archive.png",
    "ambience": "res://assets/audio/ambience/ventilation.wav", "fog": 0.24,
    "entity_anchor": [0.50, 0.34, 1.0],
    "exits": [{"label_key": "room.witness_chamber", "room": "witness_chamber"},
              {"label_key": "room.origin_room", "room": "origin_room"}],
    "hotspots": [
        {"id": "ring", "label_key": "hotspot.first_foundation.ring", "rect": [0.40, 0.62, 0.20, 0.14],
         "action": {"type": "inspect", "node": "ch9_ring"}},
        {"id": "stone", "label_key": "hotspot.first_foundation.stone", "rect": [0.12, 0.30, 0.16, 0.24],
         "action": {"type": "inspect", "node": "ch9_stone"}},
        {"id": "cap", "label_key": "hotspot.first_foundation.cap", "rect": [0.62, 0.18, 0.20, 0.16],
         "action": {"type": "inspect", "node": "ch9_cap"}},
        {"id": "opening", "label_key": "hotspot.first_foundation.opening", "rect": [0.42, 0.78, 0.16, 0.12],
         "action": {"type": "inspect", "node": "ch9_origin_door"}},
    ],
 },
 "origin_room": {
    "name_key": "room.origin_room",
    "background": "res://assets/textures/rooms/anomaly_chamber.png",
    "ambience": "res://assets/audio/ambience/entity_breath.wav", "fog": 0.30,
    "entity_anchor": [0.50, 0.30, 1.1],
    "exits": [{"label_key": "room.first_foundation", "room": "first_foundation"}],
    "hotspots": [
        {"id": "book", "label_key": "hotspot.origin_room.book", "rect": [0.38, 0.48, 0.24, 0.20],
         "action": {"type": "inspect", "node": "ch9_page"}},
        {"id": "table", "label_key": "hotspot.origin_room.table", "rect": [0.30, 0.40, 0.40, 0.28],
         "action": {"type": "inspect", "node": "ch9_table"}},
        {"id": "walls", "label_key": "hotspot.origin_room.walls", "rect": [0.06, 0.20, 0.12, 0.44],
         "action": {"type": "inspect", "node": "ch9_walls"}},
        {"id": "threshold", "label_key": "hotspot.origin_room.threshold", "rect": [0.80, 0.26, 0.12, 0.40],
         "action": {"type": "inspect", "node": "ch9_threshold_door"}},
    ],
 },
}
for rid, room in ROOMS.items():
    rooms[rid] = room
rooms_data["start_room"] = rooms_data.get("start_room", "bedroom")
write(rooms_path, rooms_data)

# puzzles (2)
puzzles_path = DATA / "puzzles" / "puzzles.json"
puzzles = read(puzzles_path)
write(puzzles_path, puzzles)

# evidence
ev_path = DATA / "evidence" / "evidence.json"
evidence = read(ev_path)
new_entries = [
 {"id": "witness_signatures", "title": {"en": "Forty-one signatures", "bn": "একচল্লিশটা সই"},
  "body": {"en": "Forty-one caretakers, one number, one hand. The watch has never been empty.",
           "bn": "একচল্লিশজন কেয়ারটেকার, এক নম্বর, এক হাত। দেখা কখনও ফাঁকা ছিল না।"},
  "room": "witness_chamber"},
 {"id": "witness_ledger", "title": {"en": "Today's ledger page", "bn": "আজকের খাতার পাতা"},
  "body": {"en": "WITNESS PRESENT, 06:40. The pen is warm.",
           "bn": "সাক্ষী উপস্থিত, ০৬:৪০। কলম উষ্ণ।"},
  "room": "witness_chamber"},
 {"id": "foundation_ring", "title": {"en": "The iron ring", "bn": "ইস্পাতের রিং"},
  "body": {"en": "Set into the earth before the building. It hums.",
           "bn": "বাড়ির আগে মাটিতে বসানো। গুনগুন করে।"},
  "room": "first_foundation"},
 {"id": "foundation_marks", "title": {"en": "Marks on the stone", "bn": "পাথরের দাগ"},
  "body": {"en": "Forty-one marks, in no alphabet. One for each witness.",
           "bn": "কোনো বর্ণমালায় নয়, একচল্লিশটা দাগ। প্রতিটা সাক্ষীর জন্য একটা।"},
  "room": "first_foundation"},
 {"id": "witness_appointment", "title": {"en": "The appointment page", "bn": "নিয়োগের পাতা"},
  "body": {"en": "CARETAKER C-04 — WITNESS — APPOINTED. Forty names struck through. Yours is not.",
           "bn": "কেয়ারটেকার সি-০৪ — সাক্ষী — নিযুক্ত। চল্লিশটা নাম কাটা। তোমারটা নয়।"},
  "room": "origin_room"},
]
new_ev_ids = {e["id"] for e in new_entries}
evidence["entries"] = [e for e in evidence["entries"] if e["id"] not in new_ev_ids] + new_entries
write(ev_path, evidence)

# environments
env_path = DATA / "horror" / "environments.json"
env = read(env_path)
env.setdefault("rooms", {})
for rid, values in {
    "witness_chamber": {"light": 0.55, "fog": 0.12},
    "first_foundation": {"light": 0.30, "damp": 0.40, "flicker": 0.15},
    "origin_room": {"light": 0.22, "damp": 0.25, "sealed": 1.0},
}.items():
    merged = dict(env["rooms"].get(rid, {}))
    merged.update(values)
    env["rooms"][rid] = merged
write(env_path, env)

# locales
loc_en = read(DATA / "localization" / "en.json")
loc_bn = read(DATA / "localization" / "bn.json")
room_names = {
 "witness_chamber": ("Witness chamber", "উইটনেস চেম্বার"),
 "first_foundation": ("First foundation", "প্রথম ভিত"),
 "origin_room": ("The origin room", "অরিজিন রুম"),
}
hotspot_labels = {
 "witness_chamber.desk": ("Desk", "ডেস্ক"),
 "witness_chamber.signatures": ("Signatures", "সইগুলো"),
 "witness_chamber.door": ("Second door", "দ্বিতীয় দরজা"),
 "witness_chamber.clock": ("Clock face", "ঘড়ির ডায়াল"),
 "first_foundation.ring": ("Iron ring", "ইস্পাতের রিং"),
 "first_foundation.stone": ("Stone", "পাথর"),
 "first_foundation.cap": ("Concrete cap", "কংক্রিটের ক্যাপ"),
 "first_foundation.opening": ("Low opening", "নিচু খোলা"),
 "origin_room.book": ("The book", "বই"),
 "origin_room.table": ("Table", "টেবিল"),
 "origin_room.walls": ("Walls", "দেয়াল"),
 "origin_room.threshold": ("Threshold", "থ্রেশহোল্ড"),
}
chapter_keys = {
 "chapter.ch9.title": ("The Building Remembers", "বাড়িটা মনে রাখে"),
 "chapter.ch9.subtitle": ("The watch has always had a witness.", "দেখার সবসময় একজন সাক্ষী ছিল।"),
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
PALETTE = {"witness_chamber": "office", "first_foundation": "sealed", "origin_room": "sealed"}
FORM = {"witness_chamber": "office", "first_foundation": "sealed", "origin_room": "sealed"}
for name, mapping in (("ROOM_PALETTE", PALETTE), ("ROOM_FORM", FORM)):
    start = art.index(name + " = {")
    end = art.index("\n}", start)
    block = art[start:end]
    additions = "".join('\n    "%s": "%s",' % (k, v) for k, v in mapping.items() if ('"%s"' % k) not in block)
    art = art[:end] + additions + art[end:]
ART.write_text(art, encoding="utf-8")

print("phase 8 (chapter 9) content written")