"""Author the Phase R3 signature systems' data: adaptive narration events,
presence cues, tension ladder, deterministic room variants, the memory entry,
the listening trial and their bilingual narration lines.

Idempotent: running it rewrites these data files from the authored content here.
"""
from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def write(path: str, data: dict) -> None:
    target = ROOT / path
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


EVENTS = {
    "schema": 1,
    "episode": "folk_01",
    "events": [
        {"id": "hesitate_angin", "event": "tick", "room": "shak_angin", "idle_min": 24.0,
         "line": "shk_n_hesitate", "priority": 10, "cooldown": 120.0, "once": True},
        {"id": "hesitate_ghar", "event": "tick", "room": "shak_ghar", "idle_min": 30.0,
         "line": "shk_n_ghar_wait", "priority": 10, "cooldown": 150.0, "once": True},
        {"id": "revisit_angin", "event": "room_entered", "room": "shak_angin",
         "revisits_min": 2, "line": "shk_n_return", "priority": 12, "once": True},
        {"id": "repeat_pot", "event": "inspect", "hotspot": "pot", "repeats_min": 2,
         "line": "shk_n_repeat", "priority": 14, "once": True},
        {"id": "after_signs", "event": "puzzle_solved", "puzzle": "p_shak_signs",
         "line": "shk_n_signs", "priority": 18, "once": True},
        {"id": "memory_photo", "event": "memory_done", "memory": "shk_mem_photo",
         "line": "shk_n_memory", "priority": 18, "once": True},
        {"id": "listen_done", "event": "listen_done", "line": "shk_n_listen",
         "priority": 18, "once": True},
        {"id": "wife_found", "event": "flag", "flag": "shk_wife_found",
         "line": "shk_n_wife_found", "priority": 24, "once": True},
        {"id": "test_ready", "event": "flag", "flag": "shk_signs_done",
         "flags_all": ["shk_clue_foot", "shk_clue_arm", "shk_clue_mirror", "shk_signs_done", "shk_has_turmeric"],
         "line": "shk_n_ready", "priority": 20, "once": True},
        {"id": "ignored_warning", "event": "tick", "room": "shak_angin",
         "idle_min": 38.0, "flags_all": ["shk_hollow_known"], "line": "shk_n_ignore",
         "priority": 16, "once": True, "unreliable": True},
        {"id": "silence_wife", "event": "flag", "flag": "shk_wife_found",
         "action": "silence", "seconds": 4.0, "priority": 99, "once": True},
    ],
}

FOLK = {
    "schema": 1,
    "episode": "folk_01",
    "presence": {
        "knock_left": {"side": -1, "caption_key": "presence.knock_left",
                       "sound": "res://assets/audio/sfx/knock_single.wav", "volume_db": -13.0},
        "knock_right": {"side": 1, "caption_key": "presence.knock_right",
                        "sound": "res://assets/audio/sfx/knock_triple.wav", "volume_db": -14.0},
        "steps_far": {"side": 0, "caption_key": "presence.steps_far",
                      "sound": "res://assets/audio/sfx/distant_footsteps.wav", "volume_db": -18.0},
        "whisper_left": {"side": -1, "caption_key": "presence.whisper_left",
                         "sound": "res://assets/audio/sfx/whisper_1.wav", "volume_db": -22.0},
        "bamboo_right": {"side": 1, "caption_key": "presence.bamboo_right",
                         "sound": "res://assets/audio/sfx/bamboo_creak.wav", "volume_db": -15.0},
        "door_behind": {"side": 0, "caption_key": "presence.door_behind",
                        "sound": "res://assets/audio/sfx/door_creak.wav", "volume_db": -17.0},
    },
    "cues": [
        {"id": "kitchen_knock", "rooms": ["shak_kitchen"], "cue": "knock_left", "cooldown": 40.0, "once": True},
        {"id": "kitchen_steps", "rooms": ["shak_kitchen"], "cue": "steps_far", "cooldown": 55.0,
         "once": True, "flags_none": ["shk_wife_found"]},
        {"id": "ghar_whisper", "rooms": ["shak_ghar"], "cue": "whisper_left", "cooldown": 70.0, "once": True},
        {"id": "ghat_bamboo", "rooms": ["shak_ghat"], "cue": "bamboo_right", "cooldown": 45.0, "once": True},
        {"id": "angin_door", "rooms": ["shak_angin"], "cue": "door_behind", "cooldown": 60.0,
         "once": True, "flags_all": ["shk_clue_foot"]},
    ],
    "tension": [
        {"id": "calm", "clues_min": 0, "light": 1.0, "tint": "#000000", "tint_alpha": 0.0, "flicker": 0.0},
        {"id": "unease", "clues_min": 1, "light": 0.94, "tint": "#1a120e", "tint_alpha": 0.05, "flicker": 0.08},
        {"id": "suspicion", "clues_min": 2, "light": 0.86, "tint": "#241411", "tint_alpha": 0.09, "flicker": 0.16},
        {"id": "escalation", "flags_all": ["shk_has_turmeric", "shk_signs_done"], "light": 0.66, "tint": "#381714", "tint_alpha": 0.18, "flicker": 0.36},
        {"id": "dread", "flags_all": ["shk_wife_found"], "light": 0.74, "tint": "#2c1512", "tint_alpha": 0.14, "flicker": 0.28},
        {"id": "revelation", "flags_all": ["shk_test_done"], "light": 0.52, "tint": "#4a1b17", "tint_alpha": 0.22, "flicker": 0.42},
        {"id": "recovery", "flags_all": ["shk_ended"], "light": 0.90, "tint": "#120f0c", "tint_alpha": 0.04, "flicker": 0.0},
    ],
}

