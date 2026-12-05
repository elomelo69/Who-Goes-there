"""Narrative content for Chapter 7 — The Forgotten Residents (Phase 7)."""

CHAPTER = {
    "chapter": "chapter_7",
    "title": "The Forgotten Residents",
    "start": "ch7_arrive_default",
    "start_room": "forgotten_floor",
    "clock": "05:40",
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

nodes["ch7_arrive_records"] = N(
    "05:40. You come back because the housing office returned the bag unopened, and because the plans you photographed show a third floor with eleven flats, and the lift only ever stops at four.\n\nThe lift indicator is showing 3 tonight. It has never shown 3.",
    "০৫:৪০। ফিরে আসো কারণ হাউজিং অফিস ব্যাগটা না খুলেই ফেরত দিয়েছে, আর কারণ তোলা নকশায় তৃতীয় তলায় এগারোটা ফ্ল্যাট, অথচ লিফট কখনও চারটের বেশি থামে না।\n\nআজ রাতে লিফটের ইন্ডিকেটরে ৩। আগে কখনও ৩ দেখেনি।",
    room="forgotten_floor", clock="05:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch7_entered", "value": True},
             {"type": "evidence", "id": "missing_third_floor"}],
    next="ch7_floor_intro")

nodes["ch7_arrive_tunnel"] = N(
    "05:40. You could not sleep, so you walked back in through the service door with the sea still in your ears. The lift was waiting with its doors open and the third-floor button lit.\n\nYou do not remember pressing it.",
    "০৫:৪০। ঘুম আসেনি, তাই সার্ভিস দরজা দিয়ে ফিরে এসেছ, কানে এখনও সমুদ্র। লিফট দরজা খুলে অপেক্ষা করছিল, তৃতীয় তলার বোতাম জ্বলছিল।\n\nচেপেছিলে বলে মনে নেই।",
    room="forgotten_floor", clock="05:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch7_entered", "value": True},
             {"type": "entity_stage", "stage": 3}],
    next="ch7_floor_intro")

nodes["ch7_arrive_sealed"] = N(
    "05:40. You sealed Level B at dawn and slept four hours, and in those four hours the building added a floor to its lift panel.\n\nThe third floor is lit. The corridor smells of the same wet lime.",
    "০৫:৪০। ভোরে লেভেল বি সিল করে চার ঘণ্টা ঘুমিয়েছ, সেই চার ঘণ্টায় বাড়ি লিফট প্যানেলে একটা তলা যোগ করেছে।\n\nতৃতীয় তলা জ্বলছে। করিডোরে একই ভেজা চুনের গন্ধ।",
    room="forgotten_floor", clock="05:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch7_entered", "value": True}],
    next="ch7_floor_intro")

nodes["ch7_arrive_flood"] = N(
    "05:40. The level is tiled over and the hatch is a square of clean grout, and you have come up four floors to find the lift open on a floor that was not there when you went down.\n\nThe floor indicator says 3. The stairs behind you say 4.",
    "০৫:৪০। লেভেলটা টাইলস করা, হ্যাচটা পরিষ্কার গ্রাউটের চারকোনা, আর তুমি চার তলা উঠে দেখো লিফট এমন তলায় খোলা যা নামার সময় ছিল না।\n\nইন্ডিকেটরে ৩। পেছনের সিঁড়িতে ৪।",
    room="forgotten_floor", clock="05:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch7_entered", "value": True},
             {"type": "sanity", "amount": -2}],
    next="ch7_floor_intro")

nodes["ch7_arrive_default"] = N(
    "05:40. The shift sheet has an instruction you have not seen before, in the housing officer's typing: CHECK THIRD FLOOR DOORS. There is no third floor on the duty sheet's own map.\n\nThe lift is open. The button is lit.",
    "০৫:৪০। শিফট শিটে এমন নির্দেশ যা আগে দেখেনি, হাউজিং অফিসারের টাইপে: তৃতীয় তলার দরজা দেখো। ডিউটি শিটের নিজের ম্যাপে তৃতীয় তলা নেই।\n\nলিফট খোলা। বোতাম জ্বলছে।",
    room="forgotten_floor", clock="05:40", checkpoint=True,
    effects=[{"type": "flag", "key": "ch7_entered", "value": True}],
    next="ch7_floor_intro")

# ---------------------------------------------------------------------------
# The floor that is not let
# ---------------------------------------------------------------------------

nodes["ch7_floor_intro"] = N(
    "The third floor is narrower than the floors above it, and older. The doors are original 1974: four panels, brass numerals, no letterboxes. Eleven doors, and eleven nameplates under them, and every plate has been unscrewed and turned to face the wall.\n\nSomebody is playing a radio at the far end of the corridor.",
    "তৃতীয় তলা ওপরের তলাগুলোর চেয়ে সরু আর পুরোনো। দরজাগুলো আসল ১৯৭৪-এর: চার প্যানেল, পিতলের সংখ্যা, লেটারবক্স নেই। এগারোটা দরজা, নিচে এগারোটা নামফলক, আর প্রতিটা ফলক খুলে দেয়ালের দিকে ঘুরিয়ে রাখা।\n\nকরিডোরের দূর প্রান্তে কেউ রেডিও চালাচ্ছে।",
    room="forgotten_floor",
    choices=[
        C("Turn the first nameplate round.", "প্রথম নামফলক ঘুরিয়ে দেখো।", "ch7_nameplates"),
        C("Follow the radio.", "রেডিওর দিকে যাও।", "ch7_communal"),
        C("Try the caretaker's flat.", "কেয়ারটেকারের ফ্ল্যাটে ঢোকার চেষ্টা করো।", "ch7_flat_door"),
        C("Go to the records office.", "রেকর্ড অফিসে যাও।", "ch7_records_door"),
        C("Look at the lift panel.", "লিফট প্যানেল দেখো।", "ch7_lift_panel"),
    ])

