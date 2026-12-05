"""Narrative content for Chapter 6 — Beneath the Building (Phase 7).

Node data is authored here in full (English + Bengali) and written to
data/narrative/chapter_6.json by tools/build_phase7.py. Keeping the prose in a
build script makes the bilingual pairs impossible to leave half-translated.
"""

CHAPTER = {
    "chapter": "chapter_6",
    "title": "Beneath the Building",
    "start": "ch6_arrive_default",
    "start_room": "basement_plant_stair",
    "clock": "04:40",
    "nodes": {},
}

def N(en, bn, **kw):
    node = {"text": {"en": en, "bn": bn}}
    node.update(kw)
    return node

def C(en, bn, nxt, **kw):
    choice = {"text": {"en": en, "bn": bn}, "next": nxt}
    choice.update(kw)
    return choice

nodes = CHAPTER["nodes"]

# ---------------------------------------------------------------------------
# Entry routes (one per Chapter 5 ending, plus a profile entry)
# ---------------------------------------------------------------------------

nodes["ch6_arrive_seal"] = N(
    "04:40. You wake at the archive desk with your palm still warm from the seal. The board in the plant room has thrown itself: every breaker down, the emergency lamps breathing red.\n\nThe previous caretaker's toolbox is open on the floor. You did not open it.",
    "০৪:৪০। আর্কাইভের ডেস্কে ঘুম থেকে জাগো, তালু এখনও সিলের উষ্ণতায়। প্ল্যান্ট রুমের বোর্ড নিজে থেকেই ট্রিপ করেছে: সব ব্রেকার নিচে, ইমার্জেন্সি বাতি লাল শ্বাস নিচ্ছে।\n\nসাবেক কেয়ারটেকারের টুলবক্স মেঝেতে খোলা। তুমি খোলোনি।",
    room="basement_plant_stair", clock="04:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch6_entered", "value": True},
             {"type": "entity_stage", "stage": 2}],
    next="ch6_stair_intro")

nodes["ch6_arrive_name"] = N(
    "04:40. Your signature is dry in the ledger and your hand still smells of the pen. Somewhere under the floor, a pump starts and stops, starts and stops.\n\nThe plant room door is open. The toolbox is already out.",
    "০৪:৪০। খাতায় তোমার সই শুকনো, হাতে এখনও কলমের গন্ধ। মেঝের নিচে কোথাও একটা পাম্প চালু হয়, থামে, আবার চালু হয়।\n\nপ্ল্যান্ট রুমের দরজা খোলা। টুলবক্স আগেই বের করা।",
    room="basement_plant_stair", clock="04:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch6_entered", "value": True},
             {"type": "evidence", "id": "pump_cycle_log"}],
    next="ch6_stair_intro")

nodes["ch6_arrive_four_a"] = N(
    "04:40. You come down from the fifth landing with her coat folded over your arm. The lift will not take you below the ground floor tonight, so you take the service stair behind the plant room.\n\nIt keeps going after the basement. It did not, yesterday.",
    "০৪:৪০। পঞ্চম ল্যান্ডিং থেকে নামো, বাহুতে ভাঁজ করা তার কোট। লিফট আজ রাতে নিচতলার নিচে নামে না, তাই প্ল্যান্ট রুমের পেছনের সার্ভিস সিঁড়ি ধরো।\n\nবেসমেন্টের পরেও সিঁড়িটা চলতে থাকে। কাল চলত না।",
    room="basement_plant_stair", clock="04:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch6_entered", "value": True},
             {"type": "entity_stage", "stage": 3}],
    next="ch6_stair_intro")

nodes["ch6_arrive_morning"] = N(
    "04:40. You came back in through the street door because the bag was still in the archive and the street was too quiet to walk away from.\n\nThe plant room light is on. The hatch under the floor mat is open, and the ladder is wet.",
    "০৪:৪০। রাস্তার দরজা দিয়েই ফিরে এসেছ, কারণ ব্যাগটা আর্কাইভেই ছিল, আর রাস্তা এত চুপ ছিল যে হেঁটে চলে যাওয়া যায়নি।\n\nপ্ল্যান্ট রুমের আলো জ্বলছে। ম্যাটের নিচের হ্যাচ খোলা, মইটা ভেজা।",
    room="basement_plant_stair", clock="04:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch6_entered", "value": True},
             {"type": "evidence", "id": "pump_cycle_log"}],
    next="ch6_stair_intro")

nodes["ch6_arrive_default"] = N(
    "04:40. The shift sheet says the plant room needs a second look before six. The board has been running hot since the rain started, and the floor under the mat is warmer than the pipes.\n\nThe mat is not fixed down.",
    "০৪:৪০। শিফট শিট বলছে ছটার আগে প্ল্যান্ট রুম আরেকবার দেখা দরকার। বৃষ্টি শুরু হওয়ার পর থেকে বোর্ড গরম চলছে, আর ম্যাটের নিচের মেঝে পাইপের চেয়ে উষ্ণ।\n\nম্যাটটা আটকানো নেই।",
    room="basement_plant_stair", clock="04:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch6_entered", "value": True}],
    next="ch6_stair_intro")

# ---------------------------------------------------------------------------
# The service stair and the hatch
# ---------------------------------------------------------------------------

