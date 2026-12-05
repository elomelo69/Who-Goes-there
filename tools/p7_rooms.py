"""Room, hotspot and exit definitions for Phase 7 (Chapters 6-8).

Hotspot ids deliberately reuse the prop vocabulary the cinematic renderer
understands (panel, pipes, cabinet, shelves, door, stairs, notice, clock,
photos, mirror, bed, table, chair, monitors, gauge, phone, window, lamp,
drain, tub), so every clickable rectangle has a painted object under it.
"""

PLANT = "plant_room"
AMB_VENT = "res://assets/audio/ambience/ventilation.wav"
AMB_STAIR = "res://assets/audio/ambience/stairwell_hum.wav"
AMB_ARCHIVE = "res://assets/audio/ambience/archive_hum.wav"
AMB_FLAT = "res://assets/audio/ambience/flat_hum.wav"
AMB_LAUNDRY = "res://assets/audio/ambience/laundry_hum.wav"
AMB_NIGHT = "res://assets/audio/ambience/night_lobby.wav"
AMB_ENTITY = "res://assets/audio/ambience/entity_breath.wav"
AMB_ROOM = "res://assets/audio/ambience/room_drone.wav"

def H(hid, label, rect, **action):
    return {"id": hid, "label_key": "hotspot.%s" % label, "rect": rect, "action": action}

def INSPECT(hid, label, rect, node):
    return H(hid, label, rect, type="inspect", node=node)

def PUZZLE(hid, label, rect, puzzle, node=""):
    action = {"type": "inspect", "puzzle": puzzle}
    if node:
        action["node"] = node
    return {"id": hid, "label_key": "hotspot.%s" % label, "rect": rect, "action": action}

def SEQUENCE(hid, label, rect, sequence, node=""):
    action = {"type": "inspect", "sequence": sequence}
    if node:
        action["node"] = node
    return {"id": hid, "label_key": "hotspot.%s" % label, "rect": rect, "action": action}

ROOMS = {}

# ---------------------------------------------------------------------------
# Chapter 6 — beneath the building
# ---------------------------------------------------------------------------

ROOMS["basement_plant_stair"] = {
    "name_key": "room.basement_plant_stair",
    "background": "res://assets/textures/rooms/basement_plant_stair.png",
    "ambience": AMB_VENT, "fog": 0.20,
    "entity_anchor": [0.62, 0.34, 1.0],
    "exits": [
        {"label_key": "room.plant_room", "room": "plant_room"},
        {"label_key": "room.flooded_corridor", "room": "flooded_corridor"},
    ],
    "hotspots": [
        INSPECT("door", "basement_plant_stair.door", [0.40, 0.28, 0.13, 0.36], "ch6_door_listen"),
        INSPECT("panel", "basement_plant_stair.panel", [0.08, 0.40, 0.11, 0.18], "ch6_board_hint"),
        PUZZLE("fuse", "basement_plant_stair.fuse", [0.20, 0.36, 0.09, 0.12], "p_underground_power", "ch6_stair_intro"),
        INSPECT("notice", "basement_plant_stair.notice", [0.74, 0.29, 0.10, 0.12], "ch6_plate"),
        INSPECT("stairs", "basement_plant_stair.stairs", [0.60, 0.58, 0.30, 0.30], "ch6_stair_intro"),
    ],
}

ROOMS["flooded_corridor"] = {
    "name_key": "room.flooded_corridor",
    "background": "res://assets/textures/rooms/flooded_corridor.png",
    "ambience": AMB_VENT, "fog": 0.24,
    "entity_anchor": [0.50, 0.30, 0.95],
    "exits": [
        {"label_key": "room.basement_plant_stair", "room": "basement_plant_stair"},
        {"label_key": "room.generator_room", "room": "generator_room"},
    ],
    "hotspots": [
        PUZZLE("drain", "flooded_corridor.drain", [0.46, 0.70, 0.10, 0.12], "p_flood_pump"),
        INSPECT("pipes", "flooded_corridor.pipes", [0.05, 0.30, 0.12, 0.24], "ch6_waterline"),
        SEQUENCE("phone", "flooded_corridor.phone", [0.28, 0.44, 0.08, 0.14], "seq_underground_phone", "ch6_cable"),
        INSPECT("damp", "flooded_corridor.damp", [0.60, 0.52, 0.16, 0.20], "ch6_drain"),
        INSPECT("door", "flooded_corridor.door", [0.82, 0.30, 0.10, 0.34], "ch6_generator_door"),
    ],
}