nodes["ch7_lift_panel"] = N(
    "The lift panel has four buttons and a fifth, blank brass one that turns when you press it and does nothing. Under it, hand-cut into the metal: 3 ¾.\n\nThe lift is not stopping at a floor. It is stopping at a remainder.",
    "লিফট প্যানেলে চারটে বোতাম আর পঞ্চম, ফাঁকা পিতলের বোতাম, চাপলে ঘোরে, কিছু করে না। তার নিচে ধাতুতে হাতে কাটা: ৩ ¾।\n\nলিফট কোনো তলায় থামছে না। থামছে একটা ভাগশেষে।",
    room="forgotten_floor",
    effects=[{"type": "evidence", "id": "three_three_quarters"},
             {"type": "flag", "key": "ch7_lift_panel", "value": True}])

nodes["ch7_nameplates"] = N(
    "The plates have been turned so that the screw holes show. When you turn the first one back, the name is not printed or engraved: it is written in a hand you know from the ledger.\n\nAMIRA RAHMAN — 3 ¾ — 1974. The second plate is the same name. So is the third.",
    "ফলকগুলো এমনভাবে ঘোরানো যাতে স্ক্রুর ছিদ্র দেখা যায়। প্রথমটা ঘুরিয়ে দেখলে নামটা ছাপা বা খোদাই করা নয়: খাতার পরিচিত হাতে লেখা।\n\nআমিরা রহমান — ৩ ¾ — ১৯৭৪। দ্বিতীয় ফলকেও একই নাম। তৃতীয়টাও।",
    room="forgotten_floor",
    effects=[{"type": "evidence", "id": "eleven_amiras"},
             {"type": "flag", "key": "ch7_plates", "value": True},
             {"type": "sanity", "amount": -2}])

# ---------------------------------------------------------------------------
# Communal room
# ---------------------------------------------------------------------------

nodes["ch7_communal"] = N(
    "The communal room has been kept. Two armchairs, a television on a doily, a radio, and a tea service for eight with one cup used. The television is on with the sound down.\n\nOn the screen, the corridor outside this room, filmed from the lift. You are in the frame. You have not walked past the camera.",
    "কমিউনাল রুমটা রক্ষিত। দুটো আর্মচেয়ার, দোয়েলির ওপর টেলিভিশন, রেডিও, আর আটজনের টি-সেট, এক কাপ ব্যবহৃত। টেলিভিশন চালু, শব্দ বন্ধ।\n\nপর্দায় এই ঘরের বাইরের করিডোর, লিফট থেকে তোলা। ফ্রেমে তুমি আছো। তুমি ক্যামেরার পাশ দিয়ে হাঁটোনি।",
    room="communal_room",
    effects=[{"type": "flag", "key": "ch7_communal", "value": True}],
    choices=[
        C("Watch the screen.", "পর্দা দেখো।", "ch7_tv"),
        C("Read the tea service.", "টি-সেট দেখো।", "ch7_tea"),
        C("Listen to the radio.", "রেডিও শোনো।", "ch7_radio"),
        C("Check the seating plan on the wall.", "দেয়ালের বসার বিন্যাস দেখো।", "ch7_seating"),
        C("Go back to the corridor.", "করিডোরে ফিরে যাও।", "ch7_floor_intro"),
    ])