nodes["ch6_stair_intro"] = N(
    "The service stair is narrower than the plan's fire stair and lit by two lamps, one of which is a bulb in a jam jar. At the bottom there is a landing with a steel door and a smell of wet lime.\n\nThe building's plans show a plant room, a coal store and nothing else under the ground floor. This landing is not on them.",
    "সার্ভিস সিঁড়িটা নকশার ফায়ার সিঁড়ির চেয়ে সরু, দুটো বাতি জ্বলে, একটা জার-ঢাকা বাল্ব। নিচে ইস্পাতের দরজা আর ভেজা চুনের গন্ধওয়ালা একটা ল্যান্ডিং।\n\nবাড়ির নকশায় নিচতলার নিচে প্ল্যান্ট রুম, কয়লা ঘর আর কিছু নেই। এই ল্যান্ডিং নকশায় নেই।",
    room="basement_plant_stair",
    choices=[
        C("Read the inspection plate.", "ইনস্পেকশন প্লেট পড়ো।", "ch6_plate"),
        C("Listen at the steel door.", "ইস্পাতের দরজায় কান দাও।", "ch6_door_listen"),
        C("Open the steel door.", "ইস্পাতের দরজা খোলো।", "ch6_flood_gate",
          requires={"all": [{"flag": "ch6_board_live"}]}, show_locked=True),
        C("Climb back to the plant room.", "প্ল্যান্ট রুমে ফিরে যাও।", "ch6_return_up"),
    ])

nodes["ch6_plate"] = N(
    "A brass plate, screwed on upside down: LEVEL B — MAINTENANCE — 1973. The screws are new. Someone has scratched a second line under the year: NOT ON THE PLAN. DO NOT VENT.\n\n1973 is a year before the building opened.",
    "উল্টো করে স্ক্রু করা পিতলের প্লেট: লেভেল বি — মেইনটেন্যান্স — ১৯৭৩। স্ক্রুগুলো নতুন। কেউ বছরের নিচে আরেকটা লাইন scratc করেছে: নকশায় নেই। ভেন্ট কোরো না।\n\n১৯৭৩ সাল বাড়ি খোলার এক বছর আগে।",
    room="basement_plant_stair",
    effects=[{"type": "evidence", "id": "level_b_plate"},
             {"type": "flag", "key": "ch6_plate", "value": True}])

nodes["ch6_door_listen"] = N(
    "Behind the steel door: water moving with a rhythm that is almost breathing, and then, distinctly, three knocks. Not on the door. On the other side of the corridor, some twenty metres in.\n\nThe knocks come again, in the same place, patiently.",
    "ইস্পাতের দরজার ওপারে: প্রায় শ্বাসের মতো ছন্দে পানি চলছে, তারপর স্পষ্ট তিনটে ঠকঠক। দরজায় নয়। করিডোরের ওপারে, মোটামুটি বিশ মিটার ভেতরে।\n\nঠকঠক আবার আসে, একই জায়গায়, ধৈর্য ধরে।",
    room="basement_plant_stair",
    sfx=["knock_triple"],
    effects=[{"type": "psych", "amount": 6.0},
             {"type": "flag", "key": "ch6_knocks", "value": True}])

nodes["ch6_return_up"] = N(
    "The plant room is exactly as you left it, which is not reassuring: the toolbox has been closed, and the spare fuse box is open.\n\nThe board is still dead. Whatever is running the emergency lamps is not on the board.",
    "প্ল্যান্ট রুম ঠিক যেমন রেখে গেছ, যা ভরসা দেয় না: টুলবক্স বন্ধ, স্পেয়ার ফিউজের বাক্স খোলা।\n\nবোর্ড এখনও মৃত। ইমার্জেন্সি বাতি যা চালাচ্ছে, সেটা বোর্ডে নেই।",
    room="plant_room",
    choices=[
        C("Work the distribution board.", "ডিস্ট্রিবিউশন বোর্ড নিয়ে কাজ করো।", "ch6_board_hint"),
        C("Go back down the hatch.", "হ্যাচ দিয়ে আবার নিচে যাও।", "ch6_stair_intro"),
    ])

nodes["ch6_board_hint"] = N(
    "Eight breakers, one of them unlabelled, and the load meter pinned red with everything off. The unlabelled breaker has a strip of tape on it in handwriting that matches the plate: B LEVEL ONLY.\n\nYou will have to bring the board up without the 4A ring, and you will need the generator circuit live to open the door below.",
    "আটটা ব্রেকার, একটার নাম নেই, আর সব বন্ধ থাকা সত্ত্বেও লোড মিটার লালে আটকানো। নামহীন ব্রেকারে টেপ, হাতের লেখা প্লেটের মতোই: শুধু বি লেভেল।\n\n৪এ রিং ছাড়া বোর্ড তোলা হবে, আর নিচের দরজা খুলতে জেনারেটর সার্কিট চালু লাগবে।",
    room="plant_room",
    effects=[{"type": "flag", "key": "ch6_board_hint", "value": True}])

# ---------------------------------------------------------------------------
# Flooded corridor
# ---------------------------------------------------------------------------

nodes["ch6_flood_gate"] = N(
    "The steel door opens onto a corridor with six inches of standing water and a ceiling low enough to make you stoop. The water is warm.\n\nA pump housing sits at the far end with its cover off. The lights here are emergency strips, and only half of them are lit.",
    "ইস্পাতের দরজা খুললে ছয় ইঞ্চি দাঁড়ানো পানি আর এত নিচু ছাদ যে ঝুঁকে চলতে হয়। পানিটা উষ্ণ।\n\nদূরের মাথায় কভার খোলা একটা পাম্প হাউজিং। এখানের আলো ইমার্জেন্সি স্ট্রিপ, অর্ধেক জ্বলছে।",
    room="flooded_corridor",
    effects=[{"type": "environment", "room": "flooded_corridor", "key": "damp", "value": 0.85},
             {"type": "flag", "key": "ch6_flood_entered", "value": True}],
    choices=[
        C("Wade to the pump.", "পাম্পের দিকে হেঁটে যাও।", "ch6_pump"),
        C("Look at the waterline on the wall.", "দেয়ালের পানির দাগ দেখো।", "ch6_waterline"),
        C("Follow the telephone cable.", "টেলিফোনের তার অনুসরণ করো।", "ch6_cable"),
        C("Open the door at the far end.", "দূরের মাথার দরজা খোলো।", "ch6_generator_door"),
    ])

