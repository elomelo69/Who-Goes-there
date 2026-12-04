#!/usr/bin/env python3
"""Builds Chapters 4 and 5, then validates their graphs.

The chapters are generated rather than hand-edited so every destination,
condition and effect can be checked before the JSON is written. Run:

    python3 tools/generate_chapters_45.py
"""

import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def bi(en, bn):
    return {"en": en, "bn": bn}


def C(en, bn, nxt, requires=None, show_locked=False, effects=None, set_flags=None, sanity=None):
    c = {"text": bi(en, bn), "next": nxt}
    if requires is not None:
        c["requires"] = requires
    if show_locked:
        c["show_locked"] = True
    if effects:
        c["effects"] = effects
    if set_flags:
        c["set"] = set_flags
    if sanity is not None:
        c["sanity"] = sanity
    return c


def N(en, bn, **kw):
    n = {"type": kw.pop("type", "narration"), "text": bi(en, bn)}
    n.update(kw)
    return n


def END(eid, ten, tbn, een, ebn, flags, unlocks=None, room="lobby", **kw):
    end = {"id": eid, "title": bi(ten, tbn), "epilogue": bi(een, ebn)}
    if unlocks:
        end["unlocks"] = unlocks
    n = {
        "type": "ending",
        "room": room,
        "text": bi(een, ebn),
        "ending": end,
        "set": flags,
    }
    n.update(kw)
    return n


ch4 = {}
ch5 = {}

# ---------------------------------------------------------------------------
# Chapter 4 — The Resident Who Never Left
# ---------------------------------------------------------------------------

ch4["ch4_arrive_default"] = N(
    "02:10. The lobby clock has not moved since you last looked at it, but the date wheel has.\n\n"
    "The archive key is already in your pocket. You do not remember being given it.",
    "০২:১০। লবির ঘড়ি শেষবার তাকানোর পর থেকে নড়েনি, কিন্তু তারিখের চাকা বদলে গেছে।\n\n"
    "আর্কাইভের চাবি আগেই তোমার পকেটে। কে দিয়েছিল মনে নেই।",
    room="archive", clock="02:10", checkpoint=True, next="ch4_archive_intro")

ch4["ch4_arrive_daybreak"] = N(
    "The housing office accepted your ALL CLEAR report without reading it. This morning they sent it back, misfiled, addressed to a tenant who died in 1974.\n\n"
    "The archive is open. The lift takes you down without being asked.",
    "হাউজিং অফিস তোমার 'সব ঠিক' রিপোর্ট না পড়েই গ্রহণ করেছিল। আজ সকালে সেটা ফেরত এসেছে, ভুল ফাইলে, ১৯৭৪ সালে মৃত এক ভাড়াটের নামে।\n\n"
    "আর্কাইভ খোলা। লিফট না বলেই তোমাকে নিচে নামায়।",
    room="archive", clock="02:10", checkpoint=True,
    effects=[{"type": "evidence", "id": "archive_ledger"}],
    next="ch4_archive_intro")

ch4["ch4_arrive_truth"] = N(
    "They opened 4A at nine. The room was furnished, dusted, and warm. There was no tenant, only a chair turned towards the door and a cup still steaming.\n\n"
    "By midnight the housing office had stopped answering. The archive had not.",
    "সকাল ন'টায় তারা ৪এ খোলে। ঘরটা সাজানো, ধুলোমুক্ত আর উষ্ণ ছিল। কোনো ভাড়াটে নেই, শুধু দরজার দিকে ঘোরানো একটা চেয়ার আর steaming এক কাপ।\n\n"
    "মধ্যরাতের মধ্যে হাউজিং অফিস ফোন ধরানো বন্ধ করে দেয়। আর্কাইভ করেনি।",
    room="archive", clock="02:10", checkpoint=True,
    effects=[{"type": "evidence", "id": "seal_photo"}],
    next="ch4_archive_intro")

ch4["ch4_arrive_mimic"] = N(
    "The morning caretaker had your face. He signed your name, took your coat, and told you to come back at ten.\n\n"
    "You came back at two. Nobody at the desk recognized you, but the archive door opened on your key.",
    "সকালের কেয়ারটেকারের মুখটা তোমার ছিল। সে তোমার নামে সই করে, তোমার কোট নিয়ে বলে দশটায় ফিরে আসতে।\n\n"
    "তুমি দুইটায় ফিরলে। ডেস্কে কেউ তোমাকে চিনল না, কিন্তু আর্কাইভের দরজা তোমার চাবিতে খুলে গেল।",
    room="archive", clock="02:10", checkpoint=True,
    effects=[{"type": "entity_stage", "stage": 2}],
    next="ch4_archive_intro")

ch4["ch4_arrive_sealed"] = N(
    "You sealed 4A and the building paid you for it. The seal was replaced the next morning, cleaner than your work, dated the day after tomorrow.\n\n"
    "The archive holds the original tenancy. It has been waiting for a caretaker to ask.",
    "তুমি ৪এ সিল করেছ, বাড়ি তার মজুরি দিয়েছে। পরের সকালে সিলটা বদলে গেছে, তোমার কাজের চেয়ে পরিষ্কার, তারিখ পরশু।\n\n"
    "আর্কাইভে মূল ভাড়াটানামা আছে। সেটা কেয়ারটেকারের প্রশ্নের অপেক্ষায় ছিল।",
    room="archive", clock="02:10", checkpoint=True,
    effects=[{"type": "evidence", "id": "seal_photo"}],
    next="ch4_archive_intro")

ch4["ch4_arrive_resign"] = N(
    "You resigned. Three days later the building advertised your job again, at a higher rate, and mailed the contract to your address in your own handwriting.\n\n"
    "The archive is the only room the advert does not mention.",
    "তুমি পদত্যাগ করেছ। তিন দিন পরে বাড়িটা আবার তোমার চাকরির বিজ্ঞাপন দেয়, বেশি বেতনে, আর চুক্তিপত্র তোমার ঠিকানায় তোমার নিজের হাতের লেখায় পাঠায়।\n\n"
    "বিজ্ঞাপনে একমাত্র উল্লেখ নেই আর্কাইভের।",
    room="archive", clock="02:10", checkpoint=True,
    effects=[{"type": "evidence", "id": "caretaker_contract"}],
    next="ch4_archive_intro")

ch4["ch4_archive_intro"] = N(
    "The archive smells of dry paper and wet wool. Shelves run from the door to the far wall, and the desk lamp is already on.\n\n"
    "Someone has left the resident ledger open at 4A.",
    "আর্কাইভে শুকনো কাগজ আর ভেজা উলের গন্ধ। তাকগুলো দরজা থেকে দূরের দেয়াল পর্যন্ত, ডেস্কের বাতি আগেই জ্বলছে।\n\n"
    "কেউ বাসিন্দা খাতাটা ৪এ-তে খুলে রেখে গেছে।",
    room="archive",
    choices=[
        C("Read the open ledger.", "খোলা খাতাটা পড়ো।", "ch4_archive_ledger"),
        C("Search the shelves.", "তাকগুলো খোঁজো।", "ch4_archive_shelves"),
        C("Open the card index.", "কার্ড সূচি খোলো।", "ch4_archive_index"),
        C("Take the service corridor to the laundry.", "সার্ভিস করিডোর দিয়ে লন্ড্রিতে যাও।", "ch4_laundry_intro",
          effects=[{"type": "room", "id": "laundry"}]),
        C("Take the lift to Mrs. Chowdhury's floor.", "লিফটে মিসেস চৌধুরীর তলায় যাও।", "ch4_flat_intro",
          effects=[{"type": "room", "id": "flat_4b"}]),
        C("Climb to the fourth-floor landing.", "চতুর্থ তলার ল্যান্ডিংয়ে ওঠো।", "ch4_landing_intro",
          effects=[{"type": "room", "id": "night_landing"}]),
        C("Weigh what you have against what the building wants.", "যা পেয়েছ, বাড়িটা যা চায় তার সঙ্গে মেলাও।", "ch4_decision"),
        C("Look at the photographs above the desk.", "ডেস্কের উপরের ছবিগুলোর দিকে তাকাও।", "ch4_archive_photos"),
        C("Pull open the desk drawer.", "ডেস্কের ড্রয়ার টেনে খোলো।", "ch4_archive_drawer"),
        C("Look towards the sound between the shelves.", "তাকের মাঝের শব্দের দিকে তাকাও।", "ch4_sighting_archive"),
    ])

ch4["ch4_archive_ledger"] = N(
    "Every tenancy in the building is listed by flat, name, and date. 4A has one entry, in a hand that presses too hard:\n\n"
    "AMIRA RAHMAN. TENANCY NOT TERMINATED.",
    "বাড়ির প্রতিটা ফ্ল্যাটের ভাড়াটানা তালিকাভুক্ত, নাম আর তারিখসহ। ৪এ-তে একটাই এন্ট্রি, যে হাতটা বেশি জোরে চেপেছে:\n\n"
    "আমিরা রহমান। ভাড়াটানা সমাপ্ত হয়নি।",
    room="archive",
    effects=[{"type": "evidence", "id": "archive_ledger"},
             {"type": "flag", "key": "ch4_ledger", "value": True}],
    choices=[
        C("Check the pages for previous caretakers.", "আগের কেয়ারটেকারদের পাতা দেখো।", "ch4_archive_caretakers"),
        C("Read the notes in the margin.", "হাসির টীকা পড়ো।", "ch4_archive_names"),
        C("Close the ledger.", "খাতা বন্ধ করো।", "ch4_archive_intro"),
    ])

ch4["ch4_archive_caretakers"] = N(
    "The building has employed a night caretaker since 1974. The signatures change shape every few years. The name does not.\n\n"
    "A. RAHMAN. A. RAHMAN. A. RAHMAN. Your own signature, eleven lines down, dry before you arrived.",
    "১৯৭৪ সাল থেকে বাড়িটা রাতের কেয়ারটেকার রাখে। বছর কয়েক পরপর সইয়ের হাত বদলায়। নাম বদলায় না।\n\n"
    "এ. রহমান। এ. রহমান। এ. রহমান। এগারো লাইন নিচে তোমার নিজের সই, তুমি আসার আগেই শুকনো।",
    room="archive",
    effects=[{"type": "evidence", "id": "caretaker_lineage"},
             {"type": "flag", "key": "ch4_caretaker_lineage", "value": True},
             {"type": "sanity", "amount": -3}],
    next="ch4_archive_names")