nodes["ch7_tv"] = N(
    "The screen is a live feed of the corridor you are standing in, and in it you walk to the communal door and stop, and look at the camera, and the you in the feed has your face and not your coat.\n\nThen the feed shows you opening a door that is not there, and going in, and the corridor is empty again.",
    "পর্দায় তুমি যে করিডোরে দাঁড়িয়ে, তার লাইভ ফিড, আর তাতে তুমি কমিউনাল দরজার কাছে হেঁটে গিয়ে থামো, ক্যামেরার দিকে তাকাও, আর ফিডের তোমার মুখ তোমার, কোট তোমার নয়।\n\nতারপর ফিডে তুমি এমন দরজা খেলে ঢোকো যা নেই, আর করিডোর আবার খালি।",
    room="communal_room",
    effects=[{"type": "evidence", "id": "corridor_feed"},
             {"type": "flag", "key": "ch7_feed", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch7_tea"] = N(
    "Eight cups, seven dry, one with tea in it gone cold and a skin on top. The used cup has lipstick on the rim and a chip on the handle, and it is the cup from the photograph in Amira's flat.\n\nThe saucer is warm.",
    "আট কাপ, সাতটা শুকনো, একটায় ঠান্ডা চা, ওপরে সর। ব্যবহৃত কাপের কিনারায় লিপস্টিক, হাতলে ফাটা, আর এটা আমিরার ফ্ল্যাটের ছবির কাপ।\n\nপিরিচ উষ্ণ।",
    room="communal_room",
    effects=[{"type": "evidence", "id": "used_teacup"},
             {"type": "flag", "key": "ch7_tea", "value": True}])

nodes["ch7_radio"] = N(
    "The radio is tuned between stations. Through the hiss, a woman's voice, calm and close: \\\"...and the tenant in 3 ¾ is reminded that the caretaker signs at four ten, and that the caretaker is always the last to leave.\\\"\n\nThen the shipping forecast, for a coast that is not on this map.",
    "রেডিও স্টেশনের মাঝখানে টিউন করা। হিসের ভেতর দিয়ে নারীর গলা, শান্ত আর কাছাকাছি: \\\"...আর ৩ ¾-এর ভাড়াটেকে মনে করানো হচ্ছে, কেয়ারটেকার চারটা দশে সই করে, আর কেয়ারটেকার সবসময় শেষে বেরোয়।\\\"\n\nতারপর শিপিং ফোরকাস্ট, এমন উপকূলের জন্য যা এই ম্যাপে নেই।",
    room="communal_room",
    sfx=["phone_interference"],
    effects=[{"type": "evidence", "id": "radio_announcement"},
             {"type": "flag", "key": "ch7_radio", "value": True},
             {"type": "psych", "amount": 8.0}])

nodes["ch7_seating"] = N(
    "A laminated seating plan for the communal room, 1974. Eleven flats, eleven names, and a twelfth chair by the window marked STAFF.\n\nThe staff chair has been scratched out and written over: RUKHI.",
    "১৯৭৪ সালের কমিউনাল রুমের লেমিনেটেড বসার বিন্যাস। এগারো ফ্ল্যাট, এগারো নাম, জানালার পাশে দ্বাদশ চেয়ারে লেখা স্টাফ।\n\nস্টাফের চেয়ারটা কেটে তার ওপরে লেখা: রুখি।",
    room="communal_room",
    effects=[{"type": "evidence", "id": "seating_plan"},
             {"type": "flag", "key": "ch7_seating", "value": True}])

# ---------------------------------------------------------------------------
# Caretaker's flat
# ---------------------------------------------------------------------------

nodes["ch7_flat_door"] = N(
    "The caretaker's flat is the last door on the floor, and its lock is the only one that has been changed. The brass plate says CARETAKER, and under it, in the same hand as everything else, someone has added AND TENANT.\n\nA key is in the lock, on the inside.",
    "কেয়ারটেকারের ফ্ল্যাট তলার শেষ দরজা, একমাত্র এটার তালা বদলানো। পিতলের ফলকে কেয়ারটেকার, তার নিচে বাকি সবের মতো একই হাতে কেউ যোগ করেছে এবং ভাড়াটে।\n\nতালায় চাবি, ভেতরের দিক থেকে।",
    room="old_caretaker_flat",
    effects=[{"type": "flag", "key": "ch7_flat", "value": True}],
    choices=[
        C("Use the key.", "চাবি ব্যবহার করো।", "ch7_flat_inside"),
        C("Knock.", "ঠকঠক করো।", "ch7_flat_knock"),
        C("Look at the doorframe.", "দরজার ফ্রেম দেখো।", "ch7_doorframe"),
        C("Leave it.", "এটা রেখে যাও।", "ch7_floor_intro"),
    ])

nodes["ch7_flat_knock"] = N(
    "You knock. Inside, a chair moves, and a woman's voice says, without hurry, \\\"It is not locked. It has not been locked for fifty years.\\\"\n\nThe door opens before you touch it.",
    "তুমি ঠকঠক করো। ভেতরে চেয়ার সরে, আর নারীর গলা তাড়াহুড়ো ছাড়া বলে, \\\"তালা দেওয়া নেই। পঞ্চাশ বছর ধরে দেওয়া নেই।\\\"\n\nতুমি ছোঁয়ার আগেই দরজা খোলে।",
    room="old_caretaker_flat",
    sfx=["door_creak"],
    effects=[{"type": "psych", "amount": 8.0},
             {"type": "flag", "key": "ch7_knocked", "value": True}],
    next="ch7_flat_inside")

nodes["ch7_doorframe"] = N(
    "Eleven coats hung on the back of the caretaker's door, one behind another, each a little older than the one in front. The last is a man's overcoat from the seventies, and the name in the collar is not Amira's.\n\nIt is the morning caretaker's. He has been here longer than he says.",
    "কেয়ারটেকারের দরজার পেছনে এগারোটা কোট ঝোলানো, একটা আরেকটার পেছনে, প্রতিটা সামনেরটার চেয়ে কিছুটা পুরোনো। শেষটা সত্তরের দশকের পুরুষের ওভারকোট, কলারে নাম আমিরার নয়।\n\nসকালের কেয়ারটেকারের। সে যত বলে তার চেয়ে বেশি দিন এখানে।",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "caretaker_coats"},
             {"type": "flag", "key": "ch7_coats", "value": True},
             {"type": "sanity", "amount": -2}])

nodes["ch7_flat_inside"] = N(
    "Amira's flat is one room and a kitchen. The bed is made. The table is set for two. The mirror is covered with a tea towel, and the tea towel has been embroidered with initials that are not hers.\n\nOn the table, a school exercise book, open.",
    "আমিরার ফ্ল্যাট এক ঘর আর রান্নাঘর। বিছানা করা। টেবিল দুজনের জন্য সাজানো। আয়নাটা চায়ের তোয়ালে দিয়ে ঢাকা, তোয়ালেতে সূচিকর্ম করা নামের আদ্যক্ষর তার নয়।\n\nটেবিলে খোলা একটা স্কুলের খাতা।",
    room="old_caretaker_flat",
    effects=[{"type": "flag", "key": "ch7_inside", "value": True}],
    choices=[
        C("Read the exercise book.", "খাতাটা পড়ো।", "ch7_exercise_book"),
        C("Uncover the mirror.", "আয়নার তোয়ালে সরাও।", "ch7_mirror"),
        C("Open the wardrobe.", "ওয়ারড্রোব খোলো।", "ch7_wardrobe"),
        C("Sit at the table.", "টেবিলে বসো।", "ch7_sit"),
        C("Ask her who she is.", "তাকে জিজ্ঞেস করো সে কে।", "ch7_who"),
    ])