VARIANTS = {
    "schema": 1,
    "rooms": {
        "shak_angin": [
            {"id": "quiet", "fog": 0.04, "tint": "#000000", "tint_alpha": 0.0},
            {"id": "figure_at_gate", "fog": 0.07, "tint": "#120c08", "tint_alpha": 0.05,
             "figure": {"x": 0.71, "y": 0.50, "w": 0.060, "h": 0.26, "alpha": 0.46}},
            {"id": "door_ajar", "fog": 0.06, "tint": "#160d09", "tint_alpha": 0.06,
             "glow": {"x": 0.94, "y": 0.44, "w": 0.16, "h": 0.42, "color": "#8a5a34", "alpha": 0.18}},
        ],
        "shak_kitchen": [
            {"id": "quiet", "fog": 0.02, "tint": "#000000", "tint_alpha": 0.0},
            {"id": "hearth_low", "fog": 0.05, "tint": "#1c0e08", "tint_alpha": 0.06,
             "glow": {"x": 0.22, "y": 0.78, "w": 0.34, "h": 0.30, "color": "#b4541e", "alpha": 0.20}},
            {"id": "someone_at_the_shelf", "fog": 0.06, "tint": "#150d09", "tint_alpha": 0.07,
             "figure": {"x": 0.52, "y": 0.30, "w": 0.05, "h": 0.22, "alpha": 0.32}},
        ],
        "shak_ghar": [
            {"id": "quiet", "fog": 0.02, "tint": "#000000", "tint_alpha": 0.0},
            {"id": "mirror_glow", "fog": 0.04, "tint": "#150d0c", "tint_alpha": 0.05,
             "glow": {"x": 0.705, "y": 0.265, "w": 0.115, "h": 0.185, "color": "#c9c3a8", "alpha": 0.20}},
            {"id": "figure_by_bed", "fog": 0.07, "tint": "#1c100d", "tint_alpha": 0.08,
             "figure": {"x": 0.63, "y": 0.46, "w": 0.055, "h": 0.26, "alpha": 0.36}},
        ],
        "shak_ghat": [
            {"id": "quiet", "fog": 0.10, "tint": "#000000", "tint_alpha": 0.0},
            {"id": "figure_by_water", "fog": 0.14, "tint": "#0c1210", "tint_alpha": 0.06,
             "figure": {"x": 0.455, "y": 0.50, "w": 0.05, "h": 0.24, "alpha": 0.34}},
            {"id": "moon_on_water", "fog": 0.12, "tint": "#101410", "tint_alpha": 0.03,
             "glow": {"x": 0.50, "y": 0.70, "w": 0.34, "h": 0.24, "color": "#a8b8a0", "alpha": 0.16}},
        ],
    },
}

MEMORIES = {
    "schema": 1,
    "episode": "folk_01",
    "memories": {
        "shk_mem_photo": {
            "title_key": "memory.shk_photo.title",
            "body_key": "memory.shk_photo.body",
            "clue_key": "memory.shk_photo.clue",
            "present": "res://assets/textures/rooms/shak_angin.png",
            "past": "res://assets/textures/memories/shak_angin_past.png",
            "grants_flag": "shk_memory_photo",
            "narration": "shk_n_memory",
        }
    },
}

LISTEN = {
    "schema": 1,
    "episode": "folk_01",
    "title_key": "listen.title",
    "intro_key": "listen.intro",
    "rounds": [
        {"cue": "knock_left", "answer": -1},
        {"cue": "knock_right", "answer": 1},
        {"cue": "knock_left", "answer": -1},
    ],
    "success_flag": "shk_listened",
    "narration": "shk_n_listen",
}