ch4["ch4_archive_names"] = N(
    "The margin notes are a list of things a caretaker must never do. Do not sign twice. Do not answer the lift after four. Do not let 4A be cleaned.\n\n"
    "The last line is newer: DO NOT LET THEM GIVE THE SHIFT A NAME.",
    "হাসির টীকাগুলো সেই কাজের তালিকা যা কেয়ারটেকার কখনও করবে না। দুবার সই করো না। চারটার পর লিফটের জবাব দিও না। ৪এ পরিষ্কার করতে দিও না।\n\n"
    "শেষ লাইনটা নতুন: শিফটকে নাম দিতে দিও না।",
    room="archive",
    effects=[{"type": "flag", "key": "ch4_margin", "value": True}])

ch4["ch4_archive_index"] = N(
    "The card index is alphabetical by resident. 4A's card is thicker than the others: tenancy, complaint, complaint, complaint, notice of death, notice of death, notice of death.\n\n"
    "The last card says TENANCY CONTINUES. It is dated next week.",
    "কার্ড সূচি বাসিন্দার নাম অনুযায়ী সাজানো। ৪এ-এর কার্ডটা অন্যগুলোর চেয়ে মোটা: ভাড়াটানা, অভিযোগ, অভিযোগ, অভিযোগ, মৃত্যুর নোটিশ, মৃত্যুর নোটিশ, মৃত্যুর নোটিশ।\n\n"
    "শেষ কার্ডে লেখা ভাড়াটানা চলবে। তারিখ পরের সপ্তাহ।",
    room="archive",
    effects=[{"type": "evidence", "id": "caretaker_lineage"},
             {"type": "flag", "key": "ch4_index", "value": True}])

ch4["ch4_archive_shelves"] = N(
    "Boxes of employment records, each labelled by decade. 1974 is missing its lid. Inside is a caretaker's coat, folded small, and a photograph of the building taken from the street.\n\n"
    "Every window is dark except 4A.",
    "দশক ধরে সাজানো চাকরির রেকর্ডের বাক্স। ১৯৭৪-এর ঢাকনা নেই। ভেতরে ছোট করে ভাঁজ করা কেয়ারটেকারের কোট, আর রাস্তা থেকে তোলা বাড়ির ছবি।\n\n"
    "৪এ ছাড়া সব জানালা অন্ধকার।",
    room="archive",
    choices=[
        C("Open the coat's pocket.", "কোটের পকেট খোলো।", "ch4_archive_box"),
        C("Put the photograph back.", "ছবিটা ফিরিয়ে রাখো।", "ch4_archive_intro"),
    ])

ch4["ch4_archive_photos"] = N(
    "Three staff photographs in tarnished frames. In the oldest, the caretaker's face has been scratched out with a nail, again and again, until the paper tore.\n\n"
    "The coat in the picture is the one in the box. The stance is yours.",
    "মরচে পড়া ফ্রেমে তিনটি স্টাফ ছবি। সবচেয়ে পুরোনোটিতে কেয়ারটেকারের মুখ নখ দিয়ে আঁচড়ে আঁচড়ে ছিঁড়ে ফেলা হয়েছে।\n\n"
    "ছবির কোটটাই বাক্সে রাখা কোট। ভঙ্গিটা তোমার।",
    room="archive",
    effects=[{"type": "evidence", "id": "tenant_photo"},
             {"type": "psych", "amount": 4.0},
             {"type": "flag", "key": "ch4_staff_photo", "value": True}],
    choices=[C("Put the frame face down.", "ফ্রেমটা মুখ নিচে করে রাখো।", "ch4_archive_intro")])

ch4["ch4_archive_drawer"] = N(
    "The drawer is full of maintenance requests, all for 4A, all in different hands, all describing the same fault: the door will not stay closed.\n\n"
    "The newest request is dated tonight. It is in your handwriting.",
    "ড্রয়ার ভরা মেরামতের আবেদন, সব ৪এ-এর, সব আলাদা হাতে লেখা, সব একই সমস্যার কথা বলে: দরজা বন্ধ থাকে না।\n\n"
    "সবচেয়ে নতুন আবেদনের তারিখ আজ রাত। লেখাটা তোমার হাতের।",
    room="archive",
    effects=[{"type": "evidence", "id": "cctv_archive"},
             {"type": "psych", "amount": 5.0},
             {"type": "flag", "key": "ch4_drawer", "value": True}],
    choices=[C("Close the drawer.", "ড্রয়ার বন্ধ করো।", "ch4_archive_intro")])

ch4["ch4_archive_box"] = N(
    "The pocket holds a brass key stamped 4A and a letter addressed to the next caretaker. The envelope is unsealed. It has been opened many times.",
    "পকেটে ৪এ লেখা পিতলের চাবি আর পরের কেয়ারটেকারের নামে একটা চিঠি। খাম খোলা। অনেকবার খোলা হয়েছে।",
    room="archive",
    effects=[{"type": "item", "id": "brass_key"},
             {"type": "evidence", "id": "tenant_letter"},
             {"type": "flag", "key": "ch4_belongings", "value": True}],
    choices=[
        C("Read the letter.", "চিঠিটা পড়ো।", "ch4_archive_letter"),
        C("Keep the key. Leave the letter.", "চাবি রাখো। চিঠি রেখে দাও।", "ch4_archive_intro"),
    ])

ch4["ch4_archive_letter"] = N(
    "\"If you are reading this, the building has already offered you the shift. It will tell you the tenant left. It will tell you the seal is for your safety.\n\n"
    "The seal is a name. Mine. Do not add yours to it.\"",
    "\"তুমি যদি এটা পড়ো, বাড়িটা ইতিমধ্যে তোমাকে শিফটের প্রস্তাব দিয়ে ফেলেছে। এটা বলবে ভাড়াটে চলে গেছে। এটা বলবে সিল তোমার নিরাপত্তার জন্য।\n\n"
    "সিলটা একটা নাম। আমার। তোমার নাম ওটাতে যোগ করো না।\"",
    room="archive",
    effects=[{"type": "flag", "key": "ch4_read_letter", "value": True},
             {"type": "sanity", "amount": -2}])

ch4["ch4_sighting_archive"] = N(
    "Between the shelves, a caretaker stands with their back to you, reading a ledger that is not there.\n\n"
    "They turn a page. You hear the page turn from inside the wall.",
    "তাকগুলোর মাঝে একজন কেয়ারটেকার পিছন ফিরে দাঁড়িয়ে, এমন একটা খাতা পড়ছে যা ওখানে নেই।\n\n"
    "সে পাতা ওল্টায়। তুমি দেয়ালের ভেতর থেকে পাতা ওল্টানোর শব্দ শোনো।",
    room="archive",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch4_saw_entity", "value": True},
             {"type": "sanity", "amount": -3}])


# --- Laundry ---------------------------------------------------------------

ch4["ch4_laundry_intro"] = N(
    "The laundry is the wettest room in a dry building. Two machines sit silent under a caged bulb, and the floor drain has been painted over and then scratched open again.\n\n"
    "The mirror above the sink is polished in one clean circle, as if someone stands there often.",
    "শুকনো বাড়ির সবচেয়ে ভেজা ঘর লন্ড্রি। দুইটা মেশিন একটা খাঁচার বাতির নিচে চুপ, আর মেঝের ড্রেন রং করা হয়েছিল, তারপর আবার আঁচড়ে খোলা হয়েছে।\n\n"
    "বেসিনের ওপরের আয়নার এক জায়গা পরিষ্কার করে পালিশ করা, যেন কেউ প্রায়ই সেখানে দাঁড়ায়।",
    room="laundry",
    choices=[
        C("Look into the mirror.", "আয়নায় তাকাও।", "ch4_laundry_mirror"),
        C("Kneel at the drain.", "ড্রেনের পাশে হাঁটু গেড়ে বসো।", "ch4_laundry_drain"),
        C("Open the linen basket.", "কাপড়ের ঝুড়ি খোলো।", "ch4_laundry_basket"),
        C("Check the water heater.", "ওয়াটার হিটার দেখো।", "ch4_laundry_heater"),
    ])

ch4["ch4_laundry_mirror"] = N(
    "Your reflection is a half-second late, and the circle of clean glass is slightly too small for your face. Behind you, the laundry door is open.\n\n"
    "In the mirror, it is closed.",
    "তোমার প্রতিচ্ছবি আধ সেকেন্ড দেরিতে, আর পরিষ্কার কাচের বৃত্তটা তোমার মুখের জন্য একটু ছোট। তোমার পেছনে লন্ড্রির দরজা খোলা।\n\n"
    "আয়নায় সেটা বন্ধ।",
    room="laundry",
    effects=[{"type": "sanity", "amount": -2}],
    choices=[
        C("Touch the glass.", "কাচ স্পর্শ করো।", "ch4_laundry_touch"),
        C("Step away.", "সরে যাও।", "ch4_laundry_intro"),
    ])

ch4["ch4_laundry_touch"] = N(
    "The glass is warm. Your reflection takes your hand a moment before you do, and its fingers are wet when you pull away.\n\n"
    "The tap behind you starts running.",
    "কাচটা উষ্ণ। তোমার প্রতিচ্ছবি তোমার আগেই হাত বাড়ায়, আর তুমি হাত সরালে তার আঙুল ভেজা।\n\n"
    "তোমার পেছনে কল ছুটে যায়।",
    room="laundry",
    effects=[{"type": "environment", "room": "laundry", "key": "damp", "value": 0.9},
             {"type": "flag", "key": "ch4_mirror_touched", "value": True},
             {"type": "intensity", "amount": 4},
             {"type": "sanity", "amount": -3}])

