"""Narrative content for Chapter 10 — definitive endings (Phase 8 continuation)."""

CHAPTER = {
    "chapter": "chapter_10",
    "title": "The Last Watch",
    "start": "ch10_arrive_default",
    "start_room": "origin_core",
    "clock": "07:30",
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

# Entry routes
nodes["ch10_arrive_map"] = N(
    "07:30. You come back through the morning with the map and the signatures and the cold still on your skin. The lobby clock has stopped at 07:30, and the corridor beyond the clock face is open.",
    "০৭:৩০। ম্যাপ, সই, আর চামড়ায় এখনও ঠান্ডা নিয়ে সকালে ফিরে আসো। লবির ঘড়ি ০৭:৩০-এ থেমে, আর ঘড়ির ডায়ালের ওপারের করিডোর খোলা।",
    room="origin_core", clock="07:30", checkpoint=True,
    effects=[{"type": "flag", "key": "ch10_entered", "value": True}],
    next="ch10_core_intro")
nodes["ch10_arrive_sign"] = N(
    "07:30. You signed the book, and the building signed back. The clock has stopped, and the corridor beyond the clock face is open, and it is yours now.",
    "০৭:৩০। বইয়ে সই করেছ, আর বাড়ি ফেরত সই করেছে। ঘড়ি থেমে, ঘড়ির ডায়ালের ওপারের করিডোর খোলা, আর এখন তা তোমার।",
    room="origin_core", clock="07:30", checkpoint=True,
    effects=[{"type": "flag", "key": "ch10_entered", "value": True},
             {"type": "entity_stage", "stage": 4}],
    next="ch10_core_intro")
nodes["ch10_arrive_refuse"] = N(
    "07:30. You refused the book, and the building kept it open. The clock has stopped, and the corridor beyond the clock face is open, and the book is still waiting.",
    "০৭:৩০। বই প্রত্যাখ্যান করেছ, আর বাড়ি খোলা রেখেছে। ঘড়ি থেমে, ঘড়ির ডায়ালের ওপারের করিডোর খোলা, আর বই এখনও অপেক্ষা করছে।",
    room="origin_core", clock="07:30", checkpoint=True,
    effects=[{"type": "flag", "key": "ch10_entered", "value": True},
             {"type": "sanity", "amount": 5}],
    next="ch10_core_intro")
nodes["ch10_arrive_witness"] = N(
    "07:30. You witnessed the building, and the watch ended. The clock has stopped, and the corridor beyond the clock face is open, and the silence is not empty.",
    "০৭:৩০। বাড়ির সাক্ষ্য দিয়েছ, আর দেখা শেষ হয়েছে। ঘড়ি থেমে, ঘড়ির ডায়ালের ওপারের করিডোর খোলা, আর নীরবতা ফাঁকা নয়।",
    room="origin_core", clock="07:30", checkpoint=True,
    effects=[{"type": "flag", "key": "ch10_entered", "value": True},
             {"type": "intensity", "level": 3}],
    next="ch10_core_intro")
nodes["ch10_arrive_leave"] = N(
    "07:30. You left, and the building kept its witness. The clock has stopped, and the corridor beyond the clock face is open, and the shift is not over.",
    "০৭:৩০। চলে গিয়েছ, আর বাড়ি তার সাক্ষী রেখেছে। ঘড়ি থেমে, ঘড়ির ডায়ালের ওপারের করিডোর খোলা, আর শিফট শেষ নয়।",
    room="origin_core", clock="07:30", checkpoint=True,
    effects=[{"type": "flag", "key": "ch10_entered", "value": True}],
    next="ch10_core_intro")
nodes["ch10_arrive_default"] = N(
    "07:30. The shift sheet is finished. The clock has stopped at 07:30, and the corridor beyond the clock face is open, and the building is waiting.",
    "০৭:৩০। শিফট শিট শেষ। ঘড়ি ০৭:৩০-এ থেমে, ঘড়ির ডায়ালের ওপারের করিডোর খোলা, আর বাড়ি অপেক্ষা করছে।",
    room="origin_core", clock="07:30", checkpoint=True,
    effects=[{"type": "flag", "key": "ch10_entered", "value": True}],
    next="ch10_core_intro")

# Origin core
nodes["ch10_core_intro"] = N(
    "Beyond the clock face is the origin core: a circular room with no windows, lit by the building's own light, and in the centre a stone plinth with a single iron ring set into it.\\\\n\\\\nAround the plinth, in a circle, the forty-one names. On the floor, forty-one marks, in no alphabet. The building is not a building. It is a mouth, and the mouth has been open for fifty years, and you are the one who is finally close enough to see inside it.",
    "ঘড়ির ডায়ালের ওপারে অরিজিন কোর: কোনো জানালা নেই এমন একটা গোল ঘর, বাড়ির নিজের আলোয় আলোকিত, আর মাঝখানে একটা পাথরের প্লিন্থ, তাতে একটা ইস্পাতের রিং বসানো।\\\\n\\\\nপ্লিন্থের চারপাশে গোল করে একচল্লিশটা নাম। মেঝেতে একচল্লিশটা দাগ, কোনো বর্ণমালায় নয়। বাড়ি বাড়ি নয়। এটা একটা মুখ, আর মুখটা পঞ্চাশ বছর ধরে খোলা, আর তুমিই একমাত্র যে এত কাছে এসে ভেতরটা দেখতে পেরেছ।",
    room="origin_core",
    choices=[
        C("Read the names.", "নামগুলো পড়ো।", "ch10_names"),
        C("Touch the iron ring.", "ইস্পাতের রিং ছোঁও।", "ch10_ring"),
        C("Look at the marks.", "দাগগুলো দেখো।", "ch10_marks"),
        C("Go to the threshold.", "থ্রেশহোল্ডে যাও।", "ch10_threshold_intro"),
    ])

nodes["ch10_names"] = N(
    "The names are the caretakers. C-01 to C-40, and then C-04 again, over and over, in a hand that is yours and not yours.\\\\n\\\\nC-04 is not a number. It is a door.",
    "নামগুলো কেয়ারটেকারদের। সি-০১ থেকে সি-৪০, আর তারপর সি-০৪ আবার, বারবার, তোমার হাতের আর তোমার নয় এমন হাতে।\\\\n\\\\nসি-০৪ নম্বর নয়। এটা একটা দরজা।",
    room="origin_core",
    effects=[{"type": "evidence", "id": "ch10_names"}],
    next="ch10_core_intro")

nodes["ch10_ring"] = N(
    "The ring is warm, and it hums, and when you touch it the building breathes in, and you breathe in with it, and for a moment you are the same thing.\\\\n\\\\nYou let go. The ring keeps humming. The building keeps breathing. You are no longer the same thing, but you remember being it.",
    "রিং উষ্ণ, আর গুনগুন করে, আর তুমি ছোঁলে বাড়ি শ্বাস টানে, আর তুমি তার সঙ্গে শ্বাস টানো, আর এক মুহূর্তে তোমরা একই জিনিস।\\\\n\\\\nছেড়ে দাও। রিং গুনগুন করতে থাকে। বাড়ি শ্বাস নিতে থাকে। তোমরা আর একই জিনিস নয়, কিন্তু ছিলে তা মনে আছে।",
    room="origin_core",
    effects=[{"type": "psych", "amount": 2}, {"type": "sanity", "amount": -2}],
    next="ch10_core_intro")

nodes["ch10_marks"] = N(
    "The marks are not writing. They are teeth. Forty-one teeth, set into the floor, and the floor is the jaw, and the jaw is the building, and the building has been chewing for fifty years on the same meal: the watch.\\\\n\\\\nYou are not the meal. You are the thing the meal is for.",
    "দাগগুলো লেখা নয়। এগুলো দাঁত। একচল্লিশটা দাঁত, মেঝেতে বসানো, আর মেঝেটা চোয়াল, আর চোয়ালটা বাড়ি, আর বাড়ি পঞ্চাশ বছর ধরে একই খাবার চিবাচ্ছে: দেখা।\\\\n\\\\nতুমি খাবার নও। তুমি সেই জিনিস যার জন্য খাবার।",
    room="origin_core",
    effects=[{"type": "evidence", "id": "ch10_marks"}],
    next="ch10_core_intro")

# Threshold
nodes["ch10_threshold_intro"] = N(
    "The threshold is a door with no frame, standing in the middle of the room, and beyond it is the building as it was before it was a building: a field, a stone, a single tree, and a sky that is not a sky.\\\\n\\\\nOn the stone, in the same hand, the first line: THE WATCH BEGINS WHEN THE WITNESS OPENS THE DOOR. THE DOOR IS OPEN.",
    "থ্রেশহোল্ড একটা দরজা যার ফ্রেম নেই, ঘরের মাঝখানে দাঁড়িয়ে, আর তার ওপারে বাড়ি যা ছিল বাড়ি হওয়ার আগে: একটা মাঠ, একটা পাথর, একটা গাছ, আর আকাশ যা আকাশ নয়।\\\\n\\\\nপাথরে, একই হাতে, প্রথম লাইন: সাক্ষী দরজা খুললে দেখা শুরু। দরজা খোলা।",
    room="final_threshold",
    choices=[
        C("Step through.", "পার হও।", "ch10_step"),
        C("Stay and read the stone.", "থেকে পাথর পড়ো।", "ch10_stone_read"),
        C("Go back to the core.", "কোরে ফিরে যাও।", "ch10_core_intro"),
    ])

nodes["ch10_stone_read"] = N(
    "The stone has more lines, in the same hand, in the same order, for fifty years.\\\\n\\\\nTHE WATCHER IS THE WATCHED. THE WATCHED IS THE WATCHER. THE DOOR IS THE MOUTH. THE MOUTH IS THE BUILDING. THE BUILDING IS THE WATCH. THE WATCH IS YOU.",
    "পাথরে আরও লাইন, একই হাতে, একই ক্রমে, পঞ্চাশ বছর।\\\\n\\\\nদেখন দেখা হয়। দেখা দেখন। দরজা মুখ। মুখ বাড়ি। বাড়ি দেখা। দেখা তুমি।",
    room="final_threshold",
    effects=[{"type": "evidence", "id": "ch10_stone"}],
    next="ch10_threshold_intro")

nodes["ch10_step"] = N(
    "You step through. The field is cold and the tree is bare and the sky is the colour of a screen that is on but showing nothing.\\\\n\\\\nIn the tree, a single leaf, and the leaf is a door, and the door is open, and beyond it is the building again, and the building is you.",
    "পার হও। মাঠ ঠান্ডা, গাছ নগ্ন, আকাশ এমন রং যেন স্ক্রিন চালু কিন্তু কিছু দেখাচ্ছে না।\\\\n\\\\nগাছে একটা পাতা, আর পাতাটা একটা দরজা, আর দরজাটা খোলা, আর তার ওপারে আবার বাড়ি, আর বাড়িটা তুমি।",
    room="final_threshold",
    effects=[{"type": "psych", "amount": 3}, {"type": "intensity", "level": 4}],
    next="ch10_witness_origin")

# Witness origin
nodes["ch10_witness_origin"] = N(
    "You are in the room behind the room behind the clock. There is no furniture, no clock, no desk. There is only the book, open on the floor, and the pen, and the forty-one signatures on the walls, and you.\\\\n\\\\nThe book is open to a blank page, and the pen is warm, and the building is breathing, and the building is you, and you are the watch.",
    "তুমি ঘড়ির পেছনের ঘরের পেছনের ঘরে। আসবাব নেই, ঘড়ি নেই, ডেস্ক নেই। শুধু বই, মেঝেতে খোলা, আর কলম, আর দেয়ালে একচল্লিশটা সই, আর তুমি।\\\\n\\\\nবই খোলা একটা ফাঁকা পাতায়, কলম উষ্ণ, বাড়ি শ্বাস নিচ্ছে, আর বাড়ি তুমি, আর তুমি দেখা।",
    room="witness_origin",
    choices=[
        C("Sign the book.", "বইয়ে সই করো।", "ch10_ending_sign"),
        C("Refuse and stay unsigned.", "অসই করে থেকে যাও।", "ch10_ending_refuse"),
        C("Speak the building's name.", "বাড়ির নাম বলো।", "ch10_ending_true"),
        C("Walk out through the threshold.", "থ্রেশহোল্ড দিয়ে বের হও।", "ch10_ending_escape"),
        C("Give yourself to the building.", "নিজেকে বাড়িকে দাও।", "ch10_ending_sacrifice"),
        C("Close the book and sleep.", "বই বন্ধ করে ঘুমাও।", "ch10_ending_forgotten"),
        C("Forget. Let the watch reset.", "ভুলে যাও। দেখা রিসেট করো।", "ch10_ending_forgotten"),
        C("Look for the secret.", "গোপনটা খোঁজো।", "ch10_secret_check"),
    ])

# Endings
nodes["ch10_ending_true"] = N(
    "You sign, and you speak, and you walk out, and you remember. The building closes behind you, and the morning is ordinary, and the street is real, and the clock in the lobby ticks again for the first time in fifty years.\\\\n\\\\nYou are not the watcher. You are not the watched. You are the one who saw, and the seeing is done, and the morning is yours.",
    "সই করো, আর বলো, আর বের হও, আর মনে রাখো। বাড়ি পেছনে বন্ধ হয়, সকাল সাধারণ, রাস্তা প্রকৃত, আর লবির ঘড়ি পঞ্চাশ বছরে প্রথমবার টিক করে।\\\\n\\\\nতুমি দেখনা। তুমি দেখা নও। তুমি সেই যে দেখেছ, আর দেখা শেষ, আর সকাল তোমার।",
    room="witness_origin",
    ending={"id": "ch10_true", "title": {"en": "True Ending", "bn": "সত্য এন্ডিং"},
            "text": {"en": "You saw, and the seeing is done, and the morning is yours.", "bn": "তুমি দেখেছ, আর দেখা শেষ, আর সকাল তোমার।"},
            "unlocks": [], "set": {"ch10_outcome_true": True}})

nodes["ch10_ending_sign"] = N(
    "You sign. The pen becomes yours, and the book closes, and the building is quiet in a way it has never been quiet.\\\\n\\\\nYou are the new witness. The watch continues, but it is yours now, and the building breathes with you.",
    "সই করো। কলম তোমার হয়, বই বন্ধ হয়, আর বাড়ি এমন চুপ যা কখনও ছিল না।\\\\n\\\\nতুমি নতুন সাক্ষী। দেখা চলতে থাকে, কিন্তু এখন তা তোমার, আর বাড়ি তোমার সঙ্গে শ্বাস নেয়।",
    room="witness_origin",
    ending={"id": "ch10_entity", "title": {"en": "Entity Ending", "bn": "এন্টিটি এন্ডিং"},
            "text": {"en": "You become the new witness. The watch is yours.", "bn": "তুমি নতুন সাক্ষী। দেখা তোমার।"},
            "unlocks": [], "set": {"ch10_outcome_entity": True}})

nodes["ch10_ending_refuse"] = N(
    "You refuse. The book stays open, and the building does not close it.\\\\n\\\\nThe watch continues. The clock does not move. You are still the witness, and the watching is not over, and it will not be over until you decide it is.",
    "প্রত্যাখ্যান করো। বই খোলা থাকে, বাড়ি বন্ধ করে না।\\\\n\\\\nদেখা চলতে থাকে। ঘড়ি নড়ে না। তুমি এখনও সাক্ষী, আর দেখা শেষ নয়, আর তুমি সিদ্ধান্ত না নেওয়া পর্যন্ত শেষ হবে না।",
    room="witness_origin",
    ending={"id": "ch10_eternal", "title": {"en": "Eternal Night Ending", "bn": "চিরন্তন রাত এন্ডিং"},
            "text": {"en": "The watch continues. The clock does not move.", "bn": "দেখা চলতে থাকে। ঘড়ি নড়ে না।"},
            "unlocks": [], "set": {"ch10_outcome_eternal": True}})

nodes["ch10_ending_escape"] = N(
    "You walk out through the threshold. The field is cold and the tree is bare and the sky is the colour of a screen that is on but showing nothing.\\\\n\\\\nYou do not look back. The building does not ask you to. The street is real, and the morning is real, and you are out.",
    "থ্রেশহোল্ড দিয়ে বের হও। মাঠ ঠান্ডা, গাছ নগ্ন, আকাশ এমন রং যেন স্ক্রিন চালু কিন্তু কিছু দেখাচ্ছে না।\\\\n\\\\nপেছনে তাকাও না। বাড়ি তোমাকে তাকাতে বলে না। রাস্তা প্রকৃত, সকাল প্রকৃত, আর তুমি বাইরে।",
    room="final_threshold",
    ending={"id": "ch10_escape", "title": {"en": "Escape Ending", "bn": "পালানো এন্ডিং"},
            "text": {"en": "You walk out. The street is real, and the morning is real.", "bn": "বের হও। রাস্তা প্রকৃত, সকাল প্রকৃত।"},
            "unlocks": [], "set": {"ch10_outcome_escape": True}})

nodes["ch10_ending_sacrifice"] = N(
    "You give yourself to the building. The ring closes around you, and the building breathes in, and you breathe in with it, and you are the same thing now, and you will be the same thing forever.\\\\n\\\\nThe watch continues. The watcher is the watched. The watched is the watcher. You are the building, and the building is you.",
    "নিজেকে বাড়িকে দাও। রিং তোমাকে ঘিরে বন্ধ হয়, বাড়ি শ্বাস টানে, তুমি তার সঙ্গে শ্বাস টানো, আর তোমরা এখন একই জিনিস, আর চিরকাল একই জিনিস থাকবে।\\\\n\\\\nদেখা চলতে থাকে। দেখন দেখা হয়। দেখা দেখন। তুমি বাড়ি, আর বাড়ি তুমি।",
    room="witness_origin",
    ending={"id": "ch10_sacrifice", "title": {"en": "Sacrifice Ending", "bn": "ত্যাগ এন্ডিং"},
            "text": {"en": "You become the building. The watch continues forever.", "bn": "তুমি বাড়ি হয়ে যাও। দেখা চিরকাল চলতে থাকে।"},
            "unlocks": [], "set": {"ch10_outcome_sacrifice": True}})

nodes["ch10_ending_forgotten"] = N(
    "You let the watch reset. The names on the wall fade. The marks on the floor smooth. The book closes and opens to a blank page, and your name is the first new signature, and you do not remember why.\\\\n\\\\nThe shift begins again. The clock moves. The morning comes. You are the witness, and you do not know it.",
    "দেখা রিসেট করো। দেয়ালের নামগুলো মলিন। মেঝের দাগগুলো মসৃণ। বই বন্ধ হয় আর ফাঁকা পাতায় খোলে, আর তোমার নাম প্রথম নতুন সই, আর কেন তা মনে নেই।\\\\n\\\\nশিফট আবার শুরু। ঘড়ি নড়ে। সকাল আসে। তুমি সাক্ষী, আর জানো না।",
    room="witness_origin",
    ending={"id": "ch10_forgotten", "title": {"en": "Eternal Night Ending", "bn": "চিরন্তন রাত এন্ডিং"},
            "text": {"en": "The watch resets. You are the witness, and you do not know it.", "bn": "দেখা রিসেট। তুমি সাক্ষী, আর জানো না।"},
            "unlocks": [], "set": {"ch10_outcome_eternal": True}})

# Secret ending check
nodes["ch10_secret_check"] = N(
    "You look for the secret. The book has a loose page, and behind it, a name you have not seen: not C-04, but a name, a real name, and a date, and the date is today.\\\\n\\\\nThe secret is not hidden. It is just not written in the book. It is written in the building, and the building is you, and you have always known.",
    "গোপনটা খোঁজো। বইয়ে একটা ঢিলা পাতা, আর তার পেছনে একটা নাম যা দেখোনি: সি-০৪ নয়, একটা নাম, প্রকৃত নাম, আর একটা তারিখ, আর তারিখটা আজ।\\\\n\\\\nগোপনটা লুকানো নয়। শুধু বইয়ে লেখা নয়। এটা বাড়িতে লেখা, আর বাড়ি তুমি, আর তুমি সবসময় জানতে।",
    room="witness_origin",
    choices=[
        C("Speak the name.", "নামটা বলো।", "ch10_ending_secret"),
        C("Go back.", "ফিরে যাও।", "ch10_witness_origin"),
    ])

nodes["ch10_ending_secret"] = N(
    "You speak the name. The building hears it, and the building is the name, and the name is you, and the watch is over, and the morning is yours, and the book closes, and the clock ticks, and the building is just a building again, and you walk out, and you do not look back, and you do not need to.\\\\n\\\\nThis is the secret: the building was never watching you. You were always the one watching, and the watching was love, and the love is done.",
    "নামটা বলো। বাড়ি শোনে, আর বাড়ি নাম, আর নাম তুমি, আর দেখা শেষ, আর সকাল তোমার, আর বই বন্ধ, আর ঘড়ি টিক, আর বাড়ি আবার শুধু বাড়ি, আর তুমি বের হও, আর পেছনে তাকাও না, আর দরকার নেই।\\\\n\\\\nএটাই গোপন: বাড়ি কখনও তোমাকে দেখেনি। তুমিই সবসময় দেখছিলে, আর দেখাটা ভালোবাসা ছিল, আর ভালোবাসা শেষ।",
    room="witness_origin",
    ending={"id": "ch10_secret", "title": {"en": "Secret Ending", "bn": "গোপন এন্ডিং"},
            "text": {"en": "The building was never watching you. You were always the one watching, and the watching was love.", "bn": "বাড়ি কখনও তোমাকে দেখেনি। তুমিই সবসময় দেখছিলে, আর দেখাটা ভালোবাসা ছিল।"},
            "unlocks": [], "set": {"ch10_outcome_secret": True}})

# Extra investigation nodes for reachability/substance
EXTRA = {
 "ch10_core_note": ("A note on the plinth, in your hand: THE WATCH IS NOT A PUNISHMENT. IT IS A PROMISE.", "প্লিন্থে নোট, তোমার হাতে: দেখা শাস্তি নয়। এটা প্রতিশ্রুতি।"),
 "ch10_core_light": ("The light in the core is not electric. It is the building remembering every night it has ever had.", "কোরের আলো বিদ্যুৎ নয়। এটা বাড়ি তার প্রতিটা রাত মনে রাখা।"),
 "ch10_core_sound": ("You can hear the building breathing, and under the breathing, a heartbeat, and under the heartbeat, your own.", "বাড়ির শ্বাস শোনা যায়, আর শ্বাসের নিচে হৃদস্পন্দন, আর হৃদস্পন্দনের নিচে তোমার নিজের।"),
 "ch10_threshold_field": ("The field beyond the threshold smells of rain that has not fallen yet.", "থ্রেশহোল্ডের ওপারের মাঠে এমন বৃষ্টির গন্ধ যা এখনও পড়েনি।"),
 "ch10_threshold_tree": ("The tree has one leaf, and the leaf is green, and the green is the colour of the clock face at 07:30.", "গাছে একটা পাতা, আর পাতাটা সবুজ, আর সবুজটা ঘড়ির ডায়াল ০৭:৩০-এর রং।"),
 "ch10_origin_silence": ("The origin room is silent, and the silence is full, and the fullness is the building's love for the night.", "অরিজিন রুম নীরব, আর নীরবতা পূর্ণ, আর পূর্ণতা বাড়ির রাতের প্রতি ভালোবাসা।"),
 "ch10_origin_book": ("The book is open, and the pages are blank, and the blankness is not empty. It is waiting for a name.", "বই খোলা, পাতা ফাঁকা, আর ফাঁকা ফাঁকা নয়। এটা একটা নামের অপেক্ষায়।"),
 "ch10_origin_pen": ("The pen is warm, and the warmth is yours, and it has always been yours.", "কলম উষ্ণ, আর উষ্ণতা তোমার, আর সবসময় তোমার ছিল।"),
 "ch10_final_morning": ("The morning is coming. The clock is ticking. The building is breathing. You are the watch, and the watch is almost over.", "সকাল আসছে। ঘড়ি টিক করছে। বাড়ি শ্বাস নিচ্ছে। তুমি দেখা, আর দেখা প্রায় শেষ।"),
 "ch10_final_choice": ("The building does not choose for you. It never has. It only watches, and waits, and loves the night you are giving it.", "বাড়ি তোমার জন্য বেছে নেয় না। কখনও নেয়নি। এটা শুধু দেখে, আর অপেক্ষা করে, আর তুমি যে রাত দিচ্ছ তা ভালোবাসে।"),
}
for nid, (en, bn) in EXTRA.items():
    nodes[nid] = N(en, bn, room="origin_core", next="ch10_core_intro")

# Wire extras into graph
for nid in ("ch10_core_note", "ch10_core_light", "ch10_core_sound"):
    nodes["ch10_core_intro"]["choices"].append(C("Look again.", "আবার দেখো।", nid))
for nid in ("ch10_threshold_field", "ch10_threshold_tree"):
    nodes["ch10_threshold_intro"]["choices"].append(C("Look again.", "আবার দেখো।", nid))
for nid in ("ch10_origin_silence", "ch10_origin_book", "ch10_origin_pen"):
    nodes["ch10_witness_origin"]["choices"].append(C("Look again.", "আবার দেখো।", nid))
nodes["ch10_witness_origin"]["choices"].append(C("Take stock.", "হিসাব নাও।", "ch10_final_morning"))
nodes["ch10_final_morning"] = N(EXTRA["ch10_final_morning"][0], EXTRA["ch10_final_morning"][1], room="witness_origin", next="ch10_witness_origin")
# fix the duplicate N call above (redefine properly)
nodes["ch10_final_morning"] = N("The morning is coming. The clock is ticking. The building is breathing. You are the watch, and the watch is almost over.", "সকাল আসছে। ঘড়ি টিক করছে। বাড়ি শ্বাস নিচ্ছে। তুমি দেখা, আর দেখা প্রায় শেষ।", room="witness_origin", next="ch10_witness_origin")
nodes["ch10_final_choice"] = N("The building does not choose for you. It never has. It only watches, and waits, and loves the night you are giving it.", "বাড়ি তোমার জন্য বেছে নেয় না। কখনও নেয়নি। এটা শুধু দেখে, আর অপেক্ষা করে, আর তুমি যে রাত দিচ্ছ তা ভালোবাসে।", room="witness_origin", next="ch10_witness_origin")
nodes["ch10_witness_origin"]["choices"].append(C("Take stock.", "হিসাব নাও।", "ch10_final_choice"))

# Note: ch10_true ending is reached via ch10_ending_witness or ch10_ending_true alias; keep both
# Make ch10_ending_true reachable
nodes["ch10_witness_origin"]["choices"].append(C("Sign and speak and walk out.", "সই করো আর বলো আর বের হও।", "ch10_ending_true"))

# Ensure endings have no next
for eid in ("ch10_ending_true", "ch10_ending_sign", "ch10_ending_refuse", "ch10_ending_witness",
            "ch10_ending_escape", "ch10_ending_sacrifice", "ch10_ending_eternal",
            "ch10_ending_forgotten", "ch10_ending_secret"):
    if eid in nodes and "next" in nodes[eid]:
        del nodes[eid]["next"]
CHAPTER["nodes"] = nodes