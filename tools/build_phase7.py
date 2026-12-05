#!/usr/bin/env python3
"""Build Phase 7 content into the project's data files.

    python tools/build_phase7.py

Reads the authored modules in tools/p7_*.py and writes:
  data/narrative/chapter_6.json, chapter_7.json, chapter_8.json
  data/narrative/chapters.json            (three new chapters, ch5 unlocks)
  data/rooms/rooms.json                   (17 rooms, plant-room hatch)
  data/puzzles/puzzles.json               (18 new puzzles)
  data/horror/sequences.json              (6 new sequences)
  data/evidence/evidence.json             (55 new records)
  data/horror/environments.json           (room defaults)
  data/localization/en.json, bn.json      (room/hotspot/chapter strings)
  tools/generate_cinematic_art.py         (palette + form registrations)

The script is idempotent: existing Phase 7 ids are replaced rather than
duplicated, so it can be run again after editing any content module.
"""

from __future__ import annotations

import json
from pathlib import Path

import p7_chapter_6
import p7_chapter_7
import p7_chapter_8
import p7_rooms
import p7_puzzles
import p7_evidence
import p7_extra_nodes
import p7_locales

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

def read(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))

def write(path: Path, data) -> None:
    path.write_text(json.dumps(data, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8")

def C(en, bn, nxt, **kw):
    choice = {"text": {"en": en, "bn": bn}, "next": nxt}
    choice.update(kw)
    return choice

# ---------------------------------------------------------------------------
# Chapter 6 — add the plant-room hatch and close every dead end
# ---------------------------------------------------------------------------

ch6 = p7_chapter_6.CHAPTER
n6 = ch6["nodes"]
n6["ch6_hatch"] = {
    "text": {"en": "The floor mat has been pulled back and a steel hatch sits under it, painted the same grey as the floor. The ladder below is wet to the fourth rung.\n\nThe plant room has no basement on any plan.",
           "bn": "মেঝের ম্যাট সরানো, নিচে ইস্পাতের হ্যাচ, মেঝের মতোই ধূসর রঙ। নিচের মই চতুর্থ ধাপ পর্যন্ত ভেজা।\n\nকোনো নকশায় প্ল্যান্ট রুমের বেসমেন্ট নেই।"},
    "room": "plant_room",
    "choices": [
        C("Climb down.", "নিচে নামো।", "ch6_stair_intro"),
        C("Leave it for now.", "এখন থাক।", "ch6_return_up"),
    ],
}
n6["ch6_flood_gate"]["choices"].append(C("Trace the water to the drain.", "পানি ধরে ড্রেন পর্যন্ত যাও।", "ch6_drain"))
n6["ch6_pump"]["next"] = "ch6_flood_gate"
n6["ch6_waterline"]["next"] = "ch6_flood_gate"
n6["ch6_cable"]["next"] = "ch6_flood_gate"
n6["ch6_drain"]["next"] = "ch6_flood_gate"
n6["ch6_exhaust"]["next"] = "ch6_generator_door"
n6["ch6_crates"]["next"] = "ch6_store_door"
n6["ch6_child_coat"]["next"] = "ch6_store_door"
n6["ch6_manifest"]["next"] = "ch6_store_door"
n6["ch6_maint_log"]["next"] = "ch6_office_door"
n6["ch6_plans"]["next"] = "ch6_office_door"
n6["ch6_staff_photo"]["next"] = "ch6_office_door"
n6["ch6_typewriter"]["next"] = "ch6_office_door"
n6["ch6_tunnel_warning"]["next"] = "ch6_tunnel_door"
n6["ch6_tunnel_listen"]["next"] = "ch6_tunnel_door"
n6["ch6_plate"]["next"] = "ch6_stair_intro"
n6["ch6_door_listen"]["next"] = "ch6_stair_intro"
n6["ch6_tunnel_door"]["choices"].append(C("Take stock before you decide.", "সিদ্ধান্তের আগে হিসাব নাও।", "ch6_final"))
n6["ch6_return_up"].setdefault("choices", []).append(C("Look under the mat by the ladder.", "মইয়ের পাশে ম্যাটের নিচে দেখো।", "ch6_hatch"))

# ---------------------------------------------------------------------------
# Chapter 7 — connect the child's flat and close dead ends
# ---------------------------------------------------------------------------

ch7 = p7_chapter_7.CHAPTER
n7 = ch7["nodes"]
n7["ch7_floor_intro"]["choices"].append(C("Check the last flat on the floor.", "তলার শেষ ফ্ল্যাট দেখো।", "ch7_child_room"))
n7["ch7_child_room"]["choices"].append(C("Go back to the landing.", "ল্যান্ডিংয়ে ফিরে যাও।", "ch7_final"))
for node, back in {
    "ch7_lift_panel": "ch7_floor_intro", "ch7_nameplates": "ch7_floor_intro",
    "ch7_tea": "ch7_communal", "ch7_radio": "ch7_communal", "ch7_seating": "ch7_communal",
    "ch7_tv": "ch7_communal", "ch7_doorframe": "ch7_flat_door",
    "ch7_exercise_book": "ch7_flat_inside", "ch7_mirror": "ch7_flat_inside",
    "ch7_wardrobe": "ch7_flat_inside", "ch7_about_rukhi": "ch7_who",
    "ch7_why_stayed": "ch7_who", "ch7_cabinets": "ch7_records_door",
    "ch7_terminal": "ch7_records_door", "ch7_folders": "ch7_records_door",
    "ch7_desk_ledger": "ch7_records_door", "ch7_drawings": "ch7_child_room",
    "ch7_toybox": "ch7_child_room", "ch7_bed": "ch7_child_room",
    "ch7_window": "ch7_child_room",
}.items():
    if node in n7:
        n7[node]["next"] = back

# ---------------------------------------------------------------------------
# Chapter 8 — reach the office and close dead ends
# ---------------------------------------------------------------------------

ch8 = p7_chapter_8.CHAPTER
n8 = ch8["nodes"]
n8["ch8_corridor_intro"]["choices"].append(C("Open the security office door.", "সিকিউরিটি অফিসের দরজা খোলো।", "ch8_office"))
n8["ch8_stair_intro"].setdefault("choices", []).append(C("Watch the landing above.", "ওপরের ল্যান্ডিং দেখো।", "ch8_sighting_stair"))
n8["ch8_chamber"].setdefault("choices", []).append(C("Look at the figure in the cold.", "ঠান্ডার মূর্তিটা দেখো।", "ch8_core_figure"))
n8["ch8_core_gate"].setdefault("choices", []).append(C("Open the inner door.", "ভেতরের দরজা খোলো।", "ch8_chamber"))

# ---------------------------------------------------------------------------
# Additional investigation nodes
# ---------------------------------------------------------------------------

EXTRA_LABELS = {
    "ch6_ladder": ("Read the rungs.", "ধাপগুলো পড়ো।"),
    "ch6_stair_draught": ("Follow the draught.", "বাতাস ধরে যাও।"),
    "ch6_door_numbers": ("Read the pencil count.", "পেনসিলের হিসাব পড়ো।"),
    "ch6_drain_grate": ("Look down the drain.", "ড্রেনে তাকাও।"),
    "ch6_gen_plate": ("Read the maker's plate.", "নির্মাতার প্লেট পড়ো।"),
    "ch6_store_shelves": ("Check the last shelf.", "শেষ তাক দেখো।"),
    "ch6_office_calendar": ("Read the calendar.", "ক্যালেন্ডার পড়ো।"),
    "ch6_tunnel_air": ("Test the air at the door.", "দরজার বাতাস পরীক্ষা করো।"),
    "ch7_lift_inside": ("Check the lift mirror.", "লিফটের আয়না দেখো।"),
    "ch7_landing_salt": ("Look at the salt.", "লবণটা দেখো।"),
    "ch7_flat_door_marks": ("Read the door frame.", "দরজার ফ্রেম পড়ো।"),
    "ch7_kettle": ("Touch the kettle.", "কেটলি ছোঁও।"),
    "ch7_records_light": ("Test the strip light.", "স্ট্রিপ লাইট পরীক্ষা করো।"),
    "ch7_records_mould": ("Read the damage report.", "ড্যামেজ রিপোর্ট পড়ো।"),
    "ch7_communal_photo": ("Study the photograph.", "ছবিটা দেখো।"),
    "ch7_child_shoes": ("Look at the shoes.", "জুতো দুটো দেখো।"),
    "ch8_door_count_again": ("Count the doors again.", "আবার দরজা গোনো।"),
    "ch8_clock_back": ("Listen to the clock.", "ঘড়িতে কান দাও।"),
    "ch8_stair_echo": ("Listen to your steps.", "নিজের পায়ের শব্দ শোনো।"),
    "ch8_landing_rain": ("Watch the rain.", "বৃষ্টি দেখো।"),
    "ch8_office_tape": ("Play the cassette.", "ক্যাসেট চালাও।"),
    "ch8_exit_rain": ("Feel the door.", "দরজা ছোঁও।"),
    "ch8_lobby_desk": ("Read the porter's ledger.", "পোর্টারের খাতা পড়ো।"),
    "ch8_chamber_air": ("Test the air.", "বাতাস পরীক্ষা করো।"),
}

for chapter, extras in ((ch6, p7_extra_nodes.CH6), (ch7, p7_extra_nodes.CH7), (ch8, p7_extra_nodes.CH8)):
    for nid, node in extras.items():
        chapter["nodes"][nid] = node
        hub = chapter["nodes"].get(node["next"])
        if hub is not None:
            label = EXTRA_LABELS[nid]
            hub.setdefault("choices", []).append(C(label[0], label[1], nid))

# Repair any authoring escape artefacts before serialising.
def clean(value):
    if isinstance(value, str):
        return value.replace('\\"', '"')
    if isinstance(value, list):
        return [clean(v) for v in value]
    if isinstance(value, dict):
        return {k: clean(v) for k, v in value.items()}
    return value

for chapter in (ch6, ch7, ch8):
    chapter["nodes"] = clean(chapter["nodes"])
for node, back in {
    "ch8_count": "ch8_corridor_intro", "ch8_clock": "ch8_corridor_intro",
    "ch8_note": "ch8_eleventh_door", "ch8_riser": "ch8_corridor_intro",
    "ch8_stair_loop": "ch8_stair_intro", "ch8_stair_window": "ch8_stair_intro",
    "ch8_landing_door": "ch8_stair_intro", "ch8_sighting_stair": "ch8_stair_intro",
    "ch8_log_ahead": "ch8_office", "ch8_feed": "ch8_office", "ch8_chair": "ch8_office",
    "ch8_exit_sign": "ch8_false_exit_door", "ch8_taxi": "ch8_false_exit_door",
    "ch8_lobby_ledger": "ch8_core_gate", "ch8_ring": "ch8_chamber",
    "ch8_listen_flat": "ch8_chamber", "ch8_ring_panel": "ch8_chamber",
    "ch8_core_figure": "ch8_chamber", "ch8_core_gate": "ch8_chamber",
}.items():
    if node in n8:
        n8[node]["next"] = back

for chapter in (ch6, ch7, ch8):
    write(DATA / "narrative" / (chapter["chapter"] + ".json"), {
        "chapter": chapter["chapter"], "title": chapter["title"],
        "start": chapter["start"], "start_room": chapter["start_room"],
        "clock": chapter.get("clock", "06:00"), "nodes": chapter["nodes"],
    })

# ---------------------------------------------------------------------------
# Chapter registry
# ---------------------------------------------------------------------------

chapters = read(DATA / "narrative" / "chapters.json")
existing = {c["id"] for c in chapters["chapters"] if isinstance(c, dict)}
registry = [
    {"id": "chapter_6", "order": 6, "title_key": "chapter.ch6.title",
     "subtitle_key": "chapter.ch6.subtitle", "unlocked": False,
     "file": "res://data/narrative/chapter_6.json", "start": "ch6_arrive_default",
     "start_room": "basement_plant_stair", "clock": "04:40", "caretaker": True,
     "rooms": ["plant_room", "basement_plant_stair", "flooded_corridor", "generator_room",
               "underground_store", "maintenance_office", "sealed_tunnel", "lobby"],
     "entry_routes": [
         {"requires": {"flag": "ch5_outcome_seal"}, "node": "ch6_arrive_seal"},
         {"requires": {"flag": "ch5_outcome_name"}, "node": "ch6_arrive_name"},
         {"requires": {"flag": "ch5_outcome_four_a"}, "node": "ch6_arrive_four_a"},
         {"requires": {"flag": "ch5_outcome_morning"}, "node": "ch6_arrive_morning"},
         {"requires": {}, "node": "ch6_arrive_default"},
     ]},
    {"id": "chapter_7", "order": 7, "title_key": "chapter.ch7.title",
     "subtitle_key": "chapter.ch7.subtitle", "unlocked": False,
     "file": "res://data/narrative/chapter_7.json", "start": "ch7_arrive_default",
     "start_room": "forgotten_floor", "clock": "05:40", "caretaker": True,
     "rooms": ["forgotten_floor", "old_caretaker_flat", "records_office", "communal_room",
               "child_bedroom", "lobby"],
     "entry_routes": [
         {"requires": {"flag": "ch6_outcome_records"}, "node": "ch7_arrive_records"},
         {"requires": {"flag": "ch6_outcome_tunnel"}, "node": "ch7_arrive_tunnel"},
         {"requires": {"flag": "ch6_outcome_sealed"}, "node": "ch7_arrive_sealed"},
         {"requires": {"flag": "ch6_outcome_flood"}, "node": "ch7_arrive_flood"},
         {"requires": {}, "node": "ch7_arrive_default"},
     ]},
    {"id": "chapter_8", "order": 8, "title_key": "chapter.ch8.title",
     "subtitle_key": "chapter.ch8.subtitle", "unlocked": False,
     "file": "res://data/narrative/chapter_8.json", "start": "ch8_arrive_default",
     "start_room": "endless_corridor", "clock": "06:00", "caretaker": True,
     "rooms": ["endless_corridor", "repeating_stair", "inverted_apartment",
               "distorted_office", "false_exit", "anomaly_chamber", "lobby"],
     "entry_routes": [
         {"requires": {"flag": "ch7_outcome_exposed"}, "node": "ch8_arrive_exposed"},
         {"requires": {"flag": "ch7_outcome_wrong"}, "node": "ch8_arrive_wrong"},
         {"requires": {"flag": "ch7_outcome_silent"}, "node": "ch8_arrive_silent"},
         {"requires": {"flag": "ch7_outcome_ward"}, "node": "ch8_arrive_ward"},
         {"requires": {}, "node": "ch8_arrive_default"},
     ]},
]
chapters["chapters"] = [c for c in chapters["chapters"] if c.get("id") not in
                        {"chapter_6", "chapter_7", "chapter_8"}] + registry
write(DATA / "narrative" / "chapters.json", chapters)

# Chapter 5 endings now hand over to Chapter 6 and set an outcome flag.
ch5_path = DATA / "narrative" / "chapter_5.json"
ch5 = read(ch5_path)
outcome_map = {"ch5_seal": "seal", "ch5_name": "name", "ch5_four_a": "four_a", "ch5_morning": "morning"}
for node_id, ending_id in {
    "ch5_ending_seal": "ch5_seal", "ch5_ending_name": "ch5_name",
    "ch5_ending_four_a": "ch5_four_a", "ch5_ending_morning": "ch5_morning",
}.items():
    ending = ch5["nodes"][node_id]["ending"]
    ending["unlocks"] = ["chapter_6"]
    flags = ending.setdefault("set", {})
    flags["ch5_outcome_" + outcome_map[ending_id]] = True
write(ch5_path, ch5)

# ---------------------------------------------------------------------------
# Rooms
# ---------------------------------------------------------------------------

rooms_path = DATA / "rooms" / "rooms.json"
rooms_data = read(rooms_path)
rooms = rooms_data["rooms"]
for rid, room in p7_rooms.ROOMS.items():
    rooms[rid] = room
plant = rooms["plant_room"]
if not any(h.get("id") == "hatch" for h in plant["hotspots"]):
    plant["hotspots"].append({
        "id": "hatch", "label_key": "hotspot.plant_room.hatch",
        "rect": [0.30, 0.72, 0.20, 0.14],
        "action": {"type": "inspect", "node": "ch6_hatch"},
    })
PUZZLE_NODES = {
    "p_underground_power": "ch6_board_hint", "p_flood_pump": "ch6_pump",
    "p_fuel_log": "ch6_gen_panel", "p_return_meter": "ch6_gen_panel",
    "p_store_manifest": "ch6_manifest", "p_three_plans": "ch6_plans",
    "p_tunnel_keypad": "ch6_tunnel_door", "p_exercise_book": "ch7_exercise_book",
    "p_flat_lock": "ch7_wardrobe", "p_records_index": "ch7_cabinets",
    "p_tenancy_pairs": "ch7_folders", "p_drawings": "ch7_drawings",
    "p_toybox": "ch7_toybox", "p_child_dial": "ch7_window",
    "p_floor_numbers": "ch8_clock", "p_inverted_object": "ch8_note",
    "p_core_sigil": "ch8_ring_panel", "p_first_names": "ch8_ring",
}
for puzzle in p7_puzzles.PUZZLES:
    room = rooms[puzzle["room"]]
    for hotspot in room["hotspots"]:
        if hotspot["id"] == puzzle["hotspot"]:
            hotspot["action"] = {"type": "inspect", "node": PUZZLE_NODES[puzzle["id"]],
                                 "puzzle": puzzle["id"]}
for room in rooms.values():
    for hotspot in room.get("hotspots", []):
        action = hotspot.get("action", {})
        if isinstance(action, dict) and action.get("node") == "ch7_inside":
            action["node"] = "ch7_flat_inside"
rooms_data["start_room"] = rooms_data.get("start_room", "bedroom")
write(rooms_path, rooms_data)

# ---------------------------------------------------------------------------
# Puzzles, sequences, evidence
# ---------------------------------------------------------------------------

puzzles_path = DATA / "puzzles" / "puzzles.json"
puzzles = read(puzzles_path)
new_ids = {p["id"] for p in p7_puzzles.PUZZLES}
puzzles["puzzles"] = [p for p in puzzles["puzzles"] if p["id"] not in new_ids] + p7_puzzles.PUZZLES
write(puzzles_path, puzzles)

seq_path = DATA / "horror" / "sequences.json"
sequences = read(seq_path)
new_seq = {s["id"] for s in p7_puzzles.SEQUENCES}
sequences["sequences"] = [s for s in sequences["sequences"] if s["id"] not in new_seq] + p7_puzzles.SEQUENCES
write(seq_path, sequences)

ev_path = DATA / "evidence" / "evidence.json"
evidence = read(ev_path)
new_ev = {e["id"] for e in p7_evidence.ENTRIES}
evidence["entries"] = [e for e in evidence["entries"] if e["id"] not in new_ev] + p7_evidence.ENTRIES
conclusions = evidence.setdefault("conclusions", [])
for c in [
    {"id": "c_level_b", "title": {"en": "A level that was built and unbuilt", "bn": "তৈরি হওয়া আর মুছে ফেলা লেভেল"},
     "body": {"en": "The 1973 plate, the manifest for a fifth floor and the three conflicting plans describe the same thing: a level that existed before the building opened and was removed from every official drawing afterwards.",
              "bn": "১৯৭৩-এর প্লেট, পঞ্চম তলার ম্যানিফেস্ট আর তিনটে বিরোধী নকশা একই কথা বলে: বাড়ি খোলার আগেই এমন লেভেল ছিল, যা পরে প্রতিটা সরকারি নকশা থেকে মুছে ফেলা হয়েছে।"},
     "requires": ["level_b_plate", "missing_floor_manifest"], "flag": "concluded_level_b", "sanity": 4.0, "contradiction": True},
    {"id": "c_witnessed_shift", "title": {"en": "The shift has always had a witness", "bn": "শিফটের সাক্ষী সবসময় ছিল"},
     "body": {"en": "Forty-one caretaker numbers, one repeated signature and a ledger that names a witness rather than an employee: the building has never needed a caretaker. It has needed someone to see it.",
              "bn": "একচল্লিশটা কেয়ারটেকার নম্বর, একই সই বারবার, আর এমন খাতা যা কর্মীর বদলে সাক্ষীর নাম লেখে: বাড়ির কখনও কেয়ারটেকার দরকার হয়নি। দরকার হয়েছে কাউকে দেখতে।"},
     "requires": ["caretaker_ring", "witness_line"], "flag": "concluded_witness", "sanity": 3.0, "contradiction": False},
    {"id": "c_rukhi", "title": {"en": "The child in the coat", "bn": "কোটের শিশু"},
     "body": {"en": "A dry coat, a school book and a photograph name Rukhsana Haque, who went down the vent tunnel in 1974 and was never registered as missing, because no register ever admitted she lived there.",
              "bn": "শুকনো কোট, স্কুলের খাতা আর একটা ছবি রুকসানা হকের নাম বলে, যে ১৯৭৪-এ ভেন্ট টানেলে নেমেছিল, নিখোঁজের তালিকায় ওঠেনি, কারণ কোনো রেজিস্ট্রি কখনও স্বীকার করেনি সে সেখানে থাকত।"},
     "requires": ["child_coat", "rukhsana_exercise_book"], "flag": "concluded_rukhi", "sanity": 4.0, "contradiction": False},
    {"id": "c_false_exit", "title": {"en": "The exit is inside", "bn": "বেরোনোর পথ ভেতরে"},
     "body": {"en": "An exit sign with this building's address, a taxi waiting for 3 ¾ and a fire exit that opens into the lobby: the ways out are part of the architecture, not a way past it.",
              "bn": "এই বাড়ির ঠিকানা লেখা এজিট সাইন, ৩ ¾-এর জন্য অপেক্ষারত ট্যাক্সি, আর লবিতে খোলা ফায়ার এজিট: বেরোনোর পথগুলো স্থাপত্যের অংশ, স্থাপত্যের বাইরে যাওয়ার উপায় নয়।"},
     "requires": ["exit_sign_address", "taxi_fare"], "flag": "concluded_false_exit", "sanity": 2.0, "contradiction": True},
]:
    conclusions[:] = [x for x in conclusions if x.get("id") != c["id"]] + [c]
write(ev_path, evidence)

# ---------------------------------------------------------------------------
# Environment defaults
# ---------------------------------------------------------------------------

env_path = DATA / "horror" / "environments.json"
env = read(env_path)
env.setdefault("rooms", {})
for rid, values in {
    "basement_plant_stair": {"light": 0.30, "damp": 0.55, "flicker": 0.25},
    "flooded_corridor": {"light": 0.25, "damp": 0.95, "flicker": 0.30},
    "generator_room": {"light": 0.45, "damp": 0.20},
    "underground_store": {"light": 0.38, "damp": 0.35},
    "maintenance_office": {"light": 0.55, "damp": 0.20},
    "sealed_tunnel": {"light": 0.18, "damp": 0.30, "sealed": 1.0},
    "forgotten_floor": {"light": 0.52, "damp": 0.15, "flicker": 0.20},
    "old_caretaker_flat": {"light": 0.62, "damp": 0.10},
    "records_office": {"light": 0.60, "damp": 0.10},
    "communal_room": {"light": 0.58, "screen": 1.0},
    "child_bedroom": {"light": 0.40, "damp": 0.10},
    "endless_corridor": {"light": 0.48, "flicker": 0.40},
    "repeating_stair": {"light": 0.35, "flicker": 0.30},
    "inverted_apartment": {"light": 0.30, "damp": 0.20},
    "distorted_office": {"light": 0.42, "screen": 1.0, "flicker": 0.35},
    "false_exit": {"light": 0.50, "door_open": 1.0},
    "anomaly_chamber": {"light": 0.22, "damp": 0.25, "sealed": 1.0},
}.items():
    merged = dict(env["rooms"].get(rid, {}))
    merged.update(values)
    env["rooms"][rid] = merged
write(env_path, env)

# ---------------------------------------------------------------------------
# Electrical circuits (the underground board and the emergency ring)
# ---------------------------------------------------------------------------

circuits_path = DATA / "electrical" / "circuits.json"
board = read(circuits_path)
board_ids = {c["id"] for c in board["circuits"]}
for circuit in [
    {"id": "generator", "name": {"en": "Standby generator", "bn": "স্ট্যান্ডবাই জেনারেটর"},
     "amps": 6, "rooms": ["generator_room"], "default": False, "kind": "equipment"},
    {"id": "emergency_lights", "name": {"en": "Emergency lighting", "bn": "ইমার্জেন্সি আলো"},
     "amps": 2, "rooms": ["basement_plant_stair", "flooded_corridor", "sealed_tunnel"],
     "default": True, "kind": "light"},
]:
    if circuit["id"] not in board_ids:
        board["circuits"].append(circuit)
write(circuits_path, board)

# ---------------------------------------------------------------------------
# Localisation
# ---------------------------------------------------------------------------

LOCALES = {"en": 0, "bn": 1}
for locale, index in LOCALES.items():
    path = DATA / "localization" / (locale + ".json")
    data = read(path)
    for rid, pair in p7_locales.ROOM_NAMES.items():
        data["room." + rid] = pair[index]
    for key, pair in p7_locales.HOTSPOT_LABELS.items():
        data["hotspot." + key] = pair[index]
    for key, pair in p7_locales.CHAPTERS.items():
        data[key] = pair[index]
    data["hotspot.plant_room.hatch"] = ("Hatch" if locale == "en" else "হ্যাচ")
    write(path, data)

# ---------------------------------------------------------------------------
# Art registration
# ---------------------------------------------------------------------------

ART = ROOT / "tools" / "generate_cinematic_art.py"
art = ART.read_text(encoding="utf-8")
PALETTE = {
    "basement_plant_stair": "utility", "flooded_corridor": "corridor",
    "generator_room": "utility", "underground_store": "archive",
    "maintenance_office": "office", "sealed_tunnel": "sealed",
    "forgotten_floor": "corridor", "old_caretaker_flat": "apartment",
    "records_office": "office", "communal_room": "hall",
    "child_bedroom": "apartment", "endless_corridor": "corridor",
    "repeating_stair": "corridor", "inverted_apartment": "apartment",
    "distorted_office": "office", "false_exit": "corridor",
    "anomaly_chamber": "sealed",
}
FORM = {
    "basement_plant_stair": "utility", "flooded_corridor": "corridor",
    "generator_room": "utility", "underground_store": "shelves",
    "maintenance_office": "office", "sealed_tunnel": "sealed",
    "forgotten_floor": "corridor", "old_caretaker_flat": "interior",
    "records_office": "office", "communal_room": "hall",
    "child_bedroom": "interior", "endless_corridor": "corridor",
    "repeating_stair": "stair", "inverted_apartment": "interior",
    "distorted_office": "office", "false_exit": "doorway",
    "anomaly_chamber": "sealed",
}
for name, mapping in (("ROOM_PALETTE", PALETTE), ("ROOM_FORM", FORM)):
    start = art.index(name + " = {")
    end = art.index("\n}", start)
    block = art[start:end]
    additions = "".join('\n    "%s": "%s",' % (k, v) for k, v in mapping.items() if ('"%s"' % k) not in block)
    art = art[:end] + additions + art[end:]
ART.write_text(art, encoding="utf-8")

print("phase 7 content written")