nodes["ch6_waterline"] = N(
    "The waterline is a foot above the present flood and eleven years old. Under it, in paint, someone has marked heights with dates: 1974, 1981, 1993, 2007. Each one is higher than the last.\n\nThe building has been filling since it opened.",
    "পানির দাগ বর্তমান বন্যায় এক ফুট ওপরে, এগারো বছরের পুরোনো। তার নিচে রঙে তারিখসহ উচ্চতা লেখা: ১৯৭৪, ১৯৮১, ১৯৯৩, ২০০৭। প্রতিটা আগেরটার চেয়ে উঁচু।\n\nবাড়িটা খোলার পর থেকেই ভরে উঠছে।",
    room="flooded_corridor",
    effects=[{"type": "evidence", "id": "flood_marks"},
             {"type": "flag", "key": "ch6_waterline", "value": True}])

nodes["ch6_cable"] = N(
    "A telephone cable runs along the skirting, stapled, then not stapled, then tied in a knot around a pipe. It ends in a junction box with no wires leaving it.\n\nAs you crouch, the cable hums.",
    "স্কার্টিং ধরে একটা টেলিফোন তার, স্টেপল করা, তারপর স্টেপলহীন, তারপর পাইপে গিঁট দেওয়া। শেষ হয় একটা জাংশন বাক্সে, যেখান থেকে কোনো তার বেরোয় না।\n\nতুমি ঝুঁকতেই তারটা গুনগুন করে।",
    room="flooded_corridor",
    effects=[{"type": "evidence", "id": "dead_extension"},
             {"type": "flag", "key": "ch6_cable", "value": True}])

nodes["ch6_pump"] = N(
    "The pump is dry, disconnected, and older than the building. Its plate reads 1973. The float switch has been tied up with wire so it can never run.\n\nSomeone wanted this level to flood, and someone else came down here often enough to untie it and tie it again.",
    "পাম্পটা শুকনো, বিচ্ছিন্ন, বাড়ির চেয়েও পুরোনো। প্লেটে ১৯৭৩। ফ্লোট সুইচ তার দিয়ে বাঁধা, যাতে কখনও চলে না।\n\nকেউ চেয়েছিল এই লেভেল ডুবে যাক, আর আরেকজন এতবার নেমেছে যে বাঁধা খুলে আবার বাঁধতে পেরেছে।",
    room="flooded_corridor",
    effects=[{"type": "evidence", "id": "pump_cycle_log"}])

# ---------------------------------------------------------------------------
# Generator room
# ---------------------------------------------------------------------------

nodes["ch6_generator_door"] = N(
    "The door at the far end is a fire door with a new mortice lock, and the key is in it. Beyond, a room with a generator the size of a car, and a smell of hot oil and old cigarettes.\n\nThe generator is running. Its exhaust goes into the wall.",
    "দূরের মাথার দরজাটা নতুন মর্টিস লকের ফায়ার ডোর, চাবিটা তাতেই। ওপারে গাড়ির সমান একটা জেনারেটর, গরম তেল আর পুরোনো সিগারেটের গন্ধ।\n\nজেনারেটর চলছে। এর এগজস্ট দেয়ালের ভেতরে যায়।",
    room="generator_room",
    effects=[{"type": "environment", "room": "generator_room", "key": "light", "value": 0.55},
             {"type": "flag", "key": "ch6_generator", "value": True}],
    choices=[
        C("Read the fuel log.", "ফুয়েল লগ পড়ো।", "ch6_fuel_log"),
        C("Look at the exhaust.", "এগজস্ট দেখো।", "ch6_exhaust"),
        C("Check the generator panel.", "জেনারেটরের প্যানেল দেখো।", "ch6_gen_panel"),
        C("Go through to the store.", "স্টোরে যাও।", "ch6_store_door"),
    ])

nodes["ch6_fuel_log"] = N(
    "The fuel log is a clipboard, and the entries run from 1973 to last Tuesday. The same hand has signed every delivery, and the signature is a caretaker's number, not a name: C-04.\n\nThe last line reads: DELIVERY REFUSED. UNIT RUNS WITHOUT FUEL. DO NOT REPORT.",
    "ফুয়েল লগ একটা ক্লিপবোর্ড, এন্ট্রি ১৯৭৩ থেকে গত মঙ্গলবার পর্যন্ত। প্রতিটা ডেলিভারিতে একই হাতের সই, সইটা নাম নয়, কেয়ারটেকার নম্বর: সি-০৪।\n\nশেষ লাইন: ডেলিভারি প্রত্যাখ্যাত। ইউনিট জ্বালানি ছাড়াই চলে। রিপোর্ট কোরো না।",
    room="generator_room",
    effects=[{"type": "evidence", "id": "fuel_log"},
             {"type": "flag", "key": "ch6_fuel", "value": True}])

nodes["ch6_exhaust"] = N(
    "The exhaust pipe enters the wall and does not come out anywhere in the building. You put your hand near the wall: warm, and breathing, very slightly, in time with the generator.\n\nBehind the wall, something shifts its weight.",
    "এগজস্ট পাইপ দেয়ালে ঢোকে, বাড়ির কোথাও বেরোয় না। দেয়ালের কাছে হাত রাখো: উষ্ণ, আর জেনারেটরের সঙ্গে মিলিয়ে খুব সামান্য শ্বাস নিচ্ছে।\n\nদেয়ালের পেছনে কিছু একটার ওজন এদিক-ওদিক হয়।",
    room="generator_room",
    sfx=["pipe_knock"],
    effects=[{"type": "psych", "amount": 9.0},
             {"type": "flag", "key": "ch6_exhaust", "value": True},
             {"type": "sanity", "amount": -2}])