nodes["ch7_exercise_book"] = N(
    "A school exercise book, name RUKHSANA HAQUE, class four, 1974. The first eleven pages are sums. The twelfth is a drawing of the building with a room under it, and a girl in the room, and a woman outside the room with a key.\n\nOn the last page, written over and over until the pen went through: I AM STILL HERE. I AM STILL HERE.",
    "স্কুলের খাতা, নাম রুকসানা হক, চতুর্থ শ্রেণি, ১৯৭৪। প্রথম এগারো পাতা অঙ্ক। দ্বাদশটায় বাড়ির ছবি, নিচে একটা ঘর, ঘরে একটা মেয়ে, ঘরের বাইরে চাবি হাতে এক নারী।\n\nশেষ পাতায় বারবার লেখা, কলম কাগজ ফুটে যাওয়া পর্যন্ত: আমি এখনও এখানে। আমি এখনও এখানে।",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "rukhsana_exercise_book"},
             {"type": "flag", "key": "ch7_exercise", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch7_mirror"] = N(
    "Under the towel the mirror is clean and shows the room with one difference: the bed is unmade, the table is set for one, and the woman sitting at it is not reflected.\n\nShe is old, and she is wearing a caretaker's coat, and she is writing in a ledger.",
    "তোয়ালের নিচে আয়না পরিষ্কার, ঘরটা দেখায় এক পার্থক্যে: বিছানা এলোমেলো, টেবিল একজনের জন্য সাজানো, আর তাতে বসা নারী প্রতিফলিত নয়।\n\nতিনি বৃদ্ধা, কেয়ারটেকারের কোট পরে আছেন, আর খাতায় লিখছেন।",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "mirror_old_woman"},
             {"type": "flag", "key": "ch7_mirror", "value": True},
             {"type": "psych", "amount": 12.0},
             {"type": "sanity", "amount": -4}])

nodes["ch7_wardrobe"] = N(
    "The wardrobe holds a caretaker's uniform in three sizes, all the same pattern, all with C-04 on the collar. Under them, a shoebox of keys, each labelled with a flat number, and one labelled 3 ¾ which is not a key but a small brass crank.\n\nThe crank fits something with a square socket.",
    "ওয়ারড্রোবে তিন সাইজের কেয়ারটেকার ইউনিফর্ম, একই প্যাটার্ন, সবেতেই কলারে সি-০৪। নিচে চাবির শোবক্স, প্রতিটায় ফ্ল্যাট নম্বর, আর একটা ৩ ¾ লেখা, যা চাবি নয়, ছোট পিতলের ক্র্যাংক।\n\nক্র্যাংকটা চৌকো সকেটে লাগে।",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "uniform_sizes"},
             {"type": "item", "id": "brass_key"},
             {"type": "flag", "key": "ch7_crank", "value": True}])

nodes["ch7_sit"] = N(
    "You sit in the second chair. The tea in the second cup is warm, and it is the tea you drink, and the cup has your lipstick on it, and you are not wearing lipstick.\n\nThe door of the flat closes softly behind you.",
    "তুমি দ্বিতীয় চেয়ারে বসো। দ্বিতীয় কাপের চা উষ্ণ, আর সেটা তুমি যে চা খাও সেই চা, কাপে তোমার লিপস্টিক, অথচ তুমি লিপস্টিক পরো না।\n\nফ্ল্যাটের দরজা তোমার পেছনে নরমে বন্ধ হয়।",
    room="old_caretaker_flat",
    sfx=["door_creak"],
    effects=[{"type": "flag", "key": "ch7_sat", "value": True},
             {"type": "sanity", "amount": -3},
             {"type": "psych", "amount": 10.0}],
    next="ch7_final")

nodes["ch7_who"] = N(
    "\\\"I am the tenant,\\\" she says. \\\"I have been the tenant since the summer they bricked the turn. The caretaker signs and goes home. The tenant stays.\\\"\n\nShe puts down her pen. \\\"You have met my daughter. She has been eight for fifty-two years.\\\"",
    "\\\"আমি ভাড়াটে,\\\" সে বলে। \\\"যে গ্রীষ্মে বাঁকটা ইটে বন্ধ হলো, তার পর থেকে আমি ভাড়াটে। কেয়ারটেকার সই করে বাড়ি যায়। ভাড়াটে থাকে।\\\"\n\nসে কলম নামায়। \\\"তুমি আমার মেয়ের সঙ্গে দেখা করেছ। বাহান্ন বছর ধরে তার বয়স আট।\\\"",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "amira_testimony"},
             {"type": "flag", "key": "ch7_met_amira", "value": True},
             {"type": "psych", "amount": 14.0}],
    choices=[
        C("Ask about Rukhsana.", "রুকসানার কথা জিজ্ঞেস করো।", "ch7_about_rukhi"),
        C("Ask why she stayed.", "সে কেন থেকে গেল জিজ্ঞেস করো।", "ch7_why_stayed"),
        C("Step back into the corridor.", "করিডোরে সরে যাও।", "ch7_floor_intro"),
    ])

nodes["ch7_about_rukhi"] = N(
    "\\\"She went down the tunnel to fetch the fuse I had dropped. The door closed on the level, not on her. She was on the wrong side of a door that only opens for the caretaker.\\\"\n\n\\\"So I became both,\\\" Amira says. \\\"And every caretaker since has been asked to choose which one to be.\\\"",
    "\\\"আমার ফেলে দেওয়া ফিউজ আনতে সে টানেলে নেমেছিল। দরজা লেভেলে বন্ধ হলো, তার ওপর নয়। সে এমন দরজার ভুল দিকে ছিল যা শুধু কেয়ারটেকারের জন্য খোলে।\\\"\n\n\\\"তাই আমি দুজনই হয়ে গেলাম,\\\" আমিরা বলে। \\\"আর তখন থেকে প্রতিটা কেয়ারটেকারকে বেছে নিতে বলা হয় সে কোনজন হবে।\\\"",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "rukhi_tunnel_story"},
             {"type": "flag", "key": "ch7_story", "value": True}])