ROOMS["generator_room"] = {
    "name_key": "room.generator_room",
    "background": "res://assets/textures/rooms/generator_room.png",
    "ambience": AMB_VENT, "fog": 0.22,
    "entity_anchor": [0.30, 0.32, 1.05],
    "exits": [
        {"label_key": "room.flooded_corridor", "room": "flooded_corridor"},
        {"label_key": "room.underground_store", "room": "underground_store"},
    ],
    "hotspots": [
        INSPECT("boiler", "generator_room.generator", [0.34, 0.36, 0.22, 0.26], "ch6_gen_panel"),
        INSPECT("pipes", "generator_room.exhaust", [0.62, 0.30, 0.14, 0.22], "ch6_exhaust"),
        PUZZLE("cabinet", "generator_room.logs", [0.76, 0.44, 0.12, 0.20], "p_fuel_log"),
        PUZZLE("gauge", "generator_room.gauge", [0.18, 0.32, 0.09, 0.14], "p_return_meter"),
        INSPECT("door", "generator_room.door", [0.06, 0.30, 0.10, 0.34], "ch6_store_door"),
    ],
}

ROOMS["underground_store"] = {
    "name_key": "room.underground_store",
    "background": "res://assets/textures/rooms/underground_store.png",
    "ambience": AMB_ARCHIVE, "fog": 0.16,
    "entity_anchor": [0.58, 0.30, 1.0],
    "exits": [
        {"label_key": "room.generator_room", "room": "generator_room"},
        {"label_key": "room.maintenance_office", "room": "maintenance_office"},
    ],
    "hotspots": [
        INSPECT("shelves", "underground_store.crates", [0.05, 0.18, 0.24, 0.52], "ch6_crates"),
        INSPECT("cabinet", "underground_store.coat", [0.40, 0.38, 0.10, 0.16], "ch6_child_coat"),
        PUZZLE("ledger", "underground_store.manifest", [0.64, 0.36, 0.13, 0.16], "p_store_manifest"),
        INSPECT("door", "underground_store.door", [0.84, 0.26, 0.10, 0.40], "ch6_office_door"),
    ],
}

ROOMS["maintenance_office"] = {
    "name_key": "room.maintenance_office",
    "background": "res://assets/textures/rooms/maintenance_office.png",
    "ambience": AMB_VENT, "fog": 0.18,
    "entity_anchor": [0.50, 0.34, 1.0],
    "exits": [
        {"label_key": "room.underground_store", "room": "underground_store"},
        {"label_key": "room.sealed_tunnel", "room": "sealed_tunnel"},
    ],
    "hotspots": [
        INSPECT("desk", "maintenance_office.log", [0.36, 0.50, 0.24, 0.20], "ch6_maint_log"),
        PUZZLE("drawer", "maintenance_office.plans", [0.08, 0.26, 0.12, 0.28], "p_three_plans"),
        INSPECT("photos", "maintenance_office.staff_photo", [0.68, 0.22, 0.12, 0.14], "ch6_staff_photo"),
        INSPECT("console", "maintenance_office.typewriter", [0.66, 0.48, 0.12, 0.16], "ch6_typewriter"),
        INSPECT("door", "maintenance_office.door", [0.86, 0.26, 0.10, 0.40], "ch6_tunnel_door"),
    ],
}