EXTRA_LINES = {
    "shk_n_hesitate": (
        "এই উঠোন অনেক কিছু দেখেছে। আমার দাঁড়িয়ে থাকাটাও সে গুনছে।",
        "This courtyard has seen a great deal. It is counting my standing here too.",
    ),
    "shk_n_ghar_wait": (
        "ঘরটা আমার উত্তরের অপেক্ষায় আছে, যেন প্রশ্নটা সে-ই করেছে।",
        "The room is waiting for my answer, as if it asked the question.",
    ),
    "shk_n_repeat": (
        "জলের কলসটা আবার ছুঁলাম। কেন? ওটা তো কিছু বলে না।",
        "I touched the water jar again. Why? It says nothing.",
    ),
    "shk_n_return": (
        "ফিরে এলাম। উঠোনটা এখন আগের মতো নেই; কেউ যেন জায়গা বদলে গেছে।",
        "I came back. The courtyard is not as it was; something has changed places.",
    ),
    "shk_n_signs": (
        "পাতাগুলো একসঙ্গে বাঁধা। সংসারটা এখন অন্তত নিজেকে স্বীকার করে, সে কাকে ঢুকতে দিয়েছে।",
        "The leaves are bound together. The household now admits, at least to itself, what it let in.",
    ),
    "shk_n_memory": (
        "ছবির ওই নারী আমার বয়সি। আমার মুখটা তার মতোই, শুধু ভয়টা বাদ দিলে।",
        "The woman in the photograph is my age. Her face is like mine, minus the fear.",
    ),
    "shk_n_listen": (
        "শব্দটা দেওয়ালের বাঁ দিক থেকে এসেছিল। ওখানে কিছু একটা দাঁড়িয়ে ছিল।",
        "The sound came from the left side of the wall. Something stood there.",
    ),
    "shk_n_wife_found": (
        "গাছের ভেতরে শ্বাস নিচ্ছে আমার বউমা। বাইরে ওই মুখটা হাসছে।",
        "My daughter-in-law is breathing inside the tree. Outside, that face is smiling.",
    ),
    "shk_n_ready": (
        "হলুদ, ছাই, আয়না, আর গাছের সাক্ষী। এবার প্রশ্ন করলে উত্তর চাইব।",
        "Turmeric, ash, mirror, and the tree's witness. Now I will ask and expect an answer.",
    ),
    "shk_n_ignore": (
        "দরজাটা খোলা ছিল। আমি খুলিনি। তাহলে এখন কে খুলল?",
        "The door was open. I did not open it. Then who opened it now?",
    ),
    "shk_n_window": (
        "জানালার বাইরে বৃষ্টি নেই, অথচ শব্দ হচ্ছে। বাড়িটা নিজের আবহাওয়া বানিয়ে নিয়েছে।",
        "There is no rain outside the window, yet it sounds. The house has made its own weather.",
    ),
    "shk_n_lantern": (
        "প্রদীপ জ্বালালাম। আলো যত বাড়ে, ছায়া তত লম্বা হয়।",
        "I lit the lantern. The brighter the light, the longer the shadow.",
    ),
    "shk_n_knock_help": (
        "দেওয়ালে তিনবার ঠোকা। ডাইনে, বাঁয়ে, আবার ডাইনে। কে গুনছে, আমি না সে?",
        "Three knocks in the wall. Right, left, then right again. Who is counting, me or it?",
    ),
}


def main() -> None:
    write("data/narration/folk_01_events.json", EVENTS)
    write("data/horror/folk_01.json", FOLK)
    write("data/horror/folk_variants.json", VARIANTS)
    write("data/memories/folk_01.json", MEMORIES)
    write("data/memories/folk_01_listen.json", LISTEN)

    narration_path = ROOT / "data/narration/folk_01.json"
    narration = json.loads(narration_path.read_text(encoding="utf-8"))
    for line_id, (bn, en) in EXTRA_LINES.items():
        narration["lines"][line_id] = {
            "speaker": "storyteller",
            "text": {"bn": bn, "en": en},
            "audio": {},
            "priority": 10,
        }
    write("data/narration/folk_01.json", narration)
    print(f"folk signature data: {len(EVENTS['events'])} events, {len(FOLK['presence'])} cues, "
          f"{len(VARIANTS['rooms'])} variant rooms, {len(narration['lines'])} lines")


if __name__ == "__main__":
    main()