nodes["ch6_gen_panel"] = N(
    "The panel has two ammeters. One reads the load you can account for. The second is labelled RETURN and reads the same number, backwards.\n\nA hand-written card is taped over the third dial: DO NOT SYNCHRONISE WITH THE HOUSE.",
    "প্যানেলে দুটো অ্যামিটার। একটায় তোমার হিসাবের লোড। দ্বিতীয়টার নাম RETURN, একই সংখ্যা উল্টো দিকে পড়ছে।\n\nতৃতীয় ডায়ালের ওপর টেপ করা কার্ড: বাড়ির সঙ্গে সিনক্রোনাইজ কোরো না।",
    room="generator_room",
    effects=[{"type": "evidence", "id": "return_meter"},
             {"type": "flag", "key": "ch6_return_meter", "value": True}])

# ---------------------------------------------------------------------------
# Underground store
# ---------------------------------------------------------------------------

nodes["ch6_store_door"] = N(
    "The store is shelved to the ceiling and dry, which is worse than the flood. Boxes of light fittings, conduit, and a stack of doors with the same number stencilled on them: 4A.\n\nThere are more doors here than the building has flats.",
    "স্টোর ছাদ পর্যন্ত তাক, শুকনো, যা বন্যার চেয়েও খারাপ। লাইট ফিটিং, কন্ডুইটের বাক্স, আর একই নম্বর স্টেনসিল করা দরজার স্তূপ: ৪এ।\n\nবাড়িতে ফ্ল্যাট যতগুলো, এখানে দরজা তার চেয়ে বেশি।",
    room="underground_store",
    effects=[{"type": "flag", "key": "ch6_store", "value": True}],
    choices=[
        C("Open the crates.", "ক্রেটগুলো খোলো।", "ch6_crates"),
        C("Look at the child's coat.", "শিশুর কোটটা দেখো।", "ch6_child_coat"),
        C("Read the delivery manifest.", "ডেলিভারি ম্যানিফেস্ট পড়ো।", "ch6_manifest"),
        C("Go on to the office.", "অফিসে যাও।", "ch6_office_door"),
    ])

nodes["ch6_crates"] = N(
    "The crates hold thirty-two identical brass numerals: 4A. Under them, a paper label in a housing officer's hand: SPARE PLATES — FOR REISSUE.\n\nEach numeral is worn at the screw holes, as if it has been taken off a door and put back many times.",
    "ক্রেটে বত্রিশটা একই রকম পিতলের সংখ্যা: ৪এ। তার নিচে হাউজিং অফিসারের হাতের কাগজের লেবেল: স্পেয়ার প্লেট — পুনরায় ইস্যুর জন্য।\n\nপ্রতিটা সংখ্যা স্ক্রুর জায়গায় ক্ষয়া, যেন বহুবার দরজা থেকে খুলে আবার লাগানো হয়েছে।",
    room="underground_store",
    effects=[{"type": "evidence", "id": "spare_plates"},
             {"type": "flag", "key": "ch6_plates", "value": True}])

nodes["ch6_child_coat"] = N(
    "A child's coat on a nail, red once, now the colour of weak tea. The label inside says R. H. and a height in centimetres. The pockets contain a bus ticket and a key small enough for a music box.\n\nThe coat is dry. Everything else down here is wet.",
    "পেরেকে একটা শিশুর কোট, একসময় লাল, এখন পাতলা চায়ের রঙ। ভেতরের লেবেলে আর. এইচ. আর সেন্টিমিটারে উচ্চতা। পকেটে বাসের টিকিট আর মিউজিক বক্সের মতো ছোট চাবি।\n\nকোটটা শুকনো। এখানে বাকি সব ভেজা।",
    room="underground_store",
    effects=[{"type": "evidence", "id": "child_coat"},
             {"type": "item", "id": "brass_key"},
             {"type": "flag", "key": "ch6_coat", "value": True},
             {"type": "sanity", "amount": -2}])

nodes["ch6_manifest"] = N(
    "The manifest lists materials for a residential block of four floors and a caretaker's flat. At the bottom, in pencil, a fifth line: ONE FURTHER FLOOR — SHELL ONLY — DO NOT SCHEDULE.\n\nThe delivery date is March 1973. The building opened in June 1974.",
    "ম্যানিফেস্টে চার তলা আর কেয়ারটেকারের ফ্ল্যাটের এক Residential ব্লকের মালামাল। নিচে পেনসিলে পঞ্চম লাইন: আরও এক তলা — শুধু শেল — শিডিউল কোরো না।\n\nডেলিভারির তারিখ মার্চ ১৯৭৩। বাড়ি খোলে জুন ১৯৭৪-এ।",
    room="underground_store",
    effects=[{"type": "evidence", "id": "missing_floor_manifest"},
             {"type": "flag", "key": "ch6_manifest", "value": True}])

# ---------------------------------------------------------------------------
# Maintenance office
# ---------------------------------------------------------------------------