ch4["ch4_laundry_drain"] = N(
    "The drain is dry. Wedged under its grate is a photograph of 4A's door taken from inside the flat: the seal on the outside, the chain on the inside.\n\n"
    "Someone was locked in with a door that only opens inward.",
    "ড্রেনটা শুকনো। তার গ্রেটের নিচে ৪এ-এর দরজার ছবি, ফ্ল্যাটের ভেতর থেকে তোলা: বাইরে সিল, ভেতরে চেইন।\n\n"
    "কাউকে এমন দরজায় আটকে রাখা হয়েছিল যা শুধু ভেতরের দিকে খোলে।",
    room="laundry",
    effects=[{"type": "evidence", "id": "seal_photo"},
             {"type": "flag", "key": "ch4_seal_photo", "value": True},
             {"type": "sanity", "amount": -2}])

ch4["ch4_laundry_basket"] = N(
    "A caretaker's uniform, still damp, folded with the care of someone who expects to wear it tomorrow. The name tag says RAHMAN.\n\n"
    "The size is yours.",
    "কেয়ারটেকারের ইউনিফর্ম, এখনও ভেজা, এমন যত্নে ভাঁজ করা যেন কাল পরার ইচ্ছা আছে। নামফলকে লেখা রহমান।\n\n"
    "মাপটা তোমার।",
    room="laundry",
    effects=[{"type": "evidence", "id": "caretaker_contract"},
             {"type": "flag", "key": "ch4_uniform", "value": True},
             {"type": "sanity", "amount": -2}])

ch4["ch4_laundry_heater"] = N(
    "The heater is cold and its gauge is at zero. When you put your hand near it, the pipe knocks twice, politely, like someone asking to be let in.",
    "হিটার ঠান্ডা, গজ শূন্যে। হাত কাছে নিলে পাইপ দুইবার ঠকে, ভদ্রভাবে, যেন কেউ ঢুকতে অনুমতি চাইছে।",
    room="laundry",
    effects=[{"type": "audio", "id": "pipe_knock"},
             {"type": "environment", "room": "laundry", "key": "flicker", "value": 0.6}])

# --- Flat 4B ---------------------------------------------------------------

ch4["ch4_flat_intro"] = N(
    "Mrs. Chowdhury's flat is warm and smells of cardamom. The television is on with the sound off. Her chair is turned towards the door, and she is not in it.\n\n"
    "The phone on the side table has been lifted off the hook and set down again.",
    "মিসেস চৌধুরীর ফ্ল্যাট উষ্ণ, এলাচের গন্ধ। টেলিভিশন চালু, শব্দ বন্ধ। তার চেয়ার দরজার দিকে ঘোরানো, তিনি তাতে নেই।\n\n"
    "পাশের টেবিলের ফোন রিসিভার তুলে আবার রাখা হয়েছে।",
    room="flat_4b",
    choices=[
        C("Watch the television.", "টেলিভিশন দেখো।", "ch4_flat_tv"),
        C("Inspect the armchair.", "আর্মচেয়ার দেখো।", "ch4_flat_chair"),
        C("Look at the photographs.", "ছবিগুলো দেখো।", "ch4_flat_photos"),
        C("Pick up the telephone.", "টেলিফোন তুলো।", "ch4_flat_phone"),
        C("Open the curtain.", "পর্দা খোলো।", "ch4_flat_window"),
    ])

ch4["ch4_flat_tv"] = N(
    "The screen shows the fourth-floor landing from the ceiling. The timestamp is 02:10. In the corner of the frame, a caretaker stands very still, facing 4A.\n\n"
    "The coat is yours. The shift is tonight.",
    "পর্দায় ছাদ থেকে চতুর্থ তলার ল্যান্ডিং দেখা যায়। টাইমস্ট্যাম্প ০২:১০। ফ্রেমের কোণে একজন কেয়ারটেকার খুব স্থির হয়ে ৪এ-র দিকে মুখ করে দাঁড়িয়ে।\n\n"
    "কোটটা তোমার। শিফটটা আজ রাতের।",
    room="flat_4b",
    effects=[{"type": "evidence", "id": "voicemail_4a"},
             {"type": "flag", "key": "ch4_tape", "value": True},
             {"type": "sanity", "amount": -2}],
    choices=[
        C("Turn up the sound.", "শব্দ বাড়াও।", "ch4_flat_tape"),
        C("Turn it off.", "বন্ধ করো।", "ch4_flat_intro"),
    ])

ch4["ch4_flat_tape"] = N(
    "Your own voice, recorded flatly: \"If anyone finds this, the ledger is in the archive. The seal is not a door. It is a name the building wears.\"\n\n"
    "Then, quieter: \"I am going to sign it. I am sorry. I do not know which of us is speaking.\"",
    "তোমার নিজের গলায়, শুকনোভাবে রেকর্ড করা: \"কেউ যদি এটা পায়, খাতাটা আর্কাইভে। সিলটা দরজা নয়। এটা এমন একটা নাম যা বাড়িটা পরে।\"\n\n"
    "তারপর নিচু স্বরে: \"আমি সই করতে যাচ্ছি। দুঃখিত। কোনটা আমি বলছি, জানি না।\"",
    room="flat_4b",
    effects=[{"type": "flag", "key": "ch4_heard_tape", "value": True},
             {"type": "psych", "amount": 8},
             {"type": "sanity", "amount": -4},
             {"type": "intensity", "amount": 5}])

ch4["ch4_flat_chair"] = N(
    "The cardigan draped over the armchair is buttoned wrong: the second button in the first hole, the third in the second. It is still warm.\n\n"
    "The television reflection shows someone sitting in it.",
    "আর্মচেয়ারে রাখা কার্ডিগান ভুলভাবে বোতাম আঁটা: দ্বিতীয় বোতাম প্রথম ফাঁকে, তৃতীয়টা দ্বিতীয়তে। এটা এখনও উষ্ণ।\n\n"
    "টেলিভিশনের প্রতিচ্ছবিতে কেউ তাতে বসে আছে।",
    room="flat_4b",
    effects=[{"type": "entity_stage", "stage": 2},
             {"type": "entity_appear", "room": "flat_4b", "node": "ch4_sighting_flat"},
             {"type": "behavior", "id": "mimicking"},
             {"type": "sanity", "amount": -3}])

ch4["ch4_flat_photos"] = N(
    "Three frames on the wall: Mrs. Chowdhury at a wedding, Mrs. Chowdhury with a baby, and a woman in a caretaker's coat standing in front of 4A.\n\n"
    "The third photograph is newer than the other two.",
    "দেয়ালে তিনটা ফ্রেম: বিয়েতে মিসেস চৌধুরী, বাচ্চাকে নিয়ে মিসেস চৌধুরী, আর ৪এ-এর সামনে কেয়ারটেকারের কোটে এক নারী।\n\n"
    "তৃতীয় ছবিটা বাকি দুইটার চেয়ে নতুন।",
    room="flat_4b",
    effects=[{"type": "evidence", "id": "tenant_photo"},
             {"type": "flag", "key": "ch4_face", "value": True}],
    choices=[
        C("Compare it with the staff photograph.", "স্টাফের ছবির সঙ্গে মেলাও।", "ch4_flat_compare"),
        C("Leave the photographs.", "ছবিগুলো রেখে দাও।", "ch4_flat_intro"),
    ])

ch4["ch4_flat_compare"] = N(
    "The woman in the caretaker's coat has the same face as the scratched-out caretaker in the staff photograph. She also has your posture.\n\n"
    "The building has been employing the same person for fifty years. It has been using the same name.",
    "কেয়ারটেকারের কোটে যে নারী, তার মুখটা স্টাফের ছবিতে আঁচড়ে মোছা কেয়ারটেকারের মতোই। তার ভঙ্গিও তোমার মতো।\n\n"
    "বাড়িটা পঞ্চাশ বছর ধরে একই মানুষকে চাকরি দিচ্ছে। একই নাম ব্যবহার করছে।",
    room="flat_4b",
    effects=[{"type": "evidence", "id": "caretaker_lineage"},
             {"type": "flag", "key": "ch4_lineage_seen", "value": True},
             {"type": "sanity", "amount": -3}])

ch4["ch4_flat_phone"] = N(
    "You lift the receiver. The line is already open. A woman's voice, patient and slightly out of breath, asks whether you have signed yet.\n\n"
    "It is Mrs. Chowdhury's voice. Mrs. Chowdhury is standing in the doorway behind you.",
    "তুমি রিসিভার তোলো। লাইন আগেই খোলা। এক নারীর গলা, ধৈর্যশীল আর একটু শ্বাসকষ্টে, জিজ্ঞেস করে তুমি এখনও সই করেছ কি না।\n\n"
    "গলাটা মিসেস চৌধুরীর। মিসেস চৌধুরী তোমার পেছনে দরজার চৌকাঠে দাঁড়িয়ে।",
    room="flat_4b",
    effects=[{"type": "evidence", "id": "voicemail_4a"},
             {"type": "flag", "key": "ch4_phone_call", "value": True},
             {"type": "psych", "amount": 10},
             {"type": "sanity", "amount": -3}])

ch4["ch4_flat_window"] = N(
    "You pull the curtain back. The window does not show the street. It shows the archive, lit exactly as it is now, with a caretaker standing at the shelves.\n\n"
    "The caretaker in the window turns towards you before you move.",
    "তুমি পর্দা সরাও। জানালায় রাস্তা দেখা যায় না। আর্কাইভ দেখা যায়, ঠিক এখনকার মতো জ্বলছে, তাকের পাশে একজন কেয়ারটেকার দাঁড়িয়ে।\n\n"
    "তুমি নড়ার আগেই জানালার কেয়ারটেকার তোমার দিকে ঘোরে।",
    room="flat_4b",
    effects=[{"type": "environment", "room": "flat_4b", "key": "curtain", "value": 0.0},
             {"type": "flag", "key": "ch4_window", "value": True},
             {"type": "sanity", "amount": -3}])

ch4["ch4_sighting_flat"] = N(
    "The armchair is occupied now. The figure wears Mrs. Chowdhury's cardigan, buttoned wrong, and your face, arranged badly, as if remembered rather than seen.\n\n"
    "It does not speak. It pats the arm of the chair beside it.",
    "আর্মচেয়ারে এখন কেউ বসে। অবয়বটার গায়ে মিসেস চৌধুরীর কার্ডিগান, ভুল বোতাম, আর তোমার মুখ, খারাপভাবে সাজানো, যেন দেখে নয় মনে করে আঁকা।\n\n"
    "সে কথা বলে না। পাশের চেয়ারের হাতলটা থাপ্পড় দেয়।",
    room="flat_4b",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch4_saw_entity", "value": True},
             {"type": "sanity", "amount": -3}])


# --- Landing ---------------------------------------------------------------

ch4["ch4_landing_intro"] = N(
    "The fourth-floor landing is colder than the archive. 4A's seal is intact and dated tomorrow. 4B's door is open a hand's width.\n\n"
    "From inside 4A, someone is writing. The pen stops when you stand still.",
    "চতুর্থ তলার ল্যান্ডিং আর্কাইভের চেয়ে ঠান্ডা। ৪এ-এর সিল অটুট, তারিখ কাল। ৪বি-এর দরজা এক হাত প্রস্থ খোলা।\n\n"
    "৪এ-এর ভেতর থেকে কেউ লিখছে। তুমি স্থির হয়ে দাঁড়ালে কলমটা থামে।",
    room="night_landing",
    choices=[
        C("Listen at the sealed door.", "সিল করা দরজায় কান দাও।", "ch4_landing_4a"),
        C("Knock on Mrs. Chowdhury's door.", "মিসেস চৌধুরীর দরজায় ঠকঠক করো।", "ch4_landing_4b"),
        C("Go back down to the archive.", "আবার আর্কাইভে নামো।", "ch4_archive_intro"),
    ])

ch4["ch4_landing_4a"] = N(
    "The writing stops. A voice on the other side is calm, unhurried, and entirely familiar.\n\n"
    "\"You are late,\" it says. \"You are always late. I have kept the shift warm.\"",
    "লেখা থামে। ওপারের গলা শান্ত, তাড়াহুড়োহীন, আর পুরোপুরি চেনা।\n\n"
    "\"তুমি দেরি করেছ,\" সে বলে। \"তুমি সবসময় দেরি করো। আমি শিফটটা উষ্ণ রাখেছি।\"",
    room="night_landing",
    choices=[
        C("Ask who is speaking.", "জিজ্ঞেস করো কে বলছে।", "ch4_landing_deal"),
        C("Knock three times.", "তিনবার ঠকঠক করো।", "ch4_landing_knock"),
        C("Step away from the door.", "দরজা থেকে সরে যাও।", "ch4_landing_intro"),
    ])

ch4["ch4_landing_knock"] = N(
    "Three knocks answer immediately, from the other side of the seal, at the exact height of your hand.\n\n"
    "Then a fourth, lower down, as if someone smaller is standing beside them.",
    "তিনটা ঠক সঙ্গে সঙ্গে জবাব দেয়, সিলের ওপার থেকে, ঠিক তোমার হাতের উচ্চতায়।\n\n"
    "তারপর চতুর্থটা, আরও নিচে, যেন পাশে কেউ ছোট দাঁড়িয়ে।",
    room="night_landing",
    effects=[{"type": "flag", "key": "ch4_knocked", "value": True},
             {"type": "sanity", "amount": -3},
             {"type": "intensity", "amount": 4}])

ch4["ch4_landing_deal"] = N(
    "\"Amira,\" the voice says. \"Or whatever the ledger calls me now. The building needs a name to open with. Yours is already on the page. I only need you to say it aloud.\"\n\n"
    "The seal moves, once, like a held breath.",
    "\"আমিরা,\" গলাটা বলে। \"বা এখন খাতা যাই বলুক। বাড়িটার খোলার জন্য একটা নাম দরকার। তোমার নামটা আগেই পাতায় আছে। শুধু জোরে বলতে হবে।\"\n\n"
    "সিলটা একবার নড়ে, আটকে রাখা শ্বাসের মতো।",
    room="night_landing",
    effects=[{"type": "flag", "key": "ch4_invited", "value": True},
             {"type": "entity_stage", "stage": 2},
             {"type": "psych", "amount": 8},
             {"type": "sanity", "amount": -2}])

ch4["ch4_landing_4b"] = N(
    "Mrs. Chowdhury opens the door before you knock. She is dressed for the street, coat and shoes, and has been crying without making any noise.\n\n"
    "\"You are the new one,\" she says. \"You look like the last one. They all look like the last one.\"",
    "ঠকঠক করার আগেই মিসেস চৌধুরী দরজা খোলেন। তিনি বাইরে যাওয়ার পোশাকে, কোট আর জুতা পরা, আর কোনো শব্দ না করেই কেঁদেছেন।\n\n"
    "\"তুমি নতুনজন,\" তিনি বলেন। \"দেখতে আগেরজনের মতো। সবাই আগেরজনের মতো দেখতে।\"",
    room="night_landing",
    choices=[
        C("Ask about the tenant of 4A.", "৪এ-এর ভাড়াটে সম্পর্কে জিজ্ঞেস করো।", "ch4_chowdhury_name"),
        C("Ask what happens to the caretakers.", "কেয়ারটেকারদের কী হয় জিজ্ঞেস করো।", "ch4_chowdhury_caretaker"),
        C("Let her go.", "তাকে যেতে দাও।", "ch4_landing_intro"),
    ])

ch4["ch4_chowdhury_name"] = N(
    "\"Amira Rahman. She was the caretaker before the caretaker before you. In 1974 she signed a tenancy and a duty sheet in the same minute. The building kept both.\"\n\n"
    "She presses a folded page into your hand. It is warm from her pocket.",
    "\"আমিরা রহমান। তোমার আগের কেয়ারটেকারের আগের কেয়ারটেকার। ১৯৭৪ সালে একই মিনিটে একটা ভাড়াটানা আর একটা ডিউটি শিটে সই করেছিলেন। বাড়িটা দুটোই রেখে দিয়েছে।\"\n\n"
    "তিনি তোমার হাতে ভাঁজ করা একটা পাতা গুঁজে দেন। পকেটের উষ্ণতা এখনও আছে।",
    room="night_landing",
    effects=[{"type": "evidence", "id": "chowdhury_testimony"},
             {"type": "evidence", "id": "tenant_letter"},
             {"type": "flag", "key": "ch4_testimony", "value": True}],
    next="ch4_landing_intro")

ch4["ch4_chowdhury_caretaker"] = N(
    "\"They do not leave. They finish a shift and the building gives them another name to wear. Sometimes they come back to visit. Sometimes they come back as the visit.\"\n\n"
    "\"If you hear yourself in 4A, do not answer. That is how the last one ended.\"",
    "\"তারা যায় না। একটা শিফট শেষ করে, বাড়ি তাদের পরার জন্য আরেকটা নাম দেয়। কখনও তারা দেখা করতে ফেরে। কখনও তারা দেখা হয়ে ফেরে।\"\n\n"
    "\"৪এ-তে নিজের গলা শুনলে জবাব দিও না। আগেরজন এভাবেই শেষ হয়েছে।\"",
    room="night_landing",
    effects=[{"type": "evidence", "id": "chowdhury_testimony"},
             {"type": "flag", "key": "ch4_testimony", "value": True},
             {"type": "flag", "key": "ch4_warning", "value": True}],
    next="ch4_landing_intro")

ch4["ch4_sighting_landing"] = N(
    "At the end of the landing, a caretaker stands facing 4A with a hand flat on the seal. They are wearing your coat. They are the right height.\n\n"
    "The landing light goes out. When it returns, the seal is still intact and your coat is still on your back.",
    "ল্যান্ডিংয়ের শেষে একজন কেয়ারটেকার ৪এ-র দিকে মুখ করে দাঁড়িয়ে, সিলের ওপর হাত চেপে ধরে। তার গায়ে তোমার কোট। উচ্চতাও ঠিক।\n\n"
    "ল্যান্ডিংয়ের আলো নিভে যায়। ফিরলে সিল অটুট, তোমার কোটও তোমার গায়ে।",
    room="night_landing",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch4_saw_entity", "value": True},
             {"type": "sanity", "amount": -3}])

# --- Decisions and endings -------------------------------------------------

ch4["ch4_decision"] = N(
    "The archive closes at six. You have until then to decide what the ledger is for.\n\n"
    "On the desk, the pen is still warm.",
    "ছটায় আর্কাইভ বন্ধ হবে। খাতাটা কী কাজে লাগবে, তা ঠিক করার সময় ততক্ষণ।\n\n"
    "ডেস্কে কলমটা এখনও উষ্ণ।",
    room="archive",
    choices=[
        C("Take the ledger to the housing office.", "খাতাটা হাউজিং অফিসে নিয়ে যাও।", "ch4_confront",
          requires={"evidence_count": 3}, show_locked=True),
        C("Erase the tenancy from the ledger.", "খাতা থেকে ভাড়াটানাটা মুছে ফেলো।", "ch4_erase",
          requires={"evidence": "archive_ledger"}, show_locked=True),
        C("Accept the offer from 4A.", "৪এ-এর প্রস্তাব গ্রহণ করো।", "ch4_accept",
          requires={"flag": "ch4_invited"}, show_locked=True),
        C("Keep searching the building.", "বাড়িটা খোঁজা চালিয়ে যাও।", "ch4_hub_continue"),
    ])

ch4["ch4_hub_continue"] = N(
    "You fold the evidence into your coat and step back into the corridor. The building waits with the patience of something that owns the lease.",
    "তুমি প্রমাণগুলো কোটে ভাঁজ করে করিডোরে ফেরো। বাড়িটা এমন ধৈর্যে অপেক্ষা করে, যার হাতে লিজ আছে।",
    room="archive")

ch4["ch4_confront"] = N(
    "The housing office night line answers on the first ring. You read the ledger entry aloud.\n\n"
    "The clerk does not ask you to repeat it. She asks whether you are standing inside the building, and whether the door behind you is closed.",
    "হাউজিং অফিসের রাতের লাইন প্রথম রিংয়েই ধরে। তুমি খাতার এন্ট্রিটা জোরে পড়ো।\n\n"
    "কর্মী তোমাকে আবার বলতে বলেন না। তিনি জিজ্ঞেস করেন তুমি বাড়ির ভেতরে দাঁড়িয়ে কি না, আর তোমার পেছনের দরজা বন্ধ কি না।",
    room="lobby",
    choices=[
        C("Send the ledger page tonight.", "আজ রাতেই খাতার পাতা পাঠাও।", "ch4_ending_exposed"),
        C("Ask them to open 4A before dawn.", "ভোরের আগে ৪এ খুলতে বলো।", "ch4_confront_open"),
        C("Hang up and put the ledger back.", "ফোন রেখে খাতা ফিরিয়ে রাখো।", "ch4_decision"),
    ])