ROOMS["sealed_tunnel"] = {
    "name_key": "room.sealed_tunnel",
    "background": "res://assets/textures/rooms/sealed_tunnel.png",
    "ambience": AMB_ENTITY, "fog": 0.28,
    "entity_anchor": [0.46, 0.30, 1.1],
    "exits": [
        {"label_key": "room.maintenance_office", "room": "maintenance_office"},
    ],
    "hotspots": [
        PUZZLE("door", "sealed_tunnel.keypad", [0.42, 0.28, 0.16, 0.20], "p_tunnel_keypad"),
        INSPECT("pipes", "sealed_tunnel.warning", [0.22, 0.30, 0.10, 0.12], "ch6_tunnel_warning"),
        SEQUENCE("phone", "sealed_tunnel.listen", [0.66, 0.38, 0.09, 0.14], "seq_sea_tunnel", "ch6_tunnel_listen"),
        INSPECT("notice", "sealed_tunnel.stock", [0.40, 0.52, 0.18, 0.16], "ch6_final"),
    ],
}

# ---------------------------------------------------------------------------
# Chapter 7 — the forgotten residents
# ---------------------------------------------------------------------------

ROOMS["forgotten_floor"] = {
    "name_key": "room.forgotten_floor",
    "background": "res://assets/textures/rooms/forgotten_floor.png",
    "ambience": AMB_NIGHT, "fog": 0.18,
    "entity_anchor": [0.52, 0.32, 1.0],
    "exits": [
        {"label_key": "room.lobby", "room": "lobby"},
        {"label_key": "room.communal_room", "room": "communal_room"},
        {"label_key": "room.records_office", "room": "records_office"},
        {"label_key": "room.old_caretaker_flat", "room": "old_caretaker_flat"},
        {"label_key": "room.child_bedroom", "room": "child_bedroom"},
    ],
    "hotspots": [
        INSPECT("notice", "forgotten_floor.nameplates", [0.16, 0.52, 0.08, 0.10], "ch7_nameplates"),
        INSPECT("door", "forgotten_floor.caretaker_door", [0.42, 0.28, 0.10, 0.36], "ch7_flat_door"),
        INSPECT("lift", "forgotten_floor.lift", [0.80, 0.30, 0.13, 0.34], "ch7_lift_panel"),
        INSPECT("clock", "forgotten_floor.clock", [0.46, 0.16, 0.07, 0.10], "ch7_floor_intro"),
        INSPECT("photos", "forgotten_floor.drawings", [0.26, 0.26, 0.10, 0.14], "ch7_final"),
    ],
}

ROOMS["old_caretaker_flat"] = {
    "name_key": "room.old_caretaker_flat",
    "background": "res://assets/textures/rooms/old_caretaker_flat.png",
    "ambience": AMB_FLAT, "fog": 0.14,
    "entity_anchor": [0.44, 0.30, 1.0],
    "exits": [
        {"label_key": "room.forgotten_floor", "room": "forgotten_floor"},
    ],
    "hotspots": [
        PUZZLE("ledger", "old_caretaker_flat.exercise_book", [0.28, 0.55, 0.16, 0.16], "p_exercise_book"),
        INSPECT("mirror", "old_caretaker_flat.mirror", [0.58, 0.24, 0.13, 0.22], "ch7_mirror"),
        PUZZLE("wardrobe", "old_caretaker_flat.wardrobe", [0.78, 0.34, 0.13, 0.32], "p_flat_lock"),
        SEQUENCE("chair", "old_caretaker_flat.chair", [0.32, 0.44, 0.10, 0.20], "seq_waiting_decades", "ch7_sit"),
        INSPECT("bed", "old_caretaker_flat.bed", [0.08, 0.48, 0.18, 0.24], "ch7_inside"),
    ],
}

ROOMS["records_office"] = {
    "name_key": "room.records_office",
    "background": "res://assets/textures/rooms/records_office.png",
    "ambience": AMB_ARCHIVE, "fog": 0.14,
    "entity_anchor": [0.48, 0.30, 1.0],
    "exits": [
        {"label_key": "room.forgotten_floor", "room": "forgotten_floor"},
    ],
    "hotspots": [
        INSPECT("cabinet", "records_office.cabinets", [0.06, 0.28, 0.13, 0.30], "ch7_cabinets"),
        PUZZLE("shelves", "records_office.index", [0.78, 0.20, 0.12, 0.32], "p_records_index"),
        INSPECT("console", "records_office.terminal", [0.64, 0.32, 0.12, 0.16], "ch7_terminal"),
        PUZZLE("desk", "records_office.folders", [0.38, 0.52, 0.24, 0.18], "p_tenancy_pairs"),
    ],
}