nodes["ch6_office_door"] = N(
    "The maintenance office has a desk, a typewriter, a plan drawer, and a kettle that is warm. On the wall, a staff photograph with every face scratched out except one.\n\nThe chair is pulled out.",
    "মেইনটেন্যান্স অফিসে ডেস্ক, টাইপরাইটার, নকশার দেরাজ, আর উষ্ণ কেটলি। দেয়ালে স্টাফ ফটো, একটা ছাড়া সব মুখ ছুরি দিয়ে কাটা।\n\nচেয়ারটা টানা।",
    room="maintenance_office",
    effects=[{"type": "flag", "key": "ch6_office", "value": True}],
    choices=[
        C("Read the maintenance log.", "মেইনটেন্যান্স লগ পড়ো।", "ch6_maint_log"),
        C("Open the plan drawer.", "নকশার দেরাজ খোলো।", "ch6_plans"),
        C("Look at the staff photograph.", "স্টাফ ফটো দেখো।", "ch6_staff_photo"),
        C("Try the typewriter.", "টাইপরাইটার চালাও।", "ch6_typewriter"),
        C("Take the tunnel door.", "টানেলের দরজা নাও।", "ch6_tunnel_door"),
    ])

nodes["ch6_maint_log"] = N(
    "The log is a ledger of repairs, one line per visit, every visit signed C-04. In 1974 the entries stop for eleven months and resume in the same hand.\n\nThe last entry, dated three nights ago: PUMP RE-TIED. TENANT STILL AWAKE. DO NOT LET HER SIGN.",
    "লগটা মেরামতের খাতা, প্রতি ভিজিটে এক লাইন, প্রতিটা ভিজিটে সই সি-০৪। ১৯৭৪-এ এন্ট্রি এগারো মাস থামে, আবার একই হাতে শুরু হয়।\n\nশেষ এন্ট্রি, তিন রাত আগে: পাম্প আবার বাঁধা। ভাড়াটে এখনও জেগে। তাকে সই করতে দিও না।",
    room="maintenance_office",
    effects=[{"type": "evidence", "id": "maint_log"},
             {"type": "flag", "key": "ch6_maint_log", "value": True}])

nodes["ch6_plans"] = N(
    "Three sets of plans in the drawer. 1973: five floors and a caretaker's flat. 1974: four floors, no fifth, no basement level. 1993: four floors, and a stamp: AS BUILT.\n\nAll three are signed by the same surveyor. The 1973 set has a red line drawn through the fifth floor and the words NOT BUILT written beside it, and the ink is newer than the paper.",
    "দেরাজে তিন সেট নকশা। ১৯৭৩: পাঁচ তলা আর কেয়ারটেকারের ফ্ল্যাট। ১৯৭৪: চার তলা, পঞ্চম নেই, বেসমেন্ট লেভেল নেই। ১৯৯৩: চার তলা, সিল: তৈরি অনুযায়ী।\n\nতিনটাই একই সার্ভেয়ারের সই। ১৯৭৩-এর সেটে পঞ্চম তলায় লাল দাগ আর পাশে লেখা তৈরি হয়নি, কালি কাগজের চেয়ে নতুন।",
    room="maintenance_office",
    effects=[{"type": "evidence", "id": "three_plans"},
             {"type": "flag", "key": "ch6_plans", "value": True}])

nodes["ch6_staff_photo"] = N(
    "Nine staff in 1974, stood in front of the street door. Eight faces have been scratched away with a blade. The ninth is a woman in a caretaker's coat, and beside her, holding the edge of the coat, a child whose face has been folded under the frame.\n\nOn the back: AMIRA & RUKHI, SUMMER.",
    "১৯৭৪-এ নয়জন স্টাফ, রাস্তার দরজার সামনে দাঁড়ানো। আটটা মুখ ছুরিতে কাটা। নবমজন কেয়ারটেকারের কোটে এক নারী, তার পাশে কোটের কিনার ধরে একটা শিশু, যার মুখ ফ্রেমের নিচে ভাঁজ করা।\n\nপেছনে: আমিরা ও রুখি, গ্রীষ্ম।",
    room="maintenance_office",
    effects=[{"type": "evidence", "id": "amira_and_rukhi"},
             {"type": "flag", "key": "ch6_staff_photo", "value": True}])

nodes["ch6_typewriter"] = N(
    "The typewriter has paper in it and the ribbon is fresh. The page is a duty sheet, dated tomorrow, with the caretaker line left blank.\n\nYou touch a key. The carriage moves by itself and types a single letter: your initial.",
    "টাইপরাইটারে কাগজ লাগানো, রিবন নতুন। পাতাটা ডিউটি শিট, তারিখ কাল, কেয়ারটেকারের লাইন ফাঁকা।\n\nতুমি একটা কী ছোঁও। ক্যারেজ নিজে সরে গিয়ে একটা অক্ষর টাইপ করে: তোমার নামের প্রথম অক্ষর।",
    room="maintenance_office",
    sfx=["switch"],
    effects=[{"type": "evidence", "id": "tomorrow_duty_sheet"},
             {"type": "flag", "key": "ch6_typewriter", "value": True},
             {"type": "sanity", "amount": -3}])

# ---------------------------------------------------------------------------
# Sealed tunnel
# ---------------------------------------------------------------------------

nodes["ch6_tunnel_door"] = N(
    "The tunnel door is a pressure door, dogged from this side, with a keypad where the wheel should be. Beside it, a strip of tape: LEVEL B — VENT — 4 DIGITS, SERVICE ONLY.\n\nThe four digits are not written anywhere you have looked. They are, presumably, written somewhere you have.",
    "টানেলের দরজা একটা প্রেশার ডোর, এই দিক থেকে ডগ করা, চাকার জায়গায় কীপ্যাড। পাশে টেপ: লেভেল বি — ভেন্ট — ৪ সংখ্যা, শুধু সার্ভিস।\n\nচার সংখ্যা তুমি দেখা কোনো জায়গায় লেখা নেই। নিশ্চয়ই এমন জায়গায় আছে যেখানে তুমি দেখেছ।",
    room="sealed_tunnel",
    effects=[{"type": "flag", "key": "ch6_tunnel_door", "value": True}],
    choices=[
        C("Work the keypad.", "কীপ্যাডে কাজ করো।", "ch6_tunnel_panel"),
        C("Read the tunnel warning.", "টানেলের সতর্কতা পড়ো।", "ch6_tunnel_warning"),
        C("Put your ear to the door.", "দরজায় কান রাখো।", "ch6_tunnel_listen"),
        C("Go back to the office.", "অফিসে ফিরে যাও।", "ch6_office_door"),
    ])

nodes["ch6_tunnel_warning"] = N(
    "A stencilled notice, half rusted: VENT TUNNEL TO ADJOINING PLOT — 40m — NO ACCESS DURING OCCUPANCY.\n\nUnder it, in chalk, in a child's hand: RUKHI WENT THIS WAY.",
    "অর্ধেক মরচে ধরা স্টেনসিল নোটিশ: পাশের প্লটে ভেন্ট টানেল — ৪০মি — ভাড়াটে থাকাকালীন প্রবেশ নিষেধ।\n\nতার নিচে চকে, শিশুর হাতে: রুখি এই দিক দিয়ে গেছে।",
    room="sealed_tunnel",
    effects=[{"type": "evidence", "id": "vent_tunnel_notice"},
             {"type": "flag", "key": "ch6_tunnel_warning", "value": True}])

nodes["ch6_tunnel_listen"] = N(
    "Through the door: a long space, and in it, the sea. Not rain. Sea, at a distance, which is impossible in this city.\n\nThen a telephone rings, four times, and stops, and the tunnel is silent in a way that has a shape.",
    "দরজার ওপারে: লম্বা একটা ফাঁকা জায়গা, আর তার ভেতরে সমুদ্র। বৃষ্টি নয়। সমুদ্র, দূরে, এই শহরে যা অসম্ভব।\n\nতারপর একটা টেলিফোন চারবার বাজে, থামে, আর টানেল এমনভাবে চুপ হয় যার আকৃতি আছে।",
    room="sealed_tunnel",
    sfx=["phone_ping"],
    effects=[{"type": "psych", "amount": 10.0},
             {"type": "flag", "key": "ch6_sea", "value": True}])

nodes["ch6_tunnel_panel"] = N(
    "The keypad is live. Four digits, and a small speaker that breathes static when you touch it.\n\nOn the frame, someone has written the sequence in pencil and then rubbed it out. The graphite is still raised.",
    "কীপ্যাড সচল। চার সংখ্যা, আর ছোট স্পিকার ছোঁলেই স্ট্যাটিক শ্বাস নেয়।\n\nফ্রেমে কেউ পেনসিলে সিকোয়েন্স লিখে মুছে দিয়েছে। গ্রাফাইটের দাগ এখনও উঁচু।",
    room="sealed_tunnel",
    effects=[{"type": "flag", "key": "ch6_tunnel_panel", "value": True}])

# ---------------------------------------------------------------------------
# Reflections and the way back
# ---------------------------------------------------------------------------

nodes["ch6_drain"] = N(
    "The drain is clear and the water is going somewhere. You follow the flow with the torch and find it climbing the far wall in a thin sheet, against gravity, into a conduit marked RETURN.\n\nThe pump is not what keeps this level dry.",
    "ড্রেন পরিষ্কার, পানি কোথাও যাচ্ছে। টর্চ নিয়ে প্রবাহ অনুসরণ করলে দেখো এটা দূরের দেয়াল বেয়ে সরু পাতলা স্তরে, মাধ্যাকর্ষণের বিপরীতে, RETURN লেখা কন্ডুইটে উঠছে।\n\nএই লেভেল শুকনো রাখে পাম্প নয়।",
    room="flooded_corridor",
    effects=[{"type": "evidence", "id": "return_conduit"},
             {"type": "flag", "key": "ch6_return_conduit", "value": True},
             {"type": "sanity", "amount": -2}])

# ---------------------------------------------------------------------------
# The final hub
# ---------------------------------------------------------------------------

nodes["ch6_final"] = N(
    "You have the plate, the manifest, the log, the photograph, and the four digits. The tunnel door stands open on a corridor that smells of the sea and is not on any plan.\n\nBehind you, the pump starts again. The water in the corridor has begun, very slowly, to rise.",
    "তোমার কাছে প্লেট, ম্যানিফেস্ট, লগ, ফটো, আর চার সংখ্যা। টানেলের দরজা খোলা, করিডোর থেকে সমুদ্রের গন্ধ আসে, আর করিডোর কোনো নকশায় নেই।\n\nতোমার পেছনে পাম্প আবার চালু হয়। করিডোরের পানি খুব ধীরে বাড়তে শুরু করেছে।",
    room="sealed_tunnel", clock="05:20", checkpoint=True,
    effects=[{"type": "intensity", "amount": 6.0}],
    choices=[
        C("Seal the hatch and go up.", "হ্যাচ সিল করে উপরে যাও।", "ch6_choose_seal"),
        C("Walk the tunnel.", "টানেল দিয়ে হাঁটো।", "ch6_choose_tunnel",
          requires={"evidence_count": 8}, show_locked=True),
        C("Carry the records up to the lobby.", "রেকর্ড নিয়ে লবিতে ওঠো।", "ch6_choose_records",
          requires={"flag": "ch6_staff_photo"}, show_locked=True),
        C("Start the pump and let the level flood.", "পাম্প চালু করে লেভেলটা ডুবতে দাও।", "ch6_choose_flood"),
    ])