nodes["ch7_why_stayed"] = N(
    "\\\"Because somebody has to keep the water down,\\\" she says. \\\"Because the pump is tired. Because if I sign the ledger again the building will take the signature and let me go, and the next one will stay instead.\\\"\n\nShe looks at you for the first time. \\\"You are the next one.\\\"",
    "\\\"কারণ কাউকে পানি নিচে রাখতে হয়,\\\" সে বলে। \\\"কারণ পাম্প ক্লান্ত। কারণ আমি আবার খাতায় সই করলে বাড়ি সইটা নিয়ে আমাকে ছেড়ে দেবে, আর পরেরজন থেকে যাবে।\\\"\n\nসে প্রথমবার তোমার দিকে তাকায়। \\\"পরেরজন তুমি।\\\"",
    room="old_caretaker_flat",
    effects=[{"type": "evidence", "id": "amira_bargain"},
             {"type": "flag", "key": "ch7_bargain", "value": True},
             {"type": "psych", "amount": 10.0}])

# ---------------------------------------------------------------------------
# Records office
# ---------------------------------------------------------------------------

nodes["ch7_records_door"] = N(
    "The records office on this floor is a room the building's registry does not have. Two filing cabinets, a desk, and a terminal with a green screen and a keyboard missing three keys.\n\nThe cabinets are locked. The terminal is on.",
    "এই তলার রেকর্ড অফিস এমন ঘর যা বাড়ির রেজিস্ট্রিতে নেই। দুটো ফাইলিং ক্যাবিনেট, একটা ডেস্ক, আর সবুজ পর্দার টার্মিনাল, কীবোর্ডের তিনটে কী নেই।\n\nক্যাবিনেট তালাবন্ধ। টার্মিনাল চালু।",
    room="records_office",
    effects=[{"type": "flag", "key": "ch7_records", "value": True}],
    choices=[
        C("Search the filing cabinets.", "ফাইলিং ক্যাবিনেট খোঁজো।", "ch7_cabinets"),
        C("Use the terminal.", "টার্মিনাল ব্যবহার করো।", "ch7_terminal"),
        C("Read the tenancy folders.", "ভাড়াটানার ফোল্ডার পড়ো।", "ch7_folders"),
        C("Take the ledger from the desk.", "ডেস্ক থেকে খাতা নাও।", "ch7_desk_ledger"),
        C("Leave the office.", "অফিস থেকে বেরিয়ে যাও।", "ch7_floor_intro"),
    ])

nodes["ch7_cabinets"] = N(
    "The cabinets are locked with the same lock as the caretaker's flat, and the same key opens them. Inside: folders for eleven flats on this floor, all with the same tenant name, all with different dates of birth.\n\nThe eleventh folder is empty except for a photograph of a girl holding a fuse.",
    "ক্যাবিনেটে কেয়ারটেকারের ফ্ল্যাটের মতোই তালা, একই চাবিতে খোলে। ভেতরে: এই তলার এগারো ফ্ল্যাটের ফোল্ডার, সবেতেই একই ভাড়াটের নাম, সবেতেই আলাদা জন্মতারিখ।\n\nএগারোতম ফোল্ডার খালি, শুধু একটা মেয়ের ছবি, হাতে ফিউজ।",
    room="records_office",
    effects=[{"type": "evidence", "id": "eleven_folders"},
             {"type": "flag", "key": "ch7_folders_open", "value": True}])