ch4["ch4_confront_open"] = N(
    "\"We cannot open a sealed flat without a tenant's consent,\" the clerk says. \"The tenant is listed as the caretaker. You are the caretaker.\"\n\n"
    "The line goes quiet in a way that is not silence.",
    "\"ভাড়াটের সম্মতি ছাড়া সিল করা ফ্ল্যাট খোলা যায় না,\" কর্মী বলেন। \"ভাড়াটে হিসেবে কেয়ারটেকারের নাম আছে। কেয়ারটেকার তুমি।\"\n\n"
    "লাইনটা এমনভাবে চুপ হয় যা নীরবতা নয়।",
    room="lobby",
    effects=[{"type": "flag", "key": "ch4_consent_trap", "value": True},
             {"type": "psych", "amount": 10}],
    choices=[
        C("Send the ledger page tonight.", "আজ রাতেই খাতার পাতা পাঠাও।", "ch4_ending_exposed"),
        C("Put the phone down.", "ফোন নামাও।", "ch4_decision"),
    ])

ch4["ch4_erase"] = N(
    "The ledger is open at 4A. The ink is old enough to lift with a damp thumb, and the page beneath is signed in your name.\n\n"
    "If the building needs a name to open with, you could give it a different one.",
    "খাতা ৪এ-তে খোলা। কালি এত পুরোনো যে ভেজা বুড়ো আঙুলে উঠে আসে, আর নিচের পাতায় তোমার নামে সই।\n\n"
    "বাড়িটার খোলার জন্য একটা নাম দরকার হলে, তুমি অন্য একটা নাম দিতে পারো।",
    room="archive",
    choices=[
        C("Tear out the tenancy page.", "ভাড়াটানার পাতাটা ছিঁড়ে ফেলো।", "ch4_ending_erased"),
        C("Write your own name over hers.", "তার নামের ওপর তোমার নাম লেখো।", "ch4_ending_taken"),
        C("Close the ledger.", "খাতা বন্ধ করো।", "ch4_decision"),
    ])

ch4["ch4_accept"] = N(
    "You say your name aloud on the fourth-floor landing. The seal does not tear. It loosens, like a knot remembering it was once a rope.\n\n"
    "Inside, someone sets down a pen and pushes a chair back.",
    "চতুর্থ তলার ল্যান্ডিংয়ে তুমি জোরে তোমার নাম বলো। সিলটা ছেঁড়ে না। সেটা আলগা হয়, যেমন একটা গিঁট মনে করতে পারে যে সে একসময় দড়ি ছিল।\n\n"
    "ভেতরে কেউ কলম নামিয়ে চেয়ার পিছনে ঠেলে।",
    room="night_landing",
    effects=[{"type": "entity_stage", "stage": 3},
             {"type": "entity_appear", "room": "night_landing", "node": "ch4_sighting_landing"},
             {"type": "behavior", "id": "manifesting"},
             {"type": "intensity", "amount": 10}],
    next="ch4_ending_taken")

ch4["ch4_ending_exposed"] = END(
    "ch4_exposed", "The Ledger Leaves the Building", "খাতা বাড়ি ছাড়ে",
    "You photograph every page, send them to the housing office, the fire service and a newspaper, and wait in the lobby with the ledger on your knees.\n\n"
    "At six, two clerks arrive. They do not open 4A. They open the ledger, read their own names in the caretaker column, and ask you, very politely, to sign for the keys.",
    "তুমি প্রতিটা পাতার ছবি তোলো, হাউজিং অফিস, ফায়ার সার্ভিস আর একটা পত্রিকায় পাঠাও, তারপর খাতাটা কোলে নিয়ে লবিতে অপেক্ষা করো।\n\n"
    "ছটায় দুইজন কর্মী আসে। তারা ৪এ খোলে না। তারা খাতা খোলে, কেয়ারটেকারের কলামে নিজেদের নাম পড়ে, আর খুব ভদ্রভাবে তোমাকে চাবির জন্য সই করতে বলে।",
    {"ch4_outcome_exposed": True, "ch4_complete": True}, unlocks=["chapter_5"], room="lobby")

ch4["ch4_ending_erased"] = END(
    "ch4_erased", "A Page Removed", "একটা পাতা ছেঁড়া",
    "The page comes out in one clean strip. The building settles, the way a body settles when a name is taken off a door.\n\n"
    "For three days, 4A does not exist. On the fourth, the housing office sends a new tenancy agreement. The name field is already filled in: yours, in your hand.",
    "পাতাটা এক টানে পরিষ্কার বেরিয়ে আসে। বাড়িটা থিতিয়ে পড়ে, যেমন দরজা থেকে নাম মুছে ফেললে শরীর থিতিয়ে পড়ে।\n\n"
    "তিন দিন ৪এ-এর অস্তিত্ব নেই। চতুর্থ দিনে হাউজিং অফিস নতুন ভাড়াটানা পাঠায়। নামের ঘরটা আগেই ভরা: তোমার, তোমার হাতে।",
    {"ch4_outcome_erased": True, "ch4_complete": True}, unlocks=["chapter_5"], room="archive")

ch4["ch4_ending_taken"] = END(
    "ch4_taken", "The Name on the Page", "পাতার নামটা",
    "You sign. The pen moves easily, as if it has been waiting for the hand to catch up.\n\n"
    "The caretaker who leaves the building at six has your coat and your face. You watch them go from the fourth-floor window, and then you turn back to the desk, because the shift is not over.",
    "তুমি সই করো। কলম সহজে চলে, যেন হাতটা ধরতে দেওয়ার অপেক্ষায় ছিল।\n\n"
    "ছটায় যে কেয়ারটেকার বাড়ি ছাড়ে, তার গায়ে তোমার কোট, মুখে তোমার মুখ। তুমি চতুর্থ তলার জানালা থেকে তাকে যেতে দেখো, তারপর ডেস্কে ফেরো, কারণ শিফট শেষ হয়নি।",
    {"ch4_outcome_taken": True, "ch4_complete": True}, unlocks=["chapter_5"], room="night_landing",
    effects=[{"type": "entity_withdraw"}])

# ---------------------------------------------------------------------------
# Chapter 5 — Behind the Sealed Door
# ---------------------------------------------------------------------------

ch5["ch5_arrive_exposed"] = N(
    "04:10. The clerks left the ledger on the desk and the building did not let them take it. You are still holding the key to 4A.\n\n"
    "There is a fifth flight of stairs tonight. There was not one yesterday.",
    "০৪:১০। কর্মীরা খাতাটা ডেস্কে রেখে গেছে, বাড়িটা তাদের নিতে দেয়নি। ৪এ-এর চাবি এখনও তোমার হাতে।\n\n"
    "আজ রাতে একটা পঞ্চম সিঁড়ি আছে। কাল ছিল না।",
    room="stair_5", clock="04:10", checkpoint=True,
    effects=[{"type": "evidence", "id": "caretaker_contract"}],
    next="ch5_stair_intro")

ch5["ch5_arrive_erased"] = N(
    "04:10. The page you tore out is back in the ledger, cleaner than before, and your name is on it in a hand that is almost yours.\n\n"
    "The stairwell continues past the fourth floor. It has always continued. You have simply never been tired enough to notice.",
    "০৪:১০। তুমি যে পাতা ছিঁড়েছিলে, সেটা খাতায় ফিরে এসেছে, আগের চেয়ে পরিষ্কার, আর তাতে তোমার নাম প্রায়-তোমার হাতে।\n\n"
    "সিঁড়িঘর চতুর্থ তলার পরেও চলেছে। এটা সবসময় চলেছে। তুমি শুধু এত ক্লান্ত হওনি যে খেয়াল করবে।",
    room="stair_5", clock="04:10", checkpoint=True,
    effects=[{"type": "evidence", "id": "archive_ledger"}],
    next="ch5_stair_intro")

ch5["ch5_arrive_taken"] = N(
    "04:10. You have been at work for five hours and the shift has been at work for fifty years.\n\n"
    "The caretaker who left at six took your coat. You are still wearing it. Both things are true, and the stairwell does not care which one you believe.",
    "০৪:১০। তুমি পাঁচ ঘণ্টা কাজ করেছ, আর শিফট পঞ্চাশ বছর ধরে কাজ করছে।\n\n"
    "ছটায় যে কেয়ারটেকার বেরিয়ে গেল, সে তোমার কোট নিয়ে গেছে। কোটটা এখনও তোমার গায়ে। দুটোই সত্য, আর সিঁড়িঘর বিশ্বাস করে না কোনটা।",
    room="stair_5", clock="04:10", checkpoint=True,
    effects=[{"type": "entity_stage", "stage": 3}],
    next="ch5_stair_intro")

ch5["ch5_arrive_default"] = N(
    "04:10. The building has one more flight than the plan allows, and the flight has one more door than the building admits.\n\n"
    "You climb because the night log has an empty line under your name.",
    "০৪:১০। নকশার অনুমতির চেয়ে বাড়িটায় একটা সিঁড়ি বেশি, আর সেই সিঁড়িতে বাড়ির স্বীকারের চেয়ে একটা দরজা বেশি।\n\n"
    "তুমি উঠছ, কারণ রাতের খাতায় তোমার নামের নিচে একটা ফাঁকা লাইন আছে।",
    room="stair_5", clock="04:10", checkpoint=True,
    next="ch5_stair_intro")

ch5["ch5_stair_intro"] = N(
    "The fifth landing is narrower than the fourth and colder than the basement. A cage light swings without a draught. 4A's door is here, and it is no longer sealed from this side.\n\n"
    "The housing notice beside it has been amended by hand: TENANT — CURRENT CARETAKER.",
    "পঞ্চম ল্যান্ডিং চতুর্থের চেয়ে সরু আর বেসমেন্টের চেয়ে ঠান্ডা। একটা খাঁচার বাতি বাতাস ছাড়াই দোলে। ৪এ-এর দরজা এখানে, আর এই দিক থেকে আর সিল করা নেই।\n\n"
    "পাশের হাউজিং নোটিশে হাতে যোগ করা: ভাড়াটে — বর্তমান কেয়ারটেকার।",
    room="stair_5",
    choices=[
        C("Read the housing notice.", "হাউজিং নোটিশ পড়ো।", "ch5_housing_notice"),
        C("Examine the door.", "দরজাটা দেখো।", "ch5_sealed_door"),
        C("Climb the last flight.", "শেষ সিঁড়িটা ওঠো।", "ch5_last_flight"),
        C("Listen at the lift.", "লিফটে কান দাও।", "ch5_lift"),
        C("Go back to the archive.", "আর্কাইভে ফিরে যাও।", "ch5_archive_check"),
        C("Look down the stairwell.", "সিঁড়িঘরের নিচে তাকাও।", "ch5_sighting_stair"),
    ])

ch5["ch5_housing_notice"] = N(
    "The printed notice is eight years old. The amendment is not. Under TENANT, someone has written your job title, and under that, in pencil: SHE HAS BEEN HERE SINCE 1974.\n\n"
    "The pencil is still on the floor.",
    "ছাপা নোটিশটা আট বছরের পুরোনো। হাতে লেখা যোগটা নয়। ভাড়াটের নিচে কেউ তোমার পদবি লিখেছে, আর তার নিচে পেনসিলে: সে ১৯৭৪ সাল থেকে এখানে।\n\n"
    "পেনসিলটা এখনও মেঝেতে।",
    room="stair_5",
    effects=[{"type": "evidence", "id": "caretaker_contract"},
             {"type": "flag", "key": "ch5_notice", "value": True}])

ch5["ch5_sealed_door"] = N(
    "The door is warm. The seal is a strip of paper, not tape: a tenancy agreement folded until it is the width of a hinge, glued across the frame.\n\n"
    "Every name on it has been crossed out except two. One is Amira Rahman. The other is blank.",
    "দরজাটা উষ্ণ। সিলটা টেপ নয়, কাগজের ফালি: একটা ভাড়াটানা, হাতলের চওড়া করে ভাঁজ করা, ফ্রেমের ওপর আঠালো।\n\n"
    "তার প্রতিটা নাম কাটা, দুটো ছাড়া। একটা আমিরা রহমান। অন্যটা ফাঁকা।",
    room="stair_5",
    effects=[{"type": "evidence", "id": "seal_photo"},
             {"type": "flag", "key": "ch5_door_seen", "value": True},
             {"type": "sanity", "amount": -2}],
    choices=[
        C("Press your palm to the seal.", "সিলে তোমার তালু চাবাও।", "ch5_seal_answer"),
        C("Read the blank line closely.", "ফাঁকা লাইনটা ভালো করে পড়ো।", "ch5_blank_line"),
        C("Step back.", "পিছিয়ে যাও।", "ch5_stair_intro"),
    ])

ch5["ch5_seal_answer"] = N(
    "The paper moves under your hand like something breathing. On the other side, a chair scrapes back.\n\n"
    "\"You took your time,\" says your voice. \"Sign, and I can stop being the one who waits.\"",
    "তোমার হাতের নিচে কাগজটা শ্বাস নেওয়ার মতো নড়ে। ওপারে একটা চেয়ার সরার শব্দ।\n\n"
    "\"তুমি সময় নিলে,\" তোমার গলা বলে। \"সই করো, তাহলে আমি অপেক্ষা করা বন্ধ করতে পারব।\"",
    room="stair_5",
    effects=[{"type": "flag", "key": "ch5_answered", "value": True},
             {"type": "psych", "amount": 12},
             {"type": "sanity", "amount": -3}])

ch5["ch5_blank_line"] = N(
    "The blank line is not blank. Under the lamp, at the right angle, there is an impression in the paper: your name, written hard enough to emboss, then erased.\n\n"
    "It has been written and erased many times. The paper is almost worn through.",
    "ফাঁকা লাইনটা ফাঁকা নয়। বাতির নিচে, ঠিক কোণে, কাগজে একটা চাপ আছে: তোমার নাম, এত জোরে লেখা যে দাগ বসেছে, তারপর মুছে ফেলা।\n\n"
    "অনেকবার লেখা আর মোছা হয়েছে। কাগজটা প্রায় ছিঁড়ে গেছে।",
    room="stair_5",
    effects=[{"type": "evidence", "id": "tenant_letter"},
             {"type": "flag", "key": "ch5_name_impression", "value": True},
             {"type": "sanity", "amount": -2}])

ch5["ch5_last_flight"] = N(
    "The last flight goes up past the cage light, past the place where a ceiling should be, and ends at a landing with the same door on it.\n\n"
    "You would need to know what you are walking into. The archive has told you most of it.",
    "শেষ সিঁড়িটা খাঁচার বাতি ছাড়িয়ে, যেখানে ছাদ থাকার কথা সেখানে না থেমে, এমন ল্যান্ডিংয়ে শেষ হয় যেখানে একই দরজা।\n\n"
    "ভেতরে কী আছে জেনে ঢোকা দরকার। আর্কাইভ বেশিরভাগ বলে দিয়েছে।",
    room="stair_5",
    choices=[
        C("Open the door and climb through.", "দরজা খুলে ভেতরে ওঠো।", "ch5_fifth_landing",
          requires={"evidence_count": 4}, show_locked=True),
        C("Go back for more evidence.", "আরও প্রমাণের জন্য ফেরো।", "ch5_locked_flight"),
    ])

ch5["ch5_locked_flight"] = N(
    "You put your hand on the rail and stop. Four pieces of paper is not enough to carry into a room that has been rehearsing you since 1974.\n\n"
    "The archive, the laundry, 4B, the cameras. The building is not hiding anything. It is waiting to see how much you want to know.",
    "তুমি রেল ধরে থামো। ১৯৭৪ সাল থেকে যে ঘর তোমাকে অভিনয় করাচ্ছে, সেখানে ঢোকার জন্য চার টুকরো কাগজ যথেষ্ট নয়।\n\n"
    "আর্কাইভ, লন্ড্রি, ৪বি, ক্যামেরা। বাড়িটা কিছু লুকাচ্ছে না। সে দেখতে চায় তুমি কতটা জানতে চাও।",
    room="stair_5", next="ch5_stair_intro")

ch5["ch5_lift"] = N(
    "The lift is not on the fifth floor. The indicator shows FOUR, then B, then a symbol that is neither. The doors open on the fourth-floor landing and close again without letting you in.\n\n"
    "Someone presses the button from inside.",
    "লিফট পঞ্চম তলায় নেই। ইন্ডিকেটরে চার, তারপর বি, তারপর এমন একটা চিহ্ন যা কোনোটাই নয়। দরজা চতুর্থ তলার ল্যান্ডিংয়ে খুলে আবার বন্ধ হয়, তোমাকে ঢুকতে না দিয়েই।\n\n"
    "ভেতর থেকে কেউ বোতাম চাপে।",
    room="stair_5",
    effects=[{"type": "audio", "id": "lift_chime"}, {"type": "sanity", "amount": -2}])

ch5["ch5_archive_check"] = N(
    "The archive is exactly as you left it, which is the problem. The ledger is open at 4A. The pen is warm. The chair is pulled out.\n\n"
    "You have not sat down yet.",
    "আর্কাইভ ঠিক যেমন রেখে গেছ, সেটাই সমস্যা। খাতা ৪এ-তে খোলা। কলম উষ্ণ। চেয়ার টানা।\n\n"
    "তুমি এখনও বসোনি।",
    room="archive",
    choices=[
        C("Search the shelves again.", "তাক আবার খোঁজো।", "ch5_archive_contract"),
        C("Return to the fifth landing.", "পঞ্চম ল্যান্ডিংয়ে ফেরো।", "ch5_stair_intro"),
    ])

ch5["ch5_archive_contract"] = N(
    "Behind the 1974 box, flat against the wall, is a caretaker's contract. The term is indefinite. The signature line has been reused so many times that the paper has gone soft.\n\n"
    "The clause at the bottom is handwritten: THE TENANT IS THE CARETAKER. THE CARETAKER IS THE TENANT.",
    "১৯৭৪-এর বাক্সের পেছনে, দেয়ালের গা ঘেঁষে একটা কেয়ারটেকারের চুক্তি। মেয়াদ অনির্দিষ্ট। স্বাক্ষরের লাইন এতবার ব্যবহার হয়েছে যে কাগজ নরম হয়ে গেছে।\n\n"
    "নিচের ধারাটা হাতে লেখা: ভাড়াটেই কেয়ারটেকার। কেয়ারটেকারই ভাড়াটে।",
    room="archive",
    effects=[{"type": "evidence", "id": "caretaker_contract"},
             {"type": "flag", "key": "ch5_contract", "value": True},
             {"type": "sanity", "amount": -2}])

ch5["ch5_fifth_landing"] = N(
    "You open the door onto the same landing, one floor higher. The cage light is here too, and the same notice, and the door you just came through, closed.\n\n"
    "The flat door stands open. The room beyond is furnished for 1974.",
    "তুমি দরজা খুলে এক তলা উপরে একই ল্যান্ডিং দেখো। খাঁচার বাতিও এখানে, একই নোটিশ, আর তুমি যে দরজা দিয়ে এলো সেটাও বন্ধ।\n\n"
    "ফ্ল্যাটের দরজা খোলা। ভেতরের ঘরটা ১৯৭৪ সালের মতো সাজানো।",
    room="stair_5",
    effects=[{"type": "room", "id": "room_4a_past"},
             {"type": "flag", "key": "ch5_entered_4a", "value": True},
             {"type": "intensity", "amount": 8}],
    next="ch5_memory_intro")