nodes["ch6_choose_seal"] = N(
    "You dog the tunnel door from this side, then the steel door, then the hatch. The water is at your ankles by the time you reach the ladder.\n\nOn the plant room floor, the toolbox is closed and the spare fuses have been counted. Somebody is keeping the inventory.",
    "টানেলের দরজা এই দিক থেকে ডগ করো, তারপর ইস্পাতের দরজা, তারপর হ্যাচ। মইয়ে পৌঁছানোর সময় পানি গোড়ালি ছুঁয়ে ফেলেছে।\n\nপ্ল্যান্ট রুমের মেঝেতে টুলবক্স বন্ধ, স্পেয়ার ফিউজ গোনা। কেউ ইনভেন্টরি রাখছে।",
    room="basement_plant_stair",
    choices=[C("Go up.", "উপরে যাও।", "ch6_ending_sealed"),
             C("Go back down.", "নিচে ফিরে যাও।", "ch6_final")])

nodes["ch6_choose_tunnel"] = N(
    "The tunnel runs straight for forty metres and then turns, and the turn is bricked up, and the brick is new. Someone has been maintaining a tunnel that goes nowhere.\n\nOn the brick, at chest height, a brass plate: 4A — TENANT — DO NOT KNOCK.",
    "টানেল সোজা চল্লিশ মিটার গিয়ে বাঁক নেয়, বাঁকটা ইটে বন্ধ, ইট নতুন। কেউ এমন টানেল রক্ষণাবেক্ষণ করছে যা কোথাও যায় না।\n\nইটে, বুকের উচ্চতায়, পিতলের প্লেট: ৪এ — ভাড়াটে — ঠকঠক কোরো না।",
    room="sealed_tunnel",
    effects=[{"type": "evidence", "id": "bricked_tunnel"},
             {"type": "flag", "key": "ch6_tunnel_end", "value": True},
             {"type": "sanity", "amount": -3}],
    choices=[C("Knock.", "ঠকঠক করো।", "ch6_ending_tunnel"),
             C("Turn back.", "ফিরে যাও।", "ch6_final")])

nodes["ch6_choose_records"] = N(
    "You put the plate, the log, the manifest and the photograph into the caretaker's bag, and you carry them up four flights to the lobby, where the desk lamp is on and the ledger is open at a page you have not written.\n\nThe morning is not here yet. The lobby clock says 05:31 and keeps saying it.",
    "প্লেট, লগ, ম্যানিফেস্ট আর ফটো কেয়ারটেকারের ব্যাগে ভরে চার তলা উপরে লবিতে নিয়ে যাও, যেখানে ডেস্কবাতি জ্বলছে আর খাতা এমন পাতায় খোলা যা তুমি লেখোনি।\n\nসকাল এখনও আসেনি। লবির ঘড়ি ০৫:৩১ বলে, আর বলতেই থাকে।",
    room="lobby",
    effects=[{"type": "flag", "key": "ch6_records_up", "value": True}],
    choices=[C("Open the ledger.", "খাতা খোলো।", "ch6_ending_records"),
             C("Go back down.", "নিচে ফিরে যাও।", "ch6_final")])

nodes["ch6_choose_flood"] = N(
    "You untie the float switch and let the pump run. The water starts to climb, unhurried, and the emergency strips go out one by one as it reaches them.\n\nOn the last lit wall, the waterline marks are all below the ceiling. There is room for one more.",
    "ফ্লোট সুইচ খুলে পাম্প চালাও। পানি তাড়াহুড়ো ছাড়া বাড়তে শুরু করে, আর ইমার্জেন্সি স্ট্রিপগুলো একে একে নিভে যায় যখন পানি পৌঁছায়।\n\nশেষ জ্বলন্ত দেয়ালে সব দাগ ছাদের নিচে। আরও একটা দাগের জায়গা আছে।",
    room="flooded_corridor",
    effects=[{"type": "environment", "room": "flooded_corridor", "key": "damp", "value": 1.0},
             {"type": "flag", "key": "ch6_flood_released", "value": True},
             {"type": "sanity", "amount": -4}],
    choices=[C("Climb out.", "বেরিয়ে ওঠো।", "ch6_ending_flood"),
             C("Stay and watch it fill.", "দাঁড়িয়ে ভরতে দেখো।", "ch6_final")])

# ---------------------------------------------------------------------------
# Endings
# ---------------------------------------------------------------------------

nodes["ch6_ending_sealed"] = {
    "type": "ending", "room": "basement_plant_stair",
    "text": {
        "en": "At six the morning caretaker finds you on the plant room floor with a torch in your hand and no memory of the last hour. He does not ask about the hatch.\n\nHe signs the sheet, and under DUTIES he writes: LEVEL B — SEALED. AGAIN.",
        "bn": "ছটায় সকালের কেয়ারটেকার তোমাকে প্ল্যান্ট রুমের মেঝেতে টর্চ হাতে পায়, শেষ এক ঘণ্টার কোনো স্মৃতি নেই। হ্যাচের কথা সে জিজ্ঞেস করে না।\n\nসে শিটে সই করে, আর ডিউটির নিচে লেখে: লেভেল বি — সিল করা। আবার।"},
    "effects": [{"type": "flag", "key": "ch6_outcome_sealed", "value": True}],
    "ending": {
        "id": "ch6_sealed", "unlocks": ["chapter_7"],
        "title": {"en": "Level B, Sealed", "bn": "লেভেল বি, সিলমোহর"},
        "epilogue": {
            "en": "You keep the shift. The building keeps the level. For a week the pump is quiet, and then the night log begins to list maintenance visits that you did not make, in your handwriting, signed C-04.",
            "bn": "তুমি শিফট রাখো। বাড়ি লেভেলটা রাখে। এক সপ্তাহ পাম্প চুপ থাকে, তারপর রাতের খাতায় এমন মেরামতের ভিজিট লেখা শুরু হয় যা তুমি করোনি, তোমার হাতে, সই সি-০৪।"},
    },
}