nodes["ch7_terminal"] = N(
    "The terminal asks for a staff number. You type C-04 and it accepts it, and shows a register of every caretaker since 1974: forty-one entries, all C-04, all with the same photograph.\n\nThe photograph is a composite. The face changes depending on which row you select.",
    "টার্মিনাল স্টাফ নম্বর চায়। তুমি সি-০৪ লিখলে মানে নেয়, আর ১৯৭৪ থেকে প্রতিটা কেয়ারটেকারের রেজিস্টার দেখায়: একচল্লিশটা এন্ট্রি, সব সি-০৪, সবেতেই একই ফটো।\n\nফটোটা যৌগিক। কোন সারি বাছো তার ওপর মুখ বদলায়।",
    room="records_office",
    effects=[{"type": "evidence", "id": "caretaker_register"},
             {"type": "flag", "key": "ch7_register", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch7_folders"] = N(
    "Every tenancy folder on this floor has been amended by hand: the tenant's name crossed out, AMIRA RAHMAN written above it, and the flat number changed to 3 ¾.\n\nOn the back of each folder, a housing officer has written the same note: NO FURTHER ACTION. OCCUPANT NOT DISTURBED.",
    "এই তলার প্রতিটা ভাড়াটানা ফোল্ডারে হাতে সংশোধন: ভাড়াটের নাম কাটা, ওপরে আমিরা রহমান লেখা, ফ্ল্যাট নম্বর ৩ ¾ করা।\n\nপ্রতিটা ফোল্ডারের পেছনে হাউজিং অফিসারের একই নোট: পরবর্তী পদক্ষেপ নেই। বাসিন্দাকে বিরক্ত করা হয়নি।",
    room="records_office",
    effects=[{"type": "evidence", "id": "no_further_action"},
             {"type": "flag", "key": "ch7_no_action", "value": True}])

nodes["ch7_desk_ledger"] = N(
    "The desk ledger is the same ledger as the lobby's, in a different binding. Its first page is 1974, and the first signature is Amira's, and the second is the morning caretaker's, and the third is yours.\n\nThe remaining pages are blank, and they are not blank when you turn them.",
    "ডেস্কের খাতা লবির খাতাই, অন্য বাঁধাইয়ে। প্রথম পাতা ১৯৭৪, প্রথম সই আমিরার, দ্বিতীয়টা সকালের কেয়ারটেকারের, তৃতীয়টা তোমার।\n\nবাকি পাতা ফাঁকা, আর পাতা উল্টালে আর ফাঁকা থাকে না।",
    room="records_office",
    effects=[{"type": "evidence", "id": "first_ledger"},
             {"type": "flag", "key": "ch7_first_ledger", "value": True},
             {"type": "sanity", "amount": -3}])

# ---------------------------------------------------------------------------
# Child's bedroom
# ---------------------------------------------------------------------------

nodes["ch7_child_room"] = N(
    "The last flat on the floor has no furniture except a bed too small for an adult, a toy box, and a wall of drawings pinned at a child's height. The window is painted shut and the paint is fresh.\n\nThe drawings are all of the same room. In each one, a woman stands outside the door with a key.",
    "তলার শেষ ফ্ল্যাটে আসবাব নেই, শুধু প্রাপ্তবয়স্কের জন্য ছোট একটা বিছানা, খেলনার বাক্স, আর শিশুর উচ্চতায় টাঙানো দেয়ালভরা ছবি। জানালা রঙে আটকানো, রঙ নতুন।\n\nসব ছবিতেই একই ঘর। প্রতিটায় এক নারী দরজার বাইরে চাবি হাতে।",
    room="child_bedroom",
    effects=[{"type": "flag", "key": "ch7_child_room", "value": True}],
    choices=[
        C("Look at the drawings.", "ছবিগুলো দেখো।", "ch7_drawings"),
        C("Open the toy box.", "খেলনার বাক্স খোলো।", "ch7_toybox"),
        C("Sit on the bed.", "বিছানায় বসো।", "ch7_bed"),
        C("Open the window.", "জানালা খোলো।", "ch7_window"),
        C("Go back.", "ফিরে যাও।", "ch7_floor_intro"),
    ])

nodes["ch7_drawings"] = N(
    "Thirty drawings, dated in a child's hand: 1974, 1975, 1976, and then 2019, 2020, 2021. The hand does not change. The room does not change. The woman outside the door gets older in each one.\n\nIn the newest, there are two women outside the door, and one of them is you.",
    "ত্রিশটা ছবি, শিশুর হাতে তারিখ: ১৯৭৪, ১৯৭৫, ১৯৭৬, তারপর ২০১৯, ২০২০, ২০২১। হাত বদলায় না। ঘর বদলায় না। দরজার বাইরের নারী প্রতিটায় বুড়িয়ে যায়।\n\nসবচেয়ে নতুনটায় দরজার বাইরে দুই নারী, একজন তুমি।",
    room="child_bedroom",
    effects=[{"type": "evidence", "id": "child_drawings"},
             {"type": "flag", "key": "ch7_drawings_seen", "value": True},
             {"type": "sanity", "amount": -4}])

nodes["ch7_toybox"] = N(
    "The toy box holds a doll with no face, three wooden blocks with the letters R, U, K, and a music box with a square socket and no key.\n\nWhen you lift the music box, it plays four notes and stops, and the fourth note is the sound the pump makes when it starts.",
    "খেলনার বাক্সে মুখহীন পুতুল, আর, উ, ক লেখা তিনটে কাঠের ব্লক, আর চৌকো সকেটের মিউজিক বক্স, চাবি নেই।\n\nমিউজিক বক্সটা তুললে চারটা স্বর বাজে, থামে, আর চতুর্থ স্বরটা পাম্প চালু হওয়ার শব্দ।",
    room="child_bedroom",
    effects=[{"type": "evidence", "id": "music_box"},
             {"type": "flag", "key": "ch7_music_box", "value": True}])

nodes["ch7_bed"] = N(
    "The bed is made with a child's blanket, folded back once, the way you fold your own. Under the pillow there is a duty sheet, filled in for tonight, signed with a signature that is still wet.\n\nThe signature is yours. The date is 1974.",
    "বিছানায় শিশুর কম্বল, একবার ভাঁজ করা, যেভাবে তুমি নিজেরটা ভাঁজো। বালিশের নিচে ডিউটি শিট, আজ রাতের জন্য ভরা, সই এখনও ভেজা।\n\nসই তোমার। তারিখ ১৯৭৪।",
    room="child_bedroom",
    effects=[{"type": "evidence", "id": "child_duty_sheet"},
             {"type": "flag", "key": "ch7_child_sheet", "value": True},
             {"type": "sanity", "amount": -3}])

nodes["ch7_window"] = N(
    "The window opens onto the light well, four floors up, and in the light well, on the third floor, there is a window that is not on the outside of the building. Through it, a child's bedroom, lit.\n\nSomeone is standing at the glass, looking up at you.",
    "জানালা আলোক কূপে খোলে, চার তলা ওপরে, আর আলোক কূপে, তৃতীয় তলায়, এমন জানালা যা বাড়ির বাইরে নেই। তার ভেতর দিয়ে শিশুর শোবার ঘর, আলোকিত।\n\nকেউ কাচের কাছে দাঁড়িয়ে তোমার দিকে তাকিয়ে।",
    room="child_bedroom",
    effects=[{"type": "flag", "key": "ch7_window", "value": True},
             {"type": "psych", "amount": 12.0},
             {"type": "sanity", "amount": -3}])

# ---------------------------------------------------------------------------
# The accusation
# ---------------------------------------------------------------------------

nodes["ch7_final"] = N(
    "You have the folders, the register, the drawings and the coat. The third floor is waiting for you to decide what it is, and the lift is holding its doors.\n\nOn the landing, four residents are standing in a line, dressed for a morning that is not coming: Chowdhury, Rahman, Akter, Hossain. None of them is old. One of them is not a resident.",
    "তোমার কাছে ফোল্ডার, রেজিস্টার, ছবি আর কোট। তৃতীয় তলা অপেক্ষা করছে তুমি ঠিক করো এটা কী, আর লিফট দরজা ধরে রেখেছে।\n\nল্যান্ডিংয়ে চারজন ভাড়াটে সারিতে দাঁড়িয়ে, এমন সকালের জন্য সাজা যা আসছে না: চৌধুরী, রহমান, আক্তার, হোসেন। কেউই বৃদ্ধ নয়। একজন ভাড়াটে নয়।",
    room="forgotten_floor", clock="05:55", checkpoint=True,
    choices=[
        C("Name the one who is not a resident.", "যে ভাড়াটে নয় তার নাম বলো।", "ch7_accuse",
          requires={"evidence_count": 10}, show_locked=True),
        C("Open the residents' journal and compare records.", "ভাড়াটেদের জার্নাল খুলে রেকর্ড মিলাও।", "ch7_compare"),
        C("Refuse to choose.", "বেছে নিতে অস্বীকার করো।", "ch7_refuse"),
        C("Go back to the child's room.", "শিশুর ঘরে ফিরে যাও।", "ch7_child_room"),
    ])

nodes["ch7_compare"] = N(
    "You put the folders beside the journal: eleven flats with one name, four residents with three records each, and one photograph of a girl in a coat that is too small for her.\n\nComparison will not tell you what to feel. It will tell you what is inconsistent, if you are willing to look.",
    "তুমি ফোল্ডারগুলো জার্নালের পাশে রাখো: এগারোটা ফ্ল্যাটে একটা নাম, চারজন ভাড়াটের প্রত্যেকে তিনটে রেকর্ড, আর একটা মেয়ের ছবি, তার গায়ে ছোট কোট।\n\nমিলিয়ে দেখা বলে দেবে না কী অনুভব করবে। অসঙ্গতি বলে দেবে, যদি দেখতে রাজি হও।",
    room="forgotten_floor",
    effects=[{"type": "flag", "key": "ch7_compared", "value": True}])

nodes["ch7_accuse"] = N(
    "You say the name. The corridor takes it the way water takes a stone: no sound, and then rings.\n\nThe person you named does not change shape. They simply stop being where they were, and the floor's eleven doors all unlock at once, and behind each one is the same room.",
    "তুমি নামটা বলো। করিডোর নামটা এমনভাবে নেয় যেমন পানি পাথর নেয়: শব্দ নেই, তারপর ঢেউ।\n\nযার নাম বললে সে আকৃতি বদলায় না। সে শুধু যেখানে ছিল সেখানে থাকা বন্ধ করে, আর তলার এগারোটা দরজা একসঙ্গে খুলে যায়, প্রতিটার পেছনে একই ঘর।",
    room="forgotten_floor",
    effects=[{"type": "flag", "key": "ch7_named", "value": True},
             {"type": "entity_stage", "stage": 4},
             {"type": "intensity", "amount": 8.0}],
    choices=[
        C("Go into the room.", "ঘরে ঢোকো।", "ch7_ending_exposed"),
        C("Take the residents down with you.", "ভাড়াটেদের সঙ্গে নিয়ে যাও।", "ch7_ending_ward",
          requires={"flag": "ch7_met_amira"}, show_locked=True),
        C("Close the doors.", "দরজাগুলো বন্ধ করো।", "ch7_ending_silent"),
    ])

nodes["ch7_refuse"] = N(
    "You put the folders down and say nothing. The four residents wait, patient as furniture, and then, one by one, they go back into their flats, and the doors close with the softness of a building settling.\n\nThe lift closes. When it opens, the third floor is gone, and the panel has four buttons.",
    "তুমি ফোল্ডার নামিয়ে রাখো, কিছু বলো না। চারজন ভাড়াটে অপেক্ষা করে, আসবাবের মতো ধৈর্য ধরে, তারপর একজন একজন করে নিজেদের ফ্ল্যাটে ফিরে যায়, আর দরজাগুলো বাড়ির বসে যাওয়ার নরম শব্দে বন্ধ হয়।\n\nলিফট বন্ধ হয়। খুললে তৃতীয় তলা নেই, প্যানেলে চারটে বোতাম।",
    room="forgotten_floor",
    effects=[{"type": "flag", "key": "ch7_refused", "value": True}],
    choices=[
        C("Sign the shift sheet and go home.", "শিফট শিটে সই করে বাড়ি যাও।", "ch7_ending_silent"),
        C("Go back up to the records office.", "রেকর্ড অফিসে ফিরে যাও।", "ch7_ending_wrong"),
    ])

# ---------------------------------------------------------------------------
# Endings
# ---------------------------------------------------------------------------

nodes["ch7_ending_exposed"] = {
    "type": "ending", "room": "forgotten_floor",
    "text": {
        "en": "The room behind the door is Amira's flat, and the woman at the table is old, and she looks up and says, \\\"Oh. You found the one who was wearing me.\\\"\n\nThe floor empties the way a held breath empties. Eleven doors, one tenant, and a ledger with a line that has finally been ruled through.",
        "bn": "দরজার পেছনের ঘর আমিরার ফ্ল্যাট, টেবিলের নারী বৃদ্ধা, সে তাকিয়ে বলে, \\\"ও। তুমি তাকে পেলে যে আমাকে পরে ছিল।\\\"\n\nতলা খালি হয় আটকে রাখা শ্বাস খালি হওয়ার মতো। এগারোটা দরজা, একজন ভাড়াটে, আর খাতায় একটা লাইন যা শেষে কেটে দেওয়া হয়েছে।"},
    "effects": [{"type": "flag", "key": "ch7_outcome_exposed", "value": True},
                {"type": "sanity", "amount": 5}],
    "ending": {
        "id": "ch7_exposed", "unlocks": ["chapter_8"],
        "title": {"en": "The One Wearing Her", "bn": "যে তাকে পরে ছিল"},
        "epilogue": {
            "en": "The morning caretaker signs the sheet without looking at you. The third floor is not on the lift panel when you check, and the residents are exactly four, and none of them mentions a floor, and you go home with a child's drawing folded in your coat and no memory of taking it.",
            "bn": "সকালের কেয়ারটেকার তোমার দিকে না তাকিয়ে শিটে সই করে। তুমি দেখতে গেলে তৃতীয় তলা লিফট প্যানেলে নেই, ভাড়াটে ঠিক চারজন, কেউ কোনো তলার কথা বলে না, আর তুমি কোটে ভাঁজ করা শিশুর ছবি নিয়ে বাড়ি যাও, কখন নিলে মনে নেই।"},
    },
}

nodes["ch7_ending_wrong"] = {
    "type": "ending", "room": "records_office",
    "text": {
        "en": "You name the wrong one. The corridor does not argue. It simply keeps them, and the door behind the records desk opens onto a flat that is yours, and the table is set for two, and the second chair is pulled out.\n\nThe lift goes down without you.",
        "bn": "তুমি ভুলজনের নাম বলো। করিডোর তর্ক করে না। সে শুধু তাদের রেখে দেয়, আর রেকর্ড ডেস্কের পেছনের দরজা এমন ফ্ল্যাটে খোলে যা তোমার, টেবিল দুজনের জন্য সাজানো, দ্বিতীয় চেয়ার টানা।\n\nলিফট তোমাকে ছাড়াই নিচে যায়।"},
    "effects": [{"type": "flag", "key": "ch7_outcome_wrong", "value": True},
                {"type": "sanity", "amount": -6}],
    "ending": {
        "id": "ch7_wrong", "unlocks": ["chapter_8"],
        "title": {"en": "No Further Action", "bn": "পরবর্তী পদক্ষেপ নেই"},
        "epilogue": {
            "en": "The housing office closes the file. The resident you named stops answering their door, and the others stop mentioning them, and the third floor is let again to a tenant whose name is written in a hand you almost recognise.",
            "bn": "হাউজিং অফিস ফাইল বন্ধ করে। যার নাম বললে সে দরজা খোলা বন্ধ করে, বাকিরা তার কথা বলা বন্ধ করে, আর তৃতীয় তলা আবার এমন ভাড়াটেকে দেওয়া হয় যার নাম প্রায়-চেনা হাতে লেখা।"},
    },
}

nodes["ch7_ending_silent"] = {
    "type": "ending", "room": "forgotten_floor",
    "text": {
        "en": "You sign the shift sheet, and the sheet accepts it, and the lift takes you down to a lobby where the clock is 05:59 and the rain has stopped.\n\nOn the desk, the ledger is open at a fresh page. The first line is already written: THIRD FLOOR — NOT DISTURBED.",
        "bn": "তুমি শিফট শিটে সই করো, শিট মেনে নেয়, লিফট তোমাকে এমন লবিতে নামায় যেখানে ঘড়ি ০৫:৫৯ আর বৃষ্টি থেমেছে।\n\nডেস্কে খাতা নতুন পাতায় খোলা। প্রথম লাইন আগেই লেখা: তৃতীয় তলা — বিরক্ত করা হয়নি।"},
    "effects": [{"type": "flag", "key": "ch7_outcome_silent", "value": True}],
    "ending": {
        "id": "ch7_silent", "unlocks": ["chapter_8"],
        "title": {"en": "Not Disturbed", "bn": "বিরক্ত করা হয়নি"},
        "epilogue": {
            "en": "You do the job properly for three weeks. The building is quiet. Then the duty sheet asks you to check the third floor again, and you find that you have already ticked it, in your handwriting, every night since.",
            "bn": "তিন সপ্তাহ ঠিকঠাক কাজ করো। বাড়ি চুপ। তারপর ডিউটি শিট আবার তৃতীয় তলা দেখতে বলে, আর দেখো তুমি প্রতিরাতে এটা টিক দিয়েছ, তোমার হাতেই।"},
    },
}

nodes["ch7_ending_ward"] = {
    "type": "ending", "room": "child_bedroom",
    "text": {
        "en": "You take the residents down to the lobby and out through the street door, and they walk into the rain without coats, and none of them looks back, and the building behind you loses one floor the way a body loses heat.\n\nIn the child's room, the window is open, and the bed is empty, and the music box is playing.",
        "bn": "তুমি ভাড়াটেদের নিচে লবিতে নিয়ে রাস্তার দরজা দিয়ে বের করো, তারা কোট ছাড়া বৃষ্টিতে হাঁটে, কেউ পেছনে তাকায় না, আর তোমার পেছনের বাড়ি একটা তলা হারায় শরীর উষ্ণতা হারানোর মতো।\n\nশিশুর ঘরে জানালা খোলা, বিছানা খালি, মিউজিক বক্স বাজছে।"},
    "effects": [{"type": "flag", "key": "ch7_outcome_ward", "value": True},
                {"type": "sanity", "amount": 4}],
    "ending": {
        "id": "ch7_ward", "unlocks": ["chapter_8"],
        "title": {"en": "The Ones Who Left", "bn": "যারা বেরিয়ে গেল"},
        "epilogue": {
            "en": "Four residents leave the building that night and are not reported missing, because the housing office has no record of them. You keep the drawings. In the mornings, the lift stops at a floor that is not there, opens on nobody, and closes again, politely.",
            "bn": "সেই রাতে চারজন ভাড়াটে বাড়ি ছাড়ে, নিখোঁজের রিপোর্ট হয় না, কারণ হাউজিং অফিসে তাদের রেকর্ড নেই। ছবিগুলো তুমি রাখো। সকালে লিফট এমন তলায় থামে যা নেই, কাউকে না পেয়ে খোলে, আবার ভদ্রভাবে বন্ধ হয়।"},
    },
}