ROOMS["communal_room"] = {
    "name_key": "room.communal_room",
    "background": "res://assets/textures/rooms/communal_room.png",
    "ambience": AMB_FLAT, "fog": 0.12,
    "entity_anchor": [0.56, 0.32, 1.0],
    "exits": [
        {"label_key": "room.forgotten_floor", "room": "forgotten_floor"},
    ],
    "hotspots": [
        SEQUENCE("tv", "communal_room.tv", [0.54, 0.32, 0.16, 0.16], "seq_you_entering", "ch7_tv"),
        INSPECT("table", "communal_room.tea", [0.28, 0.55, 0.16, 0.14], "ch7_tea"),
        INSPECT("console", "communal_room.radio", [0.14, 0.44, 0.08, 0.12], "ch7_radio"),
        INSPECT("notice", "communal_room.seating", [0.76, 0.28, 0.09, 0.12], "ch7_seating"),
    ],
}

ROOMS["child_bedroom"] = {
    "name_key": "room.child_bedroom",
    "background": "res://assets/textures/rooms/child_bedroom.png",
    "ambience": AMB_FLAT, "fog": 0.16,
    "entity_anchor": [0.50, 0.30, 0.95],
    "exits": [
        {"label_key": "room.forgotten_floor", "room": "forgotten_floor"},
    ],
    "hotspots": [
        PUZZLE("photos", "child_bedroom.drawings", [0.68, 0.22, 0.15, 0.20], "p_drawings"),
        PUZZLE("cabinet", "child_bedroom.toybox", [0.48, 0.56, 0.13, 0.16], "p_toybox"),
        INSPECT("bed", "child_bedroom.bed", [0.12, 0.50, 0.24, 0.24], "ch7_bed"),
        PUZZLE("window", "child_bedroom.music_box", [0.42, 0.24, 0.11, 0.16], "p_child_dial"),
        INSPECT("door", "child_bedroom.window", [0.84, 0.26, 0.09, 0.30], "ch7_window"),
    ],
}

# ---------------------------------------------------------------------------
# Chapter 8 — the building is alive
# ---------------------------------------------------------------------------

ROOMS["endless_corridor"] = {
    "name_key": "room.endless_corridor",
    "background": "res://assets/textures/rooms/endless_corridor.png",
    "ambience": AMB_STAIR, "fog": 0.22,
    "entity_anchor": [0.50, 0.30, 0.9],
    "exits": [
        {"label_key": "room.repeating_stair", "room": "repeating_stair"},
        {"label_key": "room.inverted_apartment", "room": "inverted_apartment"},
        {"label_key": "room.distorted_office", "room": "distorted_office"},
        {"label_key": "room.lobby", "room": "lobby"},
    ],
    "hotspots": [
        INSPECT("door", "endless_corridor.eleventh_door", [0.06, 0.28, 0.10, 0.36], "ch8_eleventh_door"),
        INSPECT("clock", "endless_corridor.clock", [0.46, 0.16, 0.07, 0.10], "ch8_clock"),
        INSPECT("panel", "endless_corridor.riser", [0.62, 0.40, 0.10, 0.16], "ch8_riser"),
        INSPECT("photos", "endless_corridor.doors", [0.80, 0.30, 0.12, 0.22], "ch8_count"),
    ],
}

ROOMS["repeating_stair"] = {
    "name_key": "room.repeating_stair",
    "background": "res://assets/textures/rooms/repeating_stair.png",
    "ambience": AMB_STAIR, "fog": 0.24,
    "entity_anchor": [0.34, 0.30, 1.0],
    "exits": [
        {"label_key": "room.endless_corridor", "room": "endless_corridor"},
    ],
    "hotspots": [
        SEQUENCE("stairs", "repeating_stair.stairs", [0.28, 0.30, 0.28, 0.50], "seq_stair_loop", "ch8_stair_loop"),
        INSPECT("window", "repeating_stair.window", [0.70, 0.24, 0.13, 0.20], "ch8_stair_window"),
        INSPECT("door", "repeating_stair.door", [0.08, 0.32, 0.10, 0.34], "ch8_landing_door"),
        INSPECT("lamp", "repeating_stair.light", [0.52, 0.18, 0.06, 0.08], "ch8_stair_intro"),
    ],
}

