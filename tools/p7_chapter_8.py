"""Narrative content for Chapter 8 — The Building Is Alive (Phase 7)."""

CHAPTER = {
    "chapter": "chapter_8",
    "title": "The Building Is Alive",
    "start": "ch8_arrive_default",
    "start_room": "endless_corridor",
    "clock": "06:00",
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
# Entry routes
# ---------------------------------------------------------------------------

nodes["ch8_arrive_exposed"] = N(
    "06:00. The street door will not open. Not locked: the handle turns, the latch moves, and the door stays exactly where it is, like a page you are not allowed to turn.\n\nThe corridor behind you has one more door than it had when you came in.",
    "০৬:০০। রাস্তার দরজা খোলে না। তালাবন্ধ নয়: হাতল ঘোরে, ছিটকিনি সরে, দরজা ঠিক জায়গাতেই থাকে, এমন পাতার মতো যা উল্টাতে দেবে না।\n\nতোমার পেছনের করিডোরে ঢোকার সময়ের চেয়ে একটা দরজা বেশি।",
    room="endless_corridor", clock="06:00", checkpoint=True,
    effects=[{"type": "flag", "key": "ch8_entered", "value": True},
             {"type": "entity_stage", "stage": 5},
             {"type": "intensity", "amount": 10.0}],
    next="ch8_corridor_intro")

nodes["ch8_arrive_wrong"] = N(
    "06:00. You come up from the third floor with a name in your mouth that does not belong to anyone. The lobby has two exits and both of them lead back into the lobby.\n\nThe clock above the desk is at 06:00 and has been at 06:00 for some time.",
    "০৬:০০। তৃতীয় তলা থেকে এমন নাম মুখে নিয়ে ওঠো যা কারও নয়। লবিতে দুটো বেরোনোর পথ, দুটোই আবার লবিতে ফেরে।\n\nডেস্কের ওপরের ঘড়ি ০৬:০০-এ, কিছুক্ষণ ধরে ০৬:০০-এ।",
    room="endless_corridor", clock="06:00", checkpoint=True,
    effects=[{"type": "flag", "key": "ch8_entered", "value": True},
             {"type": "entity_stage", "stage": 5}],
    next="ch8_corridor_intro")

nodes["ch8_arrive_silent"] = N(
    "06:00. You signed the sheet and went home and came back at eleven the next night, and the building has been waiting in the same hour ever since.\n\nEvery clock in the lobby says 06:00. The rain outside has not moved.",
    "০৬:০০। শিটে সই করে বাড়ি গিয়েছিলে, পরের রাত এগারোটায় ফিরে এসেছ, আর বাড়ি তখন থেকে একই ঘণ্টায় অপেক্ষা করছে।\n\nলবির প্রতিটা ঘড়ি ০৬:০০ বলে। বাইরের বৃষ্টি नড়েনি।",
    room="endless_corridor", clock="06:00", checkpoint=True,
    effects=[{"type": "flag", "key": "ch8_entered", "value": True},
             {"type": "entity_stage", "stage": 4}],
    next="ch8_corridor_intro")

nodes["ch8_arrive_ward"] = N(
    "06:00. The four residents left through the street door and the street door has not closed since, and behind it is the same corridor.\n\nYou have walked the building for an hour. The lift has passed you four times and every time it was empty and every time it was going down.",
    "০৬:০০। চারজন ভাড়াটে রাস্তার দরজা দিয়ে বেরিয়ে গেছে, দরজা তখন থেকে বন্ধ হয়নি, আর তার পেছনে একই করিডোর।\n\nএক ঘণ্টা বাড়ি হেঁটেছ। লিফট চারবার তোমাকে পাশ কাটিয়েছে, প্রতিবার খালি, প্রতিবার নিচে যাচ্ছিল।",
    room="endless_corridor", clock="06:00", checkpoint=True,
    effects=[{"type": "flag", "key": "ch8_entered", "value": True},
             {"type": "psych", "amount": 8.0}],
    next="ch8_corridor_intro")

nodes["ch8_arrive_default"] = N(
    "06:00. The shift should be over. The morning caretaker should be at the desk. The corridor should end at the lobby, and it does, and then it continues.\n\nThe clock at the far end says 06:00. So does the one behind you.",
    "০৬:০০। শিফট শেষ হওয়ার কথা। সকালের কেয়ারটেকারের ডেস্কে থাকার কথা। করিডোর লবিতে শেষ হওয়ার কথা, হয়ও, তারপর চলতে থাকে।\n\nদূরের ঘড়ি ০৬:০০ বলে। পেছনেরটাও।",
    room="endless_corridor", clock="06:00", checkpoint=True,
    effects=[{"type": "flag", "key": "ch8_entered", "value": True}],
    next="ch8_corridor_intro")

# ---------------------------------------------------------------------------
# Endless corridor
# ---------------------------------------------------------------------------

nodes["ch8_corridor_intro"] = N(
    "The ground-floor corridor has seven doors. You have counted them a hundred times on a hundred nights. Tonight it has eleven, and the numbers on them are the numbers from the third floor, and the eleventh has your flat's number on it.\n\nThe corridor is also longer than the building.",
    "নিচতলার করিডোরে সাতটা দরজা। শত রাতে শতবার গুনেছ। আজ রাতে এগারোটা, আর তাদের নম্বর তৃতীয় তলার নম্বর, আর এগারোতমটায় তোমার ফ্ল্যাটের নম্বর।\n\nকরিডোরটা বাড়ির চেয়েও লম্বা।",
    room="endless_corridor",
    choices=[
        C("Walk to the end and count again.", "শেষ পর্যন্ত হেঁটে আবার গোনো।", "ch8_count"),
        C("Look at the clock.", "ঘড়িটা দেখো।", "ch8_clock"),
        C("Try the eleventh door.", "এগারোতম দরজাটা চেষ্টা করো।", "ch8_eleventh_door"),
        C("Open the riser cupboard.", "রাইজার ক্যাবিনেট খোলো।", "ch8_riser"),
        C("Take the stair down.", "সিঁড়ি দিয়ে নিচে যাও।", "ch8_stair_intro"),
    ])

nodes["ch8_count"] = N(
    "You walk the corridor and count eleven. You turn round and walk back and count nine. You walk it again and count thirteen, and one of the doors is a cupboard, and one is the door of the flat you grew up in, and one is not a door at all but a rectangle of paint.\n\nNone of the doors is warm except the painted one.",
    "করিডোর হেঁটে এগারো গোনো। ঘুরে ফিরে এসে নয় গোনো। আবার হাঁটলে তেরো, একটা দরজা আলমারি, একটা সেই ফ্ল্যাটের দরজা যেখানে বড় হয়েছ, একটা দরজা নয়, রঙের আয়তক্ষেত্র।\n\nরঙেরটার পাশে কোনো দরজা উষ্ণ নয়।",
    room="endless_corridor",
    effects=[{"type": "evidence", "id": "eleven_doors"},
             {"type": "flag", "key": "ch8_counted", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch8_clock"] = N(
    "Up close, the clock has no hands. Behind the glass there is a small brass plate screwed to the back: THIS CLOCK IS SET AT THE HOUR THE BUILDING STOPPED.\n\nUnder it, in pencil: 1974 — 06:00 — FIRST MORNING.",
    "কাছে গিয়ে দেখো ঘড়ির কাঁটা নেই। কাচের পেছনে পিছনে স্ক্রু করা ছোট পিতলের প্লেট: এই ঘড়ি সেই ঘণ্টায় সেট যা বাড়ি থেমে গিয়েছিল।\n\nতার নিচে পেনসিলে: ১৯৭৪ — ০৬:০০ — প্রথম সকাল।",
    room="endless_corridor",
    effects=[{"type": "evidence", "id": "stopped_clock"},
             {"type": "flag", "key": "ch8_clock", "value": True}])

nodes["ch8_eleventh_door"] = N(
    "The eleventh door opens into your own flat: the same coat hook, the same kettle, the same view of the light well. It is clean. It is the flat as you left it this morning, before the shift, before any of it.\n\nOn the table there is a cup of tea, still hot, and a note in your handwriting: DO NOT GO DOWN.",
    "এগারোতম দরজা তোমার নিজের ফ্ল্যাটে খোলে: একই কোটের হুক, একই কেটলি, আলোক কূপের একই দৃশ্য। পরিষ্কার। আজ সকালে শিফটের আগে যেমন রেখে গেছ তেমন।\n\nটেবিলে চা, এখনও গরম, আর তোমার হাতে লেখা নোট: নিচে যেয়ো না।",
    room="inverted_apartment",
    effects=[{"type": "flag", "key": "ch8_own_flat", "value": True},
             {"type": "psych", "amount": 10.0},
             {"type": "sanity", "amount": -2}],
    choices=[
        C("Read the note again.", "নোটটা আবার পড়ো।", "ch8_note"),
        C("Look into the bathroom mirror.", "বাথরুমের আয়নায় তাকাও।", "ch8_inverted_mirror"),
        C("Leave and close the door.", "বেরিয়ে দরজা বন্ধ করো।", "ch8_corridor_intro"),
    ])

nodes["ch8_note"] = N(
    "The note is in your hand and the ink is not dry, and under DO NOT GO DOWN there is a second line that was not there when you read it: THE WAY OUT IS THE WAY THE WATER GOES.\n\nYou have seen that direction before. It was climbing a wall.",
    "নোটটা তোমার হাতে, কালি শুকনো নয়, আর নিচে যেয়ো না-র নিচে দ্বিতীয় লাইন যা আগে ছিল না: বেরোনোর পথ সেই পথে যা পানি নেয়।\n\nদিকটা আগে দেখেছ। সেটা দেয়াল বেয়ে উঠছিল।",
    room="inverted_apartment",
    effects=[{"type": "evidence", "id": "own_note"},
             {"type": "flag", "key": "ch8_note", "value": True}])

nodes["ch8_inverted_mirror"] = N(
    "The bathroom mirror is where it should be. Everything in it is upside down: the ceiling is the floor, the bath hangs above you, and a woman stands on the ceiling looking down at you with her hair falling upwards.\n\nShe is wearing your coat.",
    "বাথরুমের আয়না যেখানে থাকার কথা সেখানেই। তাতে সব উল্টো: ছাদ মেঝে, বাথটাব তোমার ওপরে ঝুলছে, আর এক নারী ছাদে দাঁড়িয়ে নিচে তোমার দিকে তাকিয়ে, তার চুল ওপরে উঠছে।\n\nতার গায়ে তোমার কোট।",
    room="inverted_apartment",
    effects=[{"type": "evidence", "id": "inverted_reflection"},
             {"type": "flag", "key": "ch8_inverted", "value": True},
             {"type": "psych", "amount": 14.0},
             {"type": "sanity", "amount": -4}])

nodes["ch8_riser"] = N(
    "The riser cupboard contains the building's services in miniature: a water main, a gas run capped in 1974, and a telephone junction with one cable still connected and labelled B-LEVEL.\n\nYou put your hand on the cable and it rings, once, against your palm.",
    "রাইজার ক্যাবিনেটে বাড়ির সেবা ছোট আকারে: পানির মেইন, ১৯৭৪-এ বন্ধ গ্যাস লাইন, আর টেলিফোনের জাংশন, একটা তার এখনও লাগানো, লেবেল বি-লেভেল।\n\nতারায় হাত রাখলে তারটা একবার বাজে, তালুর বিরুদ্ধে।",
    room="endless_corridor",
    sfx=["phone_ping"],
    effects=[{"type": "evidence", "id": "b_level_cable"},
             {"type": "flag", "key": "ch8_cable", "value": True}])

# ---------------------------------------------------------------------------
# Repeating stair
# ---------------------------------------------------------------------------

nodes["ch8_stair_intro"] = N(
    "The stairwell goes down four flights to the ground floor. You go down four flights and arrive at the ground floor, and the ground floor stair door opens onto the fourth-floor landing.\n\nThe landing is identical. The lift indicator above it says 4, then 3, then 4.",
    "সিঁড়িঘর চার তলা নিচে নিচতলায় যায়। তুমি চার তলা নামো, নিচতলায় পৌঁছাও, আর নিচতলার সিঁড়ির দরজা চতুর্থ তলার ল্যান্ডিংয়ে খোলে।\n\nল্যান্ডিং হুবহু। ওপরের লিফট ইন্ডিকেটরে ৪, তারপর ৩, তারপর ৪।",
    room="repeating_stair",
    choices=[
        C("Go down again.", "আবার নিচে যাও।", "ch8_stair_loop"),
        C("Look at the window on the landing.", "ল্যান্ডিংয়ের জানালা দেখো।", "ch8_stair_window"),
        C("Open the landing door properly.", "ল্যান্ডিংয়ের দরজা ঠিকভাবে খোলো।", "ch8_landing_door"),
        C("Back to the corridor.", "করিডোরে ফিরে যাও।", "ch8_corridor_intro"),
    ])

nodes["ch8_stair_loop"] = N(
    "You go down again, counting floors. Four. Three. Two. One. Ground. You open the door and the landing is the fourth floor, and the lift indicator says 4, and the rain outside the window is falling upwards.\n\nOn the fourth attempt, the stairwell has a fifth flight going down, and the fifth flight smells of wet lime.",
    "আবার নামো, তলা গুনে। চার। তিন। দুই। এক। নিচতলা। দরজা খুললে ল্যান্ডিং চতুর্থ তলা, ইন্ডিকেটরে ৪, জানালার বাইরে বৃষ্টি ওপরে পড়ছে।\n\nচতুর্থবারে সিঁড়িঘরে নিচের দিকে পঞ্চম ফ্লাইট, তার গন্ধে ভেজা চুন।",
    room="repeating_stair",
    effects=[{"type": "evidence", "id": "stair_loop"},
             {"type": "flag", "key": "ch8_stair_loop", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch8_stair_window"] = N(
    "The landing window looks onto the light well, and the light well is full of the building's other side: the same windows, the same landings, the same figure standing at each one, all of them facing in, all of them you.\n\nOne of them is not standing. One of them is climbing.",
    "ল্যান্ডিংয়ের জানালা আলোক কূপে খোলে, আর কূপ ভরা বাড়ির অন্যপাশে: একই জানালা, একই ল্যান্ডিং, প্রতিটায় একই মূর্তি, সবাই ভেতরের দিকে মুখ করে, সবাই তুমি।\n\nএকজন দাঁড়িয়ে নেই। একজন উঠছে।",
    room="repeating_stair",
    effects=[{"type": "entity_appear", "room": "repeating_stair", "node": "ch8_sighting_stair"},
             {"type": "flag", "key": "ch8_stair_window", "value": True}])

nodes["ch8_sighting_stair"] = N(
    "The climber reaches your landing and puts a hand on the outside of the glass. Their face is your face, tired past tiredness.\n\nThey mouth a word through the glass. It is not a warning. It looks like \\\"again\\\".",
    "উঠন্তজন তোমার ল্যান্ডিংয়ে পৌঁছে কাচের বাইরে হাত রাখে। তার মুখ তোমার মুখ, ক্লান্তির পরেও ক্লান্ত।\n\nসে কাচের ওপার দিয়ে একটা শব্দ করে। সতর্কতা নয়। মনে হয় \\\"আবার\\\"।",
    room="repeating_stair",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch8_saw_climber", "value": True},
             {"type": "sanity", "amount": -4}])

nodes["ch8_landing_door"] = N(
    "The landing door is the fire door from Level B, with the same brass plate and the same upside-down screws. Below it, chalk, in a child's hand: RUKHI WENT THIS WAY — and then, newer, in an adult's: SO DID EVERYONE ELSE.",
    "ল্যান্ডিংয়ের দরজা লেভেল বি-র ফায়ার ডোর, একই পিতলের প্লেট, একই উল্টো স্ক্রু। নিচে চকে শিশুর হাতে: রুখি এই দিক দিয়ে গেছে — তারপর, নতুন, প্রাপ্তবয়স্কের হাতে: সবাই গেছে।",
    room="repeating_stair",
    effects=[{"type": "evidence", "id": "everyone_went"},
             {"type": "flag", "key": "ch8_chalk", "value": True}])

# ---------------------------------------------------------------------------
# Distorted security office
# ---------------------------------------------------------------------------

nodes["ch8_office"] = N(
    "The security office is where it should be, and wrong. The monitors are on the ceiling. The chair is bolted to the wall at the height of a chair. The camera feeds show six rooms, and one of them is this office, filmed from behind you.\n\nOn the desk, the log is open at tonight, and every entry is in your hand, including the ones you have not made yet.",
    "সিকিউরিটি অফিস যেখানে থাকার কথা সেখানেই, আর ভুল। মনিটর ছাদে। চেয়ার দেয়ালে বোল্ট করা, চেয়ারের উচ্চতায়। ক্যামেরা ফিডে ছয়টা ঘর, একটা এই অফিস, তোমার পেছন থেকে তোলা।\n\nডেস্কে লগ আজ রাতে খোলা, প্রতিটা এন্ট্রি তোমার হাতে, যেগুলো এখনও করোনি সেগুলোসহ।",
    room="distorted_office",
    choices=[
        C("Read the log ahead.", "লগ আগে পড়ো।", "ch8_log_ahead"),
        C("Watch the feed of this office.", "এই অফিসের ফিড দেখো।", "ch8_feed"),
        C("Straighten the chair.", "চেয়ারটা সোজা করো।", "ch8_chair"),
        C("Leave through the door.", "দরজা দিয়ে বেরিয়ে যাও।", "ch8_false_exit_door"),
    ])

nodes["ch8_log_ahead"] = N(
    "05:58 — CHECKED THIRD FLOOR. 06:00 — STREET DOOR WILL NOT OPEN. 06:04 — FOUND THE CORE. 06:09 — SIGNED. 06:10 — SIGNED AGAIN.\n\nThe last two lines are in a different hand. Both of them are yours.",
    "০৫:৫৮ — তৃতীয় তলা দেখা হয়েছে। ০৬:০০ — রাস্তার দরজা খোলে না। ০৬:০৪ — কোর পাওয়া গেছে। ০৬:০৯ — সই। ০৬:১০ — আবার সই।\n\nশেষ দুই লাইন আলাদা হাতে। দুটোই তোমার।",
    room="distorted_office",
    effects=[{"type": "evidence", "id": "log_ahead"},
             {"type": "flag", "key": "ch8_log_ahead", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch8_feed"] = N(
    "The feed of the office shows you reading the log, and then shows you standing up and walking to a door that is not in this room, and opening it, and going through.\n\nIn the room, you have not moved. The you in the feed turns and looks at the camera, and the camera is behind you, and there is nothing behind you.",
    "অফিসের ফিডে তুমি লগ পড়ছ, তারপর উঠে এমন দরজার দিকে যাচ্ছ যা এই ঘরে নেই, খুলছ, ঢুকছ।\n\nঘরে তুমি নড়োনি। ফিডের তুমি ঘুরে ক্যামেরার দিকে তাকায়, আর ক্যামেরা তোমার পেছনে, আর তোমার পেছনে কিছু নেই।",
    room="distorted_office",
    effects=[{"type": "evidence", "id": "feed_of_you"},
             {"type": "flag", "key": "ch8_feed", "value": True},
             {"type": "psych", "amount": 12.0}])

nodes["ch8_chair"] = N(
    "You lift the chair down from the wall. It is heavier than a chair, and when you set it on the floor it leaves an outline on the wall in the shape of a door.\n\nThe outline is warm.",
    "চেয়ারটা দেয়াল থেকে নামাও। চেয়ারের চেয়ে ভারী, আর মেঝেতে রাখলে দেয়ালে দরজার আকৃতির একটা ছাপ পড়ে।\n\nছাপটা উষ্ণ।",
    room="distorted_office",
    effects=[{"type": "evidence", "id": "chair_outline"},
             {"type": "flag", "key": "ch8_chair", "value": True}])

# ---------------------------------------------------------------------------
# False exit
# ---------------------------------------------------------------------------

nodes["ch8_false_exit_door"] = N(
    "The office door opens onto a fire exit that is not on the plan, with a green sign and a push bar and a cold draught coming from under it. Beyond it: the street door, the rain, and a taxi waiting with its light on.\n\nThe taxi has been waiting long enough for the driver to have fallen asleep.",
    "অফিসের দরজা এমন ফায়ার এগজিটে খোলে যা নকশায় নেই, সবুজ সাইন, পুশ বার, নিচ দিয়ে ঠান্ডা বাতাস। তার ওপারে: রাস্তার দরজা, বৃষ্টি, আর লাইট জ্বালিয়ে অপেক্ষা করা ট্যাক্সি।\n\nট্যাক্সি এতক্ষণ অপেক্ষা করেছে যে ড্রাইভার ঘুমিয়ে পড়েছে।",
    room="false_exit",
    effects=[{"type": "flag", "key": "ch8_false_exit", "value": True}],
    choices=[
        C("Push the bar.", "পুশ বার চাপো।", "ch8_push_bar"),
        C("Read the green sign.", "সবুজ সাইন পড়ো।", "ch8_exit_sign"),
        C("Look at the taxi driver.", "ট্যাক্সি ড্রাইভারকে দেখো।", "ch8_taxi"),
        C("Go back inside.", "ভেতরে ফিরে যাও।", "ch8_office"),
    ])

nodes["ch8_exit_sign"] = N(
    "The sign says FIRE EXIT — KEEP CLEAR, and under it, in the small print, an address. The address is this building. The building number is 4A.\n\nAbove the sign, the wall has been painted and repainted so many times that the layers stand out like rings on a cut tree.",
    "সাইনে লেখা ফায়ার এগজিট — খোলা রাখো, তার নিচে ছোট অক্ষরে ঠিকানা। ঠিকানা এই বাড়ি। বাড়ির নম্বর ৪এ।\n\nসাইনের ওপরে দেয়াল এতবার রঙ করা যে স্তরগুলো কাটা গাছের রিংয়ের মতো বেরিয়ে আছে।",
    room="false_exit",
    effects=[{"type": "evidence", "id": "exit_sign_address"},
             {"type": "flag", "key": "ch8_sign", "value": True}])

nodes["ch8_taxi"] = N(
    "The driver is asleep with his hands on the wheel and the meter running. The meter reads a fare in old money, and the destination card in the window says 3 ¾.\n\nOn the back seat there is a child's coat, folded.",
    "ড্রাইভার হাতল ধরে ঘুমিয়ে, মিটার চলছে। মিটারে পুরোনো মুদ্রায় ভাড়া, জানালার গন্তব্যের কার্ডে ৩ ¾।\n\nপেছনের সিটে ভাঁজ করা শিশুর কোট।",
    room="false_exit",
    effects=[{"type": "evidence", "id": "taxi_fare"},
             {"type": "flag", "key": "ch8_taxi", "value": True},
             {"type": "sanity", "amount": -2}])

nodes["ch8_push_bar"] = N(
    "The bar gives, the door opens, and you are in the lobby. Not the street. The lobby, with the clock at 06:00 and the desk lamp on and the ledger open at a page you have already signed.\n\nThe fire exit closes behind you and becomes a wall.",
    "বার নরম হয়, দরজা খোলে, তুমি লবিতে। রাস্তায় নয়। লবিতে, ঘড়ি ০৬:০০, ডেস্কবাতি জ্বলছে, খাতা এমন পাতায় খোলা যা তুমি আগেই সই করেছ।\n\nফায়ার এগজিট তোমার পেছনে বন্ধ হয়ে দেয়াল হয়ে যায়।",
    room="lobby",
    effects=[{"type": "evidence", "id": "false_exit"},
             {"type": "flag", "key": "ch8_false_loop", "value": True},
             {"type": "sanity", "amount": -3}],
    choices=[
        C("Read the ledger page.", "খাতার পাতাটা পড়ো।", "ch8_lobby_ledger"),
        C("Go down to the plant room.", "প্ল্যান্ট রুমে নিচে যাও।", "ch8_core_gate"),
    ])

nodes["ch8_lobby_ledger"] = N(
    "The page is your signature, forty-one times, in forty-one slight variations, each one dated a different year and the same night. The last line is fresh, and the pen is lying across it, and the pen is warm.\n\nUnder the forty-one signatures, a sentence in Amira's hand: THE BUILDING DOES NOT WANT A CARETAKER. IT WANTS A WITNESS.",
    "পাতায় তোমার সই, একচল্লিশবার, একচল্লিশটা সামান্য ভিন্নতায়, প্রতিটার তারিখ আলাদা বছর, রাত একই। শেষ লাইন সদ্য, তার ওপর কলম শোয়া, কলম উষ্ণ।\n\nএকচল্লিশটা সইয়ের নিচে আমিরার হাতে একটা বাক্য: বাড়ি কেয়ারটেকার চায় না। সাক্ষী চায়।",
    room="lobby",
    effects=[{"type": "evidence", "id": "witness_line"},
             {"type": "flag", "key": "ch8_witness_line", "value": True}])

# ---------------------------------------------------------------------------
# The core
# ---------------------------------------------------------------------------

nodes["ch8_core_gate"] = N(
    "The plant room hatch is welded shut from underneath, and the weld is still warm, and there is a new way down: a stair where the fuse box used to be, going into the floor at the angle of a service stair that was never built.\n\nAt the bottom, a room with no corners.",
    "প্ল্যান্ট রুমের হ্যাচ নিচ থেকে ঝালাই করা, ঝাল এখনও উষ্ণ, আর নামার নতুন পথ: ফিউজ বাক্সের জায়গায় সিঁড়ি, মেঝেতে ঢুকে যাচ্ছে এমন কোণে যা কখনও তৈরি হয়নি এমন সার্ভিস সিঁড়ির মতো।\n\nনিচে, কোনো কোণ নেই এমন একটা ঘর।",
    room="anomaly_chamber",
    effects=[{"type": "flag", "key": "ch8_core", "value": True},
             {"type": "environment", "room": "anomaly_chamber", "key": "light", "value": 0.25},
             {"type": "intensity", "amount": 10.0}])

nodes["ch8_chamber"] = N(
    "The chamber is round and older than the building: brick, then concrete, then a ring of brass set into the floor with the same four digits as the tunnel keypad. In the centre, a column of cold air, and in the air, the sound of a flat being lived in.\n\nAround the ring, forty-one caretaker numbers have been scratched into the brass, and one of them is still bright.",
    "চেম্বার গোল আর বাড়ির চেয়েও পুরোনো: ইট, তারপর কংক্রিট, তারপর মেঝেতে পিতলের রিং, টানেলের কীপ্যাডের মতো একই চার সংখ্যা। মাঝখানে ঠান্ডা বাতাসের স্তম্ভ, বাতাসে একটা ফ্ল্যাটে জীবনযাপনের শব্দ।\n\nরিংয়ের চারপাশে পিতলে একচল্লিশটা কেয়ারটেকার নম্বর খোদাই, একটা এখনও উজ্জ্বল।",
    room="anomaly_chamber", clock="06:04", checkpoint=True,
    choices=[
        C("Read the ring.", "রিংটা পড়ো।", "ch8_ring"),
        C("Listen to the flat.", "ফ্ল্যাটের শব্দ শোনো।", "ch8_listen_flat"),
        C("Touch the cold column.", "ঠান্ডা স্তম্ভ ছোঁও।", "ch8_touch_column"),
        C("Work the brass ring.", "পিতলের রিং নিয়ে কাজ করো।", "ch8_ring_panel"),
        C("Leave the chamber.", "চেম্বার থেকে বেরিয়ে যাও।", "ch8_final"),
    ])

nodes["ch8_ring"] = N(
    "Forty-one numbers, C-01 to C-41. C-04 appears eleven times, each one struck through and re-stamped. The bright one is C-41, and it is yours, and beside it, freshly scratched: WITNESS.\n\nThere is space for a forty-second.",
    "একচল্লিশটা নম্বর, সি-০১ থেকে সি-৪১। সি-০৪ এগারোবার, প্রতিটা কেটে আবার স্ট্যাম্প করা। উজ্জ্বলটা সি-৪১, তোমার, আর পাশে সদ্য খোদাই: সাক্ষী।\n\nবিয়াল্লিশের জায়গা আছে।",
    room="anomaly_chamber",
    effects=[{"type": "evidence", "id": "caretaker_ring"},
             {"type": "flag", "key": "ch8_ring", "value": True}])

nodes["ch8_listen_flat"] = N(
    "The flat in the air is 4A in 1974: a kettle, a radio, a child being called in for tea, a woman saying wait, wait, I am coming.\n\nUnder it, very quietly, the same sounds from tonight: your kettle, your radio, someone calling a name that is almost yours.",
    "বাতাসের ফ্ল্যাট ১৯৭৪ সালের ৪এ: কেটলি, রেডিও, চা-এ ডাকা শিশু, নারীর গলা বলছে অপেক্ষা করো, অপেক্ষা করো, আসছি।\n\nতার নিচে, খুব চুপে, আজ রাতের একই শব্দ: তোমার কেটলি, তোমার রেডিও, কেউ প্রায়-তোমার নাম ধরে ডাকছে।",
    room="anomaly_chamber",
    effects=[{"type": "evidence", "id": "core_sounds"},
             {"type": "flag", "key": "ch8_core_sounds", "value": True},
             {"type": "psych", "amount": 12.0}])

nodes["ch8_touch_column"] = N(
    "The column is not cold. It is the temperature of a room someone has just left. Your hand goes in to the wrist and the flat in the air gets louder, and someone on the other side takes hold of your fingers and holds them, patiently, the way you hold a hand at a bedside.\n\nWhen you pull back, there is chalk on your palm.",
    "স্তম্ভ ঠান্ডা নয়। এমন ঘরের উষ্ণতা যা কেউ সদ্য ছেড়েছে। হাত কব্জি পর্যন্ত ঢোকে, বাতাসের ফ্ল্যাট জোরে হয়, আর ওপারের কেউ তোমার আঙুল ধরে রাখে, ধৈর্যে, শয্যাপাশে হাত ধরার মতো।\n\nহাত টানলে তালুতে চক।",
    room="anomaly_chamber",
    effects=[{"type": "flag", "key": "ch8_touched", "value": True},
             {"type": "entity_appear", "room": "anomaly_chamber", "node": "ch8_core_figure"},
             {"type": "sanity", "amount": -4}])

nodes["ch8_core_figure"] = N(
    "She steps out of the air the way a person steps out of a doorway: Amira, or the thing that has been wearing her since the turn was bricked, and behind her, small, a girl holding a fuse.\n\n\\\"You are the witness,\\\" she says. \\\"Sign, and we can stop. Or refuse, and the building keeps the hour.\\\"",
    "সে বাতাস থেকে বেরিয়ে আসে দরজা দিয়ে বেরোনোর মতো: আমিরা, বা যে জিনিসটা বাঁক ইটে বন্ধ হওয়ার পর থেকে তাকে পরে আছে, আর তার পেছনে, ছোট, ফিউজ হাতে একটা মেয়ে।\n\n\\\"তুমি সাক্ষী,\\\" সে বলে। \\\"সই করো, তাহলে আমরা থামতে পারি। নইলে বাড়ি ঘণ্টাটা রাখবে।\\\"",
    room="anomaly_chamber",
    effects=[{"type": "entity_withdraw"},
             {"type": "flag", "key": "ch8_met_core", "value": True},
             {"type": "evidence", "id": "core_figure"}])

nodes["ch8_ring_panel"] = N(
    "The brass ring turns under your hands. Four digits, and the chamber's air changes pitch as you set them, like a lock the size of a room.\n\nThe digits are the ones from the tunnel, and the tunnel's digits were written on the keypad frame in graphite and rubbed out. You remember them because you wrote them.",
    "পিতলের রিং তোমার হাতের নিচে ঘোরে। চার সংখ্যা, সেট করার সঙ্গে চেম্বারের বাতাসের সুর বদলায়, ঘরের সমান তালার মতো।\n\nসংখ্যাগুলো টানেলের, আর টানেলের সংখ্যা কীপ্যাডের ফ্রেমে গ্রাফাইটে লেখা ছিল, মুছে ফেলা। মনে আছে কারণ তুমিই লিখেছিলে।",
    room="anomaly_chamber",
    effects=[{"type": "flag", "key": "ch8_ring_panel", "value": True}])

# ---------------------------------------------------------------------------
# Final hub
# ---------------------------------------------------------------------------

nodes["ch8_final"] = N(
    "The chamber holds its breath. Behind you, the building is waiting in its one hour: the corridor with eleven doors, the stair that returns, the flat upside down, the exit that is a wall.\n\nThe ledger is in your bag. The pen is in your hand. The hour is 06:00 and will be 06:00 until you decide what to do with it.",
    "চেম্বার শ্বাস আটকে আছে। তোমার পেছনে বাড়ি তার এক ঘণ্টায় অপেক্ষা করছে: এগারো দরজার করিডোর, যে সিঁড়ি ফিরিয়ে আনে, উল্টো ফ্ল্যাট, যে এগজিট দেয়াল।\n\nখাতা ব্যাগে। কলম হাতে। ঘণ্টা ০৬:০০, আর ০৬:০০-ই থাকবে যতক্ষণ তুমি ঠিক না করো এটা নিয়ে কী করবে।",
    room="anomaly_chamber", clock="06:09", checkpoint=True,
    choices=[
        C("Sign the ledger and become the name.", "খাতায় সই করে নাম হয়ে যাও।", "ch8_choose_map"),
        C("Write down everything and refuse to sign.", "সব লিখে রাখো, সই করতে অস্বীকার করো।", "ch8_choose_witness",
          requires={"evidence_count": 12}, show_locked=True),
        C("Cut the 4A ring and let the building sleep.", "৪এ রিং কেটে বাড়িকে ঘুমাতে দাও।", "ch8_choose_quiet",
          requires={"flag": "ch8_ring"}, show_locked=True),
        C("Stay and keep the hour company.", "থেকে ঘণ্টার সঙ্গ দাও।", "ch8_choose_stay"),
    ])

nodes["ch8_choose_map"] = N(
    "You sign. The ink goes into the paper and keeps going, and the chamber's air pressure drops, and every clock in the building ticks once.\n\nOn the brass ring, a forty-second number stamps itself beside yours, and the flat in the air begins to sound like a shift starting.",
    "তুমি সই করো। কালি কাগজে ঢোকে আর ঢুকতেই থাকে, চেম্বারের বাতাসের চাপ নামে, বাড়ির প্রতিটা ঘড়ি একবার টিক করে।\n\nপিতলের রিংয়ে তোমার পাশে বিয়াল্লিশতম নম্বর নিজেই স্ট্যাম্প হয়, আর বাতাসের ফ্ল্যাট শিফট শুরুর মতো শোনায়।",
    room="anomaly_chamber",
    effects=[{"type": "flag", "key": "ch8_signed", "value": True}],
    choices=[C("Let it.", "হতে দাও।", "ch8_ending_map"),
             C("Put the pen down.", "কলম নামাও।", "ch8_final")])

nodes["ch8_choose_witness"] = N(
    "You do not sign. You write instead: the plate, the manifest, the forty-one numbers, the names, the dates, the waterline. You write until your hand cramps, and the chamber's air goes quiet in a way that feels like attention.\n\nWhen you look up, the building is listening, and it is not angry.\n\nIt is frightened.",
    "তুমি সই করো না। বরং লেখো: প্লেট, ম্যানিফেস্ট, একচল্লিশটা নম্বর, নাম, তারিখ, পানির দাগ। হাত ব্যথা হওয়া পর্যন্ত লেখো, আর চেম্বারের বাতাস এমনভাবে চুপ হয় যা মনোযোগের মতো লাগে।\n\nতুমি তাকালে বাড়ি শুনছে, আর রাগেনি।\n\nভয় পেয়েছে।",
    room="anomaly_chamber",
    effects=[{"type": "evidence", "id": "witness_record"},
             {"type": "flag", "key": "ch8_wrote", "value": True}],
    choices=[C("Keep writing.", "লেখা চালিয়ে যাও।", "ch8_ending_witness"),
             C("Step back.", "পিছিয়ে যাও।", "ch8_final")])

nodes["ch8_choose_quiet"] = N(
    "You take the brass crank from your coat and fit it to the ring's square socket. It turns a quarter, and the ring's hum drops out of hearing, and the flat in the air loses its kettle and its radio and its child.\n\nIn the silence, the building says one word, in the voice of a pump starting: please.",
    "কোট থেকে পিতলের ক্র্যাংক নিয়ে রিংয়ের চৌকো সকেটে লাগাও। এক চতুর্থাংশ ঘোরে, রিংয়ের গুনগুন শ্রবণের বাইরে নেমে যায়, বাতাসের ফ্ল্যাট তার কেটলি, রেডিও, শিশু হারায়।\n\nনীরবতায় বাড়ি একটা শব্দ বলে, পাম্প চালু হওয়ার গলায়: দয়া করে।",
    room="anomaly_chamber",
    effects=[{"type": "flag", "key": "ch8_cut_ring", "value": True},
             {"type": "sanity", "amount": 3}],
    choices=[C("Turn it further.", "আরও ঘোরাও।", "ch8_ending_quiet"),
             C("Turn it back.", "ফিরিয়ে ঘোরাও।", "ch8_final")])

nodes["ch8_choose_stay"] = N(
    "You put the pen in your pocket and sit down on the chamber floor with your back to the cold column, and you wait with it, the way somebody should have waited in 1974.\n\nThe hour does not pass. The building, very cautiously, begins to breathe with you.",
    "কলম পকেটে রেখে চেম্বারের মেঝেতে ঠান্ডা স্তম্ভের দিকে পিঠ করে বসো, আর তার সঙ্গে অপেক্ষা করো, যেভাবে ১৯৭৪-এ কারও অপেক্ষা করা উচিত ছিল।\n\nঘণ্টা কাটে না। বাড়ি, খুব সাবধানে, তোমার সঙ্গে শ্বাস নিতে শুরু করে।",
    room="anomaly_chamber",
    effects=[{"type": "flag", "key": "ch8_stayed", "value": True}],
    choices=[C("Stay.", "থাকো।", "ch8_ending_stay"),
             C("Stand up.", "দাঁড়াও।", "ch8_final")])

# ---------------------------------------------------------------------------
# Endings
# ---------------------------------------------------------------------------

nodes["ch8_ending_map"] = {
    "type": "ending", "room": "anomaly_chamber",
    "text": {
        "en": "At 06:10 the street door opens. The rain has stopped. The morning caretaker is at the desk with the ledger open, and he does not look up as you pass, and he does not need to: you are in the book now, in the line above his hand.\n\nHe signs under your name. The pen is warm.",
        "bn": "০৬:১০-এ রাস্তার দরজা খোলে। বৃষ্টি থেমেছে। সকালের কেয়ারটেকার ডেস্কে খাতা খোলা নিয়ে, তুমি পাশ দিয়ে যাওয়ায় তাকায় না, তাকানোর দরকারও নেই: তুমি এখন খাতায়, তার হাতের উপরের লাইনে।\n\nসে তোমার নামের নিচে সই করে। কলম উষ্ণ।"},
    "effects": [{"type": "flag", "key": "ch8_outcome_map", "value": True}],
    "ending": {
        "id": "ch8_map",
        "title": {"en": "The Next Line", "bn": "পরের লাইন"},
        "epilogue": {
            "en": "The building has a caretaker. The building always has a caretaker. Somewhere under the floor a pump starts and stops, and a woman in a caretaker's coat waits at a table set for two, and the hour is 06:00, and the door is open for whoever comes next.",
            "bn": "বাড়ির একজন কেয়ারটেকার আছে। বাড়ির সবসময় একজন কেয়ারটেকার থাকে। মেঝের নিচে কোথাও পাম্প চালু হয় আর থামে, কেয়ারটেকারের কোটে এক নারী দুজনের সাজানো টেবিলে অপেক্ষা করে, ঘণ্টা ০৬:০০, আর দরজা খোলা পরেরজনের জন্য।"},
    },
}

nodes["ch8_ending_witness"] = {
    "type": "ending", "room": "anomaly_chamber",
    "text": {
        "en": "You write until the page is full and then you write on the back and then on the ring itself, in chalk, and the building lets you, and the hour moves.\n\nAt 06:11 the clock ticks. At 06:12 the corridor has seven doors. At 06:13 the street door is a door again, and it is raining, and the morning caretaker is standing in it, holding two cups.",
        "bn": "পাতা ভরা পর্যন্ত লেখো, তারপর পেছনে, তারপর রিংয়ের ওপর চকে, আর বাড়ি লেখতে দেয়, আর ঘণ্টা নড়ে।\n\n০৬:১১-এ ঘড়ি টিক করে। ০৬:১২-এ করিডোরে সাতটা দরজা। ০৬:১৩-এ রাস্তার দরজা আবার দরজা, বৃষ্টি পড়ছে, সকালের কেয়ারটেকার তার মধ্যে দাঁড়িয়ে, দুই কাপ হাতে।"},
    "effects": [{"type": "flag", "key": "ch8_outcome_witness", "value": True},
                {"type": "sanity", "amount": 6}],
    "ending": {
        "id": "ch8_witness",
        "title": {"en": "The Witness", "bn": "সাক্ষী"},
        "epilogue": {
            "en": "You give the record to the morning caretaker and he reads it standing in the rain and then he sits down on the step, and neither of you says anything for a long time. The building behind you is only a building. It has four floors. You have counted them twice.\n\nSomewhere in the archive, a ledger is missing a page.",
            "bn": "রেকর্ডটা সকালের কেয়ারটেকারকে দাও, সে বৃষ্টিতে দাঁড়িয়ে পড়ে, তারপর সিঁড়িতে বসে, অনেকক্ষণ কেউ কিছু বলে না। তোমার পেছনের বাড়িটা শুধু বাড়ি। চার তলা। দুইবার গুনেছ।\n\nআর্কাইভে কোথাও একটা খাতার একটা পাতা নেই।"},
    },
}

nodes["ch8_ending_quiet"] = {
    "type": "ending", "room": "anomaly_chamber",
    "text": {
        "en": "The ring turns the last quarter and the hum stops and the chamber is just a round brick room with a bad smell and a draught.\n\nIn the silence you can hear the building settling, floor by floor, like a person lying down. At the top of the stairs, the hatch is open, and the night outside is the right colour.",
        "bn": "রিং শেষ চতুর্থাংশ ঘোরে, গুনগুন থামে, চেম্বার শুধু গোল ইটের ঘর, খারাপ গন্ধ আর বাতাস।\n\nনীরবতায় বাড়ি তলা তলা করে বসে পড়ার শব্দ পাও, শুয়ে পড়া মানুষের মতো। সিঁড়ির মাথায় হ্যাচ খোলা, বাইরের রাত সঠিক রঙের।"},
    "effects": [{"type": "flag", "key": "ch8_outcome_quiet", "value": True}],
    "ending": {
        "id": "ch8_quiet",
        "title": {"en": "The Ring, Cut", "bn": "রিং, কাটা"},
        "epilogue": {
            "en": "You finish the shift and go home and sleep for fourteen hours. The building is quiet for a month. Then the housing office writes to say the caretaker's post is vacant, and you read the letter twice, and you cannot remember whether you resigned or were never hired.",
            "bn": "শিফট শেষ করে বাড়ি গিয়ে চৌদ্দ ঘণ্টা ঘুমাও। এক মাস বাড়ি চুপ। তারপর হাউজিং অফিস লেখে কেয়ারটেকারের পদ খালি, চিঠিটা দুইবার পড়ো, আর মনে করতে পারো না তুমি চাকরি ছেড়েছ নাকি কখনও নিয়োগই পাওনি।"},
    },
}

nodes["ch8_ending_stay"] = {
    "type": "ending", "room": "anomaly_chamber",
    "text": {
        "en": "You stay. The hour stays with you. The building breathes, and you breathe, and after a while you cannot tell which of you started.\n\nThe cold column warms by one degree. On the brass ring, the bright number beside yours stops being bright, and becomes a name.",
        "bn": "তুমি থাকো। ঘণ্টা তোমার সঙ্গে থাকে। বাড়ি শ্বাস নেয়, তুমি শ্বাস নাও, কিছুক্ষণ পর বোঝা যায় না কে শুরু করেছিল।\n\nঠান্ডা স্তম্ভ এক ডিগ্রি উষ্ণ হয়। পিতলের রিংয়ে তোমার পাশের উজ্জ্বল নম্বর উজ্জ্বল থাকা বন্ধ করে, নাম হয়ে যায়।"},
    "effects": [{"type": "flag", "key": "ch8_outcome_stay", "value": True},
                {"type": "sanity", "amount": 2}],
    "ending": {
        "id": "ch8_stay",
        "title": {"en": "Company", "bn": "সঙ্গ"},
        "epilogue": {
            "en": "The morning caretaker finds the chamber empty and the hatch welded and the ledger signed. He does the shift alone. At 04:10 he hears someone in the corridor keeping pace with him, and he does not turn round, and after a while the footsteps are a comfort.",
            "bn": "সকালের কেয়ারটেকার চেম্বার খালি, হ্যাচ ঝালাই, খাতা সই করা অবস্থায় পায়। সে একা শিফট করে। ০৪:১০-এ করিডোরে কেউ তার সঙ্গে তাল মিলিয়ে হাঁটার শব্দ পায়, পেছনে তাকায় না, কিছুক্ষণ পর পায়ের শব্দটা আরাম হয়ে ওঠে।"},
    },
}