ch5["ch5_memory_intro"] = N(
    "The flat is 4A before the seal. The wallpaper is new. The table is set for two, and one of the cups is still steaming. The window is whole, and the rain outside is falling upwards.\n\n"
    "A woman in a caretaker's coat stands at the table with her back to you. She is the right height.",
    "ফ্ল্যাটটা সিলের আগের ৪এ। ওয়ালপেপার নতুন। টেবিলে দুজনের খাবার সাজানো, একটা কাপ এখনও বাষ্প ছাড়ছে। জানালাটা অটুট, আর বাইরের বৃষ্টি উপরের দিকে পড়ছে।\n\n"
    "কেয়ারটেকারের কোটে এক নারী টেবিলের পাশে পিছন ফিরে দাঁড়িয়ে। উচ্চতাটা ঠিক।",
    room="room_4a_past", clock="04:20", checkpoint=True,
    effects=[{"type": "entity_appear", "room": "room_4a_past", "node": "ch5_sighting_4a"},
             {"type": "behavior", "id": "observing"}],
    choices=[
        C("Look at the table.", "টেবিলটা দেখো।", "ch5_memory_table"),
        C("Look at the window.", "জানালাটা দেখো।", "ch5_memory_window"),
        C("Look at the bed.", "বিছানাটা দেখো।", "ch5_memory_bed"),
        C("Look at the photograph.", "ছবিটা দেখো।", "ch5_memory_photo"),
        C("Look into the mirror.", "আয়নায় তাকাও।", "ch5_memory_mirror"),
        C("Speak to her.", "তার সঙ্গে কথা বলো।", "ch5_final"),
    ])

ch5["ch5_memory_table"] = N(
    "Two plates. One has been eaten. The other has been arranged to look eaten: the same fork marks, the same folded napkin, the food pushed into the bin while someone listened for the door.\n\n"
    "Under the plate is a duty sheet, signed every night since 1974, always at 04:10.",
    "দুইটা থালা। একটায় খাওয়া হয়েছে। অন্যটা খাওয়ার মতো সাজানো: একই কাঁটাচামচের দাগ, একই ভাঁজ করা ন্যাপকিন, খাবারটা ডাস্টবিনে ঠেলে দেওয়া, যখন কেউ দরজার দিকে কান পেতে ছিল।\n\n"
    "থালার নিচে একটা ডিউটি শিট, ১৯৭৪ সাল থেকে প্রতিরাতে সই করা, সবসময় ০৪:১০-এ।",
    room="room_4a_past",
    effects=[{"type": "evidence", "id": "tenant_letter"},
             {"type": "flag", "key": "ch5_table", "value": True},
             {"type": "sanity", "amount": -2}])

ch5["ch5_memory_window"] = N(
    "The window is sealed on the outside with the same paper as the door. Through it, the street is 1974: the same cars, the same lamps, the same rain going the wrong way.\n\n"
    "Your reflection is in the glass. It is standing in the room behind you, and it is not wearing a coat.",
    "জানালাটা বাইরে থেকে দরজার মতো একই কাগজে সিল করা। এর ভেতর দিয়ে রাস্তা ১৯৭৪ সালের: একই গাড়ি, একই বাতি, একই বৃষ্টি উল্টো দিকে।\n\n"
    "কাচে তোমার প্রতিচ্ছবি। সে তোমার পেছনের ঘরে দাঁড়িয়ে, আর তার গায়ে কোট নেই।",
    room="room_4a_past",
    effects=[{"type": "psych", "amount": 8},
             {"type": "flag", "key": "ch5_window", "value": True},
             {"type": "sanity", "amount": -2}])

ch5["ch5_memory_bed"] = N(
    "The bed has not been slept in. A suitcase lies open on it, packed for one person, with a second coat folded on top that does not belong to the woman at the table.\n\n"
    "The coat has your name in the collar.",
    "বিছানায় কেউ ঘুমায়নি। একটা স্যুটকেস খোলা, একজনের জন্য প্যাক করা, তার ওপর ভাঁজ করা দ্বিতীয় একটা কোট যা টেবিলের নারীর নয়।\n\n"
    "কোটের কলারে তোমার নাম।",
    room="room_4a_past",
    effects=[{"type": "evidence", "id": "caretaker_contract"},
             {"type": "flag", "key": "ch5_bed", "value": True},
             {"type": "sanity", "amount": -3}])

ch5["ch5_memory_photo"] = N(
    "A single photograph on the wall, the only one in the flat: two women in caretaker's coats in front of the building. The taller one is Amira. The shorter one has your face.",
    "দেয়ালে একটাই ছবি, ফ্ল্যাটের একমাত্র: বাড়ির সামনে কেয়ারটেকারের কোটে দুই নারী। লম্বাটা আমিরা। খাটোটা তোমার মুখ।",
    room="room_4a_past",
    effects=[{"type": "evidence", "id": "tenant_photo"},
             {"type": "flag", "key": "ch5_photo", "value": True}],
    choices=[
        C("Turn the photograph over.", "ছবিটা উল্টাও।", "ch5_memory_photo_back"),
        C("Step away.", "সরে যাও।", "ch5_memory_intro"),
    ])

ch5["ch5_memory_photo_back"] = N(
    "On the back, in pencil: AMIRA RAHMAN — 4A — 1974. And beneath it, in the same hand, freshly sharpened: THE NEXT ONE SIGNS IN THE MORNING.\n\n"
    "You can hear the woman at the table breathing.",
    "পেছনে পেনসিলে: আমিরা রহমান — ৪এ — ১৯৭৪। আর তার নিচে, একই হাতে, সদ্য শান দেওয়া: পরেরজন সকালে সই করে।\n\n"
    "টেবিলের নারীর শ্বাস তুমি শুনতে পাও।",
    room="room_4a_past",
    effects=[{"type": "flag", "key": "ch5_names", "value": True},
             {"type": "evidence", "id": "caretaker_lineage"},
             {"type": "sanity", "amount": -2}])

ch5["ch5_memory_mirror"] = N(
    "The hall mirror is old enough to have lost its silver at the edges. In it, the room is empty. The table is not set. The window is sealed from the inside.\n\n"
    "The woman is standing behind you, and her reflection is the only one in the glass.",
    "হলের আয়না এত পুরোনো যে কিনারার রুপো উঠে গেছে। তাতে ঘরটা খালি। টেবিল সাজানো নয়। জানালা ভেতর থেকে সিল করা।\n\n"
    "নারীর দাঁড়ানো তোমার পেছনে, আর কাচে একমাত্র প্রতিচ্ছবি তার।",
    room="room_4a_past",
    effects=[{"type": "psych", "amount": 12},
             {"type": "flag", "key": "ch5_mirror", "value": True},
             {"type": "sanity", "amount": -3}])

ch5["ch5_sighting_4a"] = N(
    "She turns. Her face is your face after a night without sleep, and her coat is the one from the photograph, and she is holding out a pen.\n\n"
    "When you blink, the table is set for one.",
    "সে ঘোরে। তার মুখটা এক রাত না ঘুমানো তোমার মুখ, তার কোটটা ছবির কোট, আর সে তোমার দিকে একটা কলম বাড়িয়ে দিচ্ছে।\n\n"
    "তুমি চোখ পলক ফেললে টেবিল একজনের জন্য সাজানো।",
    room="room_4a_past",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch5_saw_entity", "value": True},
             {"type": "sanity", "amount": -4}])

ch5["ch5_sighting_stair"] = N(
    "On the stairs below you, a caretaker climbs towards the fifth landing with a ledger under one arm. They are wearing your coat. They are taking the steps at your pace.\n\n"
    "When you stop, the footsteps below stop. When you continue, they continue.",
    "তোমার নিচের সিঁড়িতে একজন কেয়ারটেকার বগলে খাতা নিয়ে পঞ্চম ল্যান্ডিংয়ের দিকে উঠছে। তার গায়ে তোমার কোট। সে তোমার গতিতেই পা ফেলে।\n\n"
    "তুমি থামলে নিচের পায়ের শব্দ থামে। তুমি এগোলেই সে এগোয়।",
    room="stair_5",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch5_saw_entity", "value": True},
             {"type": "sanity", "amount": -3}])

ch5["ch5_final"] = N(
    "She does not speak first. She sets the pen on the table and turns the ledger to the blank line.\n\n"
    "\"One of us has to be the name,\" she says. \"It does not have to be you. It has never had to be you.\"",
    "সে আগে কথা বলে না। কলমটা টেবিলে রেখে খাতাটা ফাঁকা লাইনে খুলে দেয়।\n\n"
    "\"আমাদের একজনকে নাম হতে হবে,\" সে বলে। \"তোমাকেই হতে হবে না। কখনও তোমাকেই হতে হয়নি।\"",
    room="room_4a_past",
    choices=[
        C("Seal the door from this side.", "এই দিক থেকে দরজাটা সিল করো।", "ch5_choose_seal"),
        C("Write your name in the ledger.", "খাতায় তোমার নাম লেখো।", "ch5_choose_name",
          requires={"evidence": "archive_ledger"}, show_locked=True),
        C("Tear the seal and let her out.", "সিল ছিঁড়ে তাকে বের হতে দাও।", "ch5_choose_open",
          requires={"flag": "ch5_names"}, show_locked=True),
        C("Take the record to the street and wait for six.", "রেকর্ড নিয়ে রাস্তায় গিয়ে ছটা পর্যন্ত অপেক্ষা করো।", "ch5_choose_morning",
          requires={"evidence_count": 6}, show_locked=True),
    ])

ch5["ch5_choose_seal"] = N(
    "You take the strip of tenancy paper from the frame. It is warm and slightly damp, like something that has been held.\n\n"
    "Sealing it again will not kill her. It will only mean she waits in the room she has already waited in for fifty years.",
    "তুমি ফ্রেম থেকে ভাড়াটানার কাগজের ফালিটা নাও। এটা উষ্ণ আর একটু ভেজা, যেন কেউ ধরে রেখেছিল।\n\n"
    "আবার সিল করলে সে মরবে না। শুধু যে ঘরে পঞ্চাশ বছর অপেক্ষা করেছে, সেখানেই অপেক্ষা করবে।",
    room="room_4a_past",
    choices=[
        C("Press the seal back into place.", "সিলটা আবার জায়গায় চাপাও।", "ch5_ending_seal"),
        C("Leave it open.", "খোলা রেখে দাও।", "ch5_final"),
    ])