ROOMS["inverted_apartment"] = {
    "name_key": "room.inverted_apartment",
    "background": "res://assets/textures/rooms/inverted_apartment.png",
    "ambience": AMB_ENTITY, "fog": 0.20,
    "entity_anchor": [0.50, 0.36, 1.0],
    "exits": [
        {"label_key": "room.endless_corridor", "room": "endless_corridor"},
    ],
    "hotspots": [
        PUZZLE("mirror", "inverted_apartment.mirror", [0.60, 0.54, 0.13, 0.20], "p_inverted_object"),
        INSPECT("table", "inverted_apartment.table", [0.28, 0.18, 0.18, 0.14], "ch8_note"),
        INSPECT("bed", "inverted_apartment.bed", [0.08, 0.16, 0.20, 0.18], "ch8_eleventh_door"),
        INSPECT("door", "inverted_apartment.door", [0.42, 0.26, 0.10, 0.34], "ch8_corridor_intro"),
    ],
}

ROOMS["distorted_office"] = {
    "name_key": "room.distorted_office",
    "background": "res://assets/textures/rooms/distorted_office.png",
    "ambience": AMB_ENTITY, "fog": 0.22,
    "entity_anchor": [0.40, 0.28, 1.0],
    "exits": [
        {"label_key": "room.false_exit", "room": "false_exit"},
        {"label_key": "room.endless_corridor", "room": "endless_corridor"},
    ],
    "hotspots": [
        INSPECT("monitors", "distorted_office.monitors", [0.28, 0.10, 0.32, 0.16], "ch8_feed"),
        INSPECT("desk", "distorted_office.log", [0.38, 0.52, 0.24, 0.18], "ch8_log_ahead"),
        INSPECT("chair", "distorted_office.chair", [0.20, 0.44, 0.10, 0.22], "ch8_chair"),
        INSPECT("door", "distorted_office.door", [0.80, 0.28, 0.10, 0.36], "ch8_false_exit_door"),
    ],
}

ROOMS["false_exit"] = {
    "name_key": "room.false_exit",
    "background": "res://assets/textures/rooms/false_exit.png",
    "ambience": AMB_NIGHT, "fog": 0.18,
    "entity_anchor": [0.52, 0.30, 1.0],
    "exits": [
        {"label_key": "room.distorted_office", "room": "distorted_office"},
    ],
    "hotspots": [
        SEQUENCE("door", "false_exit.bar", [0.38, 0.24, 0.17, 0.34], "seq_false_bedroom", "ch8_push_bar"),
        INSPECT("notice", "false_exit.sign", [0.62, 0.28, 0.11, 0.12], "ch8_exit_sign"),
        INSPECT("window", "false_exit.taxi", [0.10, 0.36, 0.16, 0.24], "ch8_taxi"),
        INSPECT("lamp", "false_exit.light", [0.48, 0.16, 0.06, 0.08], "ch8_false_exit_door"),
    ],
}

ROOMS["anomaly_chamber"] = {
    "name_key": "room.anomaly_chamber",
    "background": "res://assets/textures/rooms/anomaly_chamber.png",
    "ambience": AMB_ENTITY, "fog": 0.30,
    "entity_anchor": [0.50, 0.30, 1.2],
    "exits": [],
    "hotspots": [
        INSPECT("pipes", "anomaly_chamber.ring", [0.34, 0.62, 0.30, 0.14], "ch8_ring"),
        PUZZLE("panel", "anomaly_chamber.ring_panel", [0.06, 0.34, 0.11, 0.18], "p_core_sigil", "ch8_ring_panel"),
        PUZZLE("cabinet", "anomaly_chamber.ledger", [0.80, 0.36, 0.12, 0.22], "p_first_names", "ch8_chamber"),
        INSPECT("damp", "anomaly_chamber.core", [0.44, 0.30, 0.14, 0.24], "ch8_touch_column"),
        INSPECT("stairs", "anomaly_chamber.leave", [0.20, 0.66, 0.16, 0.20], "ch8_final"),
    ],
}