nodes["ch6_ending_tunnel"] = {
    "type": "ending", "room": "sealed_tunnel",
    "text": {
        "en": "You knock. The brick answers, once, from the other side, and then the tunnel is full of the sound of a flat being lived in: a chair, a tap, a child running.\n\nWhen you put your hand on the brick it is warm, and the plate under your palm says TENANT, and the pipe above your head begins to carry water towards the building.",
        "bn": "তুমি ঠকঠক করো। ইট একবার উত্তর দেয়, ওপার থেকে, তারপর টানেল ভরে যায় একটা ফ্ল্যাটে জীবনযাপনের শব্দে: চেয়ার, কল, শিশুর দৌড়।\n\nইটে হাত রাখলে উষ্ণ, তালুর নিচের প্লেটে লেখা ভাড়াটে, আর মাথার উপরের পাইপ বাড়ির দিকে পানি বহন শুরু করে।"},
    "effects": [{"type": "flag", "key": "ch6_outcome_tunnel", "value": True}],
    "ending": {
        "id": "ch6_tunnel", "unlocks": ["chapter_7"],
        "title": {"en": "The Bricked Turn", "bn": "ইটে বন্ধ বাঁক"},
        "epilogue": {
            "en": "You come back up at 05:58 with lime dust on your coat and the sea in your ears. The plans still say four floors. The tunnel still turns into brick. The knocking has not stopped, and you find that you can hear it from the lobby now, which means it is no longer only down there.",
            "bn": "০৫:৫৮-এ ওপরে ওঠো, কোটে চুনের ধুলো, কানে সমুদ্র। নকশায় এখনও চার তলা। টানেলের বাঁক এখনও ইট। ঠকঠক থামেনি, আর এখন লবি থেকেও শোনা যায়, মানে এটা আর শুধু নিচে নেই।"},
    },
}

nodes["ch6_ending_records"] = {
    "type": "ending", "room": "lobby",
    "text": {
        "en": "The ledger page is a duty sheet for a level that does not exist, and the caretaker line is not blank. It has your number on it, C-04, written in a hand that is not yours and not the morning man's.\n\nYou tear the page out. Under it, the next page is the same page.",
        "bn": "খাতার পাতাটা এমন লেভেলের ডিউটি শিট যা নেই, আর কেয়ারটেকারের লাইন ফাঁকা নয়। তাতে তোমার নম্বর, সি-০৪, এমন হাতে লেখা যা তোমার নয়, সকালের লোকটারও নয়।\n\nতুমি পাতা ছিঁড়ে ফেলো। তার নিচের পাতাও একই পাতা।"},
    "effects": [{"type": "flag", "key": "ch6_outcome_records", "value": True}],
    "ending": {
        "id": "ch6_records", "unlocks": ["chapter_7"],
        "title": {"en": "The Level That Is Not on the Plan", "bn": "যে লেভেল নকশায় নেই"},
        "epilogue": {
            "en": "You leave the bag of records on the housing office step at six and walk home in the rain. By Monday the office has no record of a request, and the caretaker's post is advertised again, and the advert says EXPERIENCE PREFERRED, WHICH MEANS YOU.",
            "bn": "ছটায় রেকর্ডের ব্যাগ হাউজিং অফিসের সিঁড়িতে রেখে বৃষ্টিতে বাড়ি হাঁটো। সোমবারের মধ্যে অফিসে কোনো আবেদনের রেকর্ড নেই, কেয়ারটেকারের পদ আবার বিজ্ঞাপিত, আর বিজ্ঞাপনে লেখা অভিজ্ঞতা কাঙ্ক্ষিত, মানে তুমি।"},
    },
}

nodes["ch6_ending_flood"] = {
    "type": "ending", "room": "flooded_corridor",
    "text": {
        "en": "The water takes the corridor to the ceiling in nineteen minutes. You watch from the stair with the door open, and the last thing to go under is the junction box, still humming.\n\nAt six, the plant room floor is dry. The hatch is gone, tiled over, and the mat is fixed down with four screws.",
        "bn": "পানি উনিশ মিনিটে করিডোর ছাদ পর্যন্ত নেয়। দরজা খোলা রেখে সিঁড়ি থেকে দেখো, শেষে ডোবে জাংশন বাক্স, তখনও গুনগুন করছে।\n\nছটায় প্ল্যান্ট রুমের মেঝে শুকনো। হ্যাচ নেই, টাইলস করা, ম্যাট চার স্ক্রুতে আটকানো।"},
    "effects": [{"type": "flag", "key": "ch6_outcome_flood", "value": True}],
    "ending": {
        "id": "ch6_flood", "unlocks": ["chapter_7"],
        "title": {"en": "Nineteen Minutes", "bn": "উনিশ মিনিট"},
        "epilogue": {
            "en": "Nobody asks about the level. The building stops making pump noises at night, and the residents sleep better, and you are given a commendation for diligence in a letter signed by a housing officer whose name you cannot read no matter how many times you look.",
            "bn": "কেউ লেভেলের কথা জিজ্ঞেস করে না। বাড়ি রাতে পাম্পের শব্দ করা বন্ধ করে, ভাড়াটেরা ভালো ঘুমায়, আর তোমাকে পরিশ্রমের প্রশংসাপত্র দেওয়া হয় এমন হাউজিং অফিসারের সইয়ে, যার নাম যতবার দেখো ততবার পড়তে পারো না।"},
    },
}