ch5["ch5_choose_name"] = N(
    "The ledger is open at the blank line. The pen is warm. Your name is already impressed in the paper, waiting to be traced.\n\n"
    "If you write it, the building has a caretaker. If you write hers, it has a tenant. Either way, one of you stays.",
    "খাতা ফাঁকা লাইনে খোলা। কলম উষ্ণ। তোমার নাম কাগজে আগেই চাপা আছে, শুধু ওপরে লেখা বাকি।\n\n"
    "তুমি লিখলে বাড়িটার একজন কেয়ারটেকার আছে। তার নাম লিখলে একজন ভাড়াটে। যেভাবেই হোক, একজন থেকে যায়।",
    room="room_4a_past",
    choices=[
        C("Sign your own name.", "তোমার নিজের নামে সই করো।", "ch5_ending_name"),
        C("Write Amira's name instead.", "বরং আমিরার নাম লেখো।", "ch5_ending_four_a"),
        C("Put the pen down.", "কলম নামিয়ে রাখো।", "ch5_final"),
    ])

ch5["ch5_choose_open"] = N(
    "The seal is only paper. It comes away in one piece, and the door behind it is not locked, and the woman on the other side is not standing where she was.\n\n"
    "She is already in the corridor, looking at the stairs.",
    "সিলটা শুধু কাগজ। এক টানে উঠে আসে, পেছনের দরজা তালাবন্ধ নয়, আর ওপারের নারী আগের জায়গায় দাঁড়িয়ে নেই।\n\n"
    "সে ইতিমধ্যে করিডোরে, সিঁড়ির দিকে তাকিয়ে।",
    room="stair_5",
    choices=[
        C("Let her go down first.", "আগে তাকে নামতে দাও।", "ch5_ending_four_a"),
        C("Take her place in the room.", "তার জায়গায় ঘরে ঢুকো।", "ch5_ending_name"),
        C("Close the door.", "দরজা বন্ধ করো।", "ch5_choose_seal"),
    ])

ch5["ch5_choose_morning"] = N(
    "You gather the ledger, the letter, the contract, the photographs and the camera log in a caretaker's bag.\n\n"
    "The street door is at the bottom of five flights. The building does not stop you. It only turns off the lights behind you, one landing at a time.",
    "তুমি খাতা, চিঠি, চুক্তি, ছবি আর ক্যামেরার লগ কেয়ারটেকারের ব্যাগে জড়ো করো।\n\n"
    "পাঁচ তলার নিচে রাস্তার দরজা। বাড়িটা তোমাকে থামায় না। শুধু তোমার পেছনে এক ল্যান্ডিং করে আলো নিভায়।",
    room="night_landing",
    choices=[
        C("Step out and wait for six.", "বেরিয়ে ছটা পর্যন্ত অপেক্ষা করো।", "ch5_ending_morning"),
        C("Go back up.", "আবার উপরে যাও।", "ch5_final"),
    ])

ch5["ch5_ending_seal"] = END(
    "ch5_seal", "The Seal, Replaced", "সিল, আবার",
    "You press the paper back across the frame and hold it until the warmth leaves your palm.\n\n"
    "At six, the morning caretaker finds you asleep at the archive desk with the ledger open. He does not wake you. He signs the line under your name, and the line is already dry.",
    "তুমি কাগজটা আবার ফ্রেমের ওপর চেপে ধরো, তালুর উষ্ণতা চলে যাওয়া পর্যন্ত ছাড়ো না।\n\n"
    "ছটায় সকালের কেয়ারটেকার তোমাকে আর্কাইভের ডেস্কে ঘুমিয়ে দেখে, খাতা খোলা। সে তোমাকে ডাকে না। তোমার নামের নিচের লাইনে সই করে, আর লাইনটা আগেই শুকনো।",
    {"ch5_outcome_seal": True, "ch5_complete": True}, room="room_4a_past")

ch5["ch5_ending_name"] = END(
    "ch5_name", "The New Caretaker", "নতুন কেয়ারটেকার",
    "You sign. The building takes the name the way a lock takes a key: without thanks, without complaint.\n\n"
    "Amira walks down the stairs into the rain and does not look back. You stay at the table, because someone has to keep the shift warm, and the cup is still steaming.",
    "তুমি সই করো। বাড়িটা নামটা তালার চাবির মতো নেয়: ধন্যবাদ ছাড়া, অভিযোগ ছাড়া।\n\n"
    "আমিরা সিঁড়ি দিয়ে বৃষ্টিতে নেমে যায়, পেছনে তাকায় না। তুমি টেবিলে থেকে যাও, কারণ কাউকে শিফট উষ্ণ রাখতে হবে, আর কাপটা এখনও বাষ্প ছাড়ছে।",
    {"ch5_outcome_name": True, "ch5_complete": True}, room="room_4a_past",
    effects=[{"type": "entity_stage", "stage": 3}])

ch5["ch5_ending_four_a"] = END(
    "ch5_four_a", "Tenant of 4A", "৪এ-এর ভাড়াটে",
    "The woman in the caretaker's coat walks out of the building at 05:58 and the street accepts her as if she had only stepped out for milk.\n\n"
    "The flat behind her is empty. The ledger has a tenancy again: AMIRA RAHMAN, terminated by hand. Under it, the building has added a second line. It is waiting for a signature.",
    "কেয়ারটেকারের কোটে নারী ০৫:৫৮-এ বাড়ি ছাড়ে, আর রাস্তা তাকে এমনভাবে গ্রহণ করে যেন সে শুধু দুধ আনতে বেরিয়েছিল।\n\n"
    "তার পেছনের ফ্ল্যাট খালি। খাতায় আবার ভাড়াটানা: আমিরা রহমান, হাতে সমাপ্ত। তার নিচে বাড়ি দ্বিতীয় লাইন যোগ করেছে। সেটা স্বাক্ষরের অপেক্ষায়।",
    {"ch5_outcome_four_a": True, "ch5_complete": True}, room="stair_5",
    effects=[{"type": "entity_withdraw"}])

ch5["ch5_ending_morning"] = END(
    "ch5_morning", "Six O'Clock, With Evidence", "ছটা, প্রমাণসহ",
    "You sit on the wet steps until the housing office opens, with the ledger against your chest and the camera log in your coat.\n\n"
    "They take everything. They do not open 4A. But at nine, a van arrives with a new seal, and the seal has a case number on it, and the case number is not the building's.",
    "তুমি ভেজা সিঁড়িতে বসে থাকো হাউজিং অফিস খোলা পর্যন্ত, বুকে খাতা আর কোটে ক্যামেরার লগ।\n\n"
    "তারা সব নিয়ে নেয়। তারা ৪এ খোলে না। কিন্তু ন'টায় একটা ভ্যান নতুন সিল নিয়ে আসে, সিলে একটা মামলা নম্বর, আর মামলা নম্বরটা বাড়িটার নয়।",
    {"ch5_outcome_morning": True, "ch5_complete": True}, room="lobby")

# ---------------------------------------------------------------------------
# Writer and validator
# ---------------------------------------------------------------------------

PAYLOADS = [
    {
        "path": "data/narrative/chapter_4.json",
        "data": {
            "chapter": "chapter_4",
            "title": "The Resident Who Never Left",
            "start": "ch4_archive_intro",
            "start_room": "archive",
            "clock": "02:10",
            "nodes": ch4,
        },
        "entry_nodes": [
            "ch4_archive_intro", "ch4_arrive_default", "ch4_arrive_daybreak",
            "ch4_arrive_truth", "ch4_arrive_mimic", "ch4_arrive_sealed", "ch4_arrive_resign",
        ],
    },
    {
        "path": "data/narrative/chapter_5.json",
        "data": {
            "chapter": "chapter_5",
            "title": "Behind the Sealed Door",
            "start": "ch5_stair_intro",
            "start_room": "stair_5",
            "clock": "04:10",
            "nodes": ch5,
        },
        "entry_nodes": [
            "ch5_stair_intro", "ch5_arrive_default", "ch5_arrive_exposed",
            "ch5_arrive_erased", "ch5_arrive_taken",
        ],
    },
]


def reachable(nodes, start):
    seen = set()
    stack = [start]
    # Sighting nodes legitimately have no narrative edge: the entity controller
    # opens them at runtime. Count every node referenced by an appearance effect.
    for node in nodes.values():
        for effect in node.get("effects", []):
            if effect.get("type") == "entity_appear" and effect.get("node"):
                stack.append(effect["node"])
    while stack:
        node_id = stack.pop()
        if node_id in seen or node_id not in nodes:
            continue
        seen.add(node_id)
        node = nodes[node_id]
        if node.get("next"):
            stack.append(node["next"])
        for choice in node.get("choices", []):
            stack.append(choice["next"])
    return seen


def validate(payload):
    data = payload["data"]
    nodes = data["nodes"]
    problems = []
    for node_id, node in nodes.items():
        targets = []
        if node.get("next"):
            targets.append(node["next"])
        for choice in node.get("choices", []):
            targets.append(choice["next"])
            if not choice.get("text", {}).get("en") or not choice.get("text", {}).get("bn"):
                problems.append(f"{node_id}: choice missing bilingual text")
        for target in targets:
            if target not in nodes:
                problems.append(f"{node_id}: missing destination {target}")
        text = node.get("text", {})
        if not text.get("en") or not text.get("bn"):
            problems.append(f"{node_id}: missing bilingual text")
    reach = set()
    for start_node in payload.get("entry_nodes", [data["start"]]):
        reach |= reachable(nodes, start_node)
    for node_id in nodes:
        if node_id not in reach:
            problems.append(f"{node_id}: unreachable")
    endings = [n for n in nodes.values() if n.get("type") == "ending"]
    for node in endings:
        if not node.get("ending", {}).get("epilogue", {}).get("en"):
            problems.append("ending missing epilogue")
    return problems, len(nodes), len(endings)


def main():
    failed = False
    for payload in PAYLOADS:
        problems, count, endings = validate(payload)
        if problems:
            failed = True
            print(f"{payload['path']}: {len(problems)} problem(s)")
            for problem in problems:
                print("  -", problem)
        else:
            print(f"{payload['path']}: {count} nodes, {endings} endings, valid")
    if failed:
        sys.exit(1)
    for payload in PAYLOADS:
        path = os.path.join(ROOT, payload["path"])
        with open(path, "w", encoding="utf-8") as handle:
            json.dump(payload["data"], handle, ensure_ascii=False, indent="\t")
            handle.write("\n")
        print("wrote", payload["path"])


if __name__ == "__main__":
    main()
