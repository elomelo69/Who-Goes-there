"""Additional investigation nodes for Chapters 6-8 (attached to existing hubs)."""

def N(en, bn, room, nxt):
    return {"text": {"en": en, "bn": bn}, "room": room, "next": nxt}

CH6 = {
    "ch6_ladder": N(
        "The ladder has eleven rungs and four of them are painted with heights, the way a door frame is marked for a child.\n\nThe highest mark is at one metre twelve, dated 1974, and the paint on it is newer than the ladder.",
        "মইটায় এগারোটা ধাপ, চারটায় উচ্চতা লেখা, যেমন দরজার ফ্রেমে শিশুর জন্য দাগ দেওয়া হয়।\n\nসবচেয়ে উঁচু দাগ এক মিটার বারো সেন্টিমিটারে, তারিখ ১৯৭৪, আর তার রঙ মইয়ের চেয়ে নতুন।",
        "basement_plant_stair", "ch6_stair_intro"),
    "ch6_stair_draught": N(
        "A draught comes up the stair from below, warm and steady, and it smells of dust and cooked rice.\n\nThe plant room above smells of wet concrete. The stair is breathing something else.",
        "নিচ থেকে সিঁড়ি বেয়ে উষ্ণ, স্থির বাতাস আসে, গন্ধে ধুলো আর রান্না করা ভাত।\n\nওপরের প্ল্যান্ট রুমে ভেজা কংক্রিটের গন্ধ। সিঁড়ি অন্য কিছু নিশ্বাস নিচ্ছে।",
        "basement_plant_stair", "ch6_stair_intro"),
    "ch6_door_numbers": N(
        "Someone has counted the doors in the corridor in pencil beside the waterline: seven. Beneath it, in a different hand: ELEVEN. Beneath that, in the first hand again: seven.\n\nThe pencil is still sharp.",
        "কেউ পানির দাগের পাশে পেনসিলে করিডোরের দরজা গুনেছে: সাত। নিচে অন্য হাতে: এগারো। তার নিচে আবার প্রথম হাতে: সাত।\n\nপেনসিলটা এখনও ধারালো।",
        "flooded_corridor", "ch6_flood_gate"),
    "ch6_drain_grate": N(
        "The drain grate is bolted from underneath. Through the slots you can see a second corridor, dry, with the lights on and a mop leaning against the wall where no one has mopped.\n\nWhen you look again it is a drain.",
        "ড্রেনের গ্রেট নিচ থেকে বোল্ট করা। ফাঁক দিয়ে দেখা যায় দ্বিতীয় করিডোর, শুকনো, বাতি জ্বলছে, দেয়ালে মপ ঠেসানো, যা কেউ মোছেনি।\n\nআবার তাকালে ওটা শুধু ড্রেন।",
        "flooded_corridor", "ch6_flood_gate"),
    "ch6_gen_plate": N(
        "The maker's plate is bolted over an older plate. Under the rust, the older one gives the same serial number and a date eleven years before the generator was installed.\n\nThe unit has been here longer than the room.",
        "নির্মাতার প্লেট আরেকটা পুরোনো প্লেটের ওপর বোল্ট করা। মরচের নিচে পুরোনোটায় একই সিরিয়াল নম্বর আর জেনারেটর বসানোর এগারো বছর আগের তারিখ।\n\nইউনিটটা ঘরটার চেয়ে বেশি দিন এখানে।",
        "generator_room", "ch6_generator_door"),
    "ch6_store_shelves": N(
        "The shelves are labelled by floor and flat, every label in the same hand, and the last shelf is labelled 4A.\n\nIt is empty except for a folded blanket, still warm, and a glass of water with the ring of the glass already dried into the wood.",
        "তাকগুলো তলা আর ফ্ল্যাট অনুযায়ী লেবেল করা, প্রতিটা লেবেল একই হাতে, শেষ তাকের লেবেল ৪এ।\n\nতাতে শুধু একটা ভাঁজ করা কম্বল, এখনও উষ্ণ, আর এক গ্লাস পানি, গ্লাসের দাগ কাঠে শুকিয়ে গেছে।",
        "underground_store", "ch6_store_door"),
    "ch6_office_calendar": N(
        "A wall calendar for 1974, open at July. Every day of the month is crossed out except the last, which is circled, and beside it: THE LEVEL STAYS SHUT.\n\nThe page has been turned back to July many times; the paper is worn white at the corner.",
        "১৯৭৪ সালের দেয়াল ক্যালেন্ডার, জুলাইয়ে খোলা। মাসের প্রতিটা দিন কাটা, শেষটা বৃত্তাকার, পাশে: লেভেল বন্ধ থাকবে।\n\nপাতাটা বহুবার জুলাইয়ে ফিরিয়ে খোলা হয়েছে; কোণা সাদা হয়ে গেছে।",
        "maintenance_office", "ch6_office_door"),
    "ch6_tunnel_air": N(
        "You hold a lighter at the pressure door and the flame leans towards the hinge, steady, as if the tunnel is drawing air from this side.\n\nThe tunnel has been sealed since 1974. Something in it is still breathing.",
        "প্রেশার ডোরে লাইটার ধরে রাখো, শিখা হিঞ্জের দিকে হেলে, স্থিরভাবে, যেন টানেল এই দিক থেকে বাতাস টানছে।\n\nটানেল ১৯৭৪ থেকে সিল। তার ভেতরে কিছু এখনও নিশ্বাস নিচ্ছে।",
        "sealed_tunnel", "ch6_tunnel_door"),
}

CH7 = {
    "ch7_lift_inside": N(
        "The lift car has a mirror on three walls. In the mirror, the panel has five buttons; in the car, four.\n\nYou watch the fifth button appear in the reflection, lit, and stay lit.",
        "লিফটের তিন দেয়ালে আয়না। আয়নায় প্যানেলে পাঁচটা বোতাম; লিফটে চারটে।\n\nপ্রতিফলনে পঞ্চম বোতাম জ্বলে ওঠে, জ্বলেই থাকে।",
        "forgotten_floor", "ch7_floor_intro"),
    "ch7_landing_salt": N(
        "There is salt on the landing, swept into the corner in a line, the way it is put down against damp.\n\nSalt does not stop damp on a third floor. It stops something else, if you believe the old caretaker's note in the lift.",
        "ল্যান্ডিংয়ে লবণ, কোণে সরু লাইনে ঝাঁট দেওয়া, যেমন স্যাঁতসেঁতে রোধে দেওয়া হয়।\n\nতৃতীয় তলায় লবণ স্যাঁতসেঁতে থামায় না। লিফটে কেয়ারটেকারের পুরোনো নোট বিশ্বাস করলে অন্য কিছু থামায়।",
        "forgotten_floor", "ch7_floor_intro"),
    "ch7_flat_door_marks": N(
        "The door frame has eleven height marks, each with a year beside it, and every year is 1974.\n\nEleven marks, one child, one year that will not move on.",
        "দরজার ফ্রেমে এগারোটা উচ্চতার দাগ, প্রতিটার পাশে বছর, প্রতিটা বছর ১৯৭৪।\n\nএগারোটা দাগ, একজন শিশু, এমন এক বছর যা এগোয় না।",
        "old_caretaker_flat", "ch7_flat_inside"),
    "ch7_kettle": N(
        "The kettle is warm. Two cups are set out, one cracked and one new, and the new one has a chip on the rim in exactly the same place.\n\nThe kettle clicks off while you are looking at it.",
        "কেটলি উষ্ণ। দুই কাপ রাখা, একটা ফাটা, একটা নতুন, আর নতুনটার কিনারায় ঠিক একই জায়গায় ফাটা।\n\nতাকিয়ে থাকতেই কেটলি ক্লিক করে বন্ধ হয়।",
        "old_caretaker_flat", "ch7_flat_inside"),
    "ch7_records_light": N(
        "The strip light over the cabinets comes on a second before you touch the switch, and goes off a second after you take your hand away.\n\nIn the second of light, the cabinet drawers are open. In the dark, they are closed.",
        "ক্যাবিনেটের ওপরের স্ট্রিপ লাইট সুইচ ছোঁয়ার এক সেকেন্ড আগে জ্বলে, হাত সরানোর এক সেকেন্ড পরে নেভে।\n\nআলোর সেই সেকেন্ডে দেরাজগুলো খোলা। অন্ধকারে বন্ধ।",
        "records_office", "ch7_records_door"),
    "ch7_records_mould": N(
        "Mould on the lower shelves makes a shape like a hand, fingers spread, and the shape has been wiped at and grown back around the wipe marks.\n\nThe damage report underneath is dated last month, signed with your number.",
        "নিচের তাকের ছাঁচ হাতের মতো আকৃতি করেছে, আঙুল ছড়ানো, আর আকৃতিটা মুছে ফেলার চেষ্টা করা হয়েছে, মুছনের দাগের চারপাশে আবার জন্মেছে।\n\nনিচের ড্যামেজ রিপোর্ট গত মাসের, তোমার নম্বরে সই।",
        "records_office", "ch7_records_door"),
    "ch7_communal_photo": N(
        "A framed photograph of this room in 1974: eleven people at the table, one standing, and one chair empty at the end with a coat over the back.\n\nThe coat is the red one from the store.",
        "১৯৭৪-এ এই ঘরের ফ্রেম করা ছবি: টেবিলে এগারো জন, একজন দাঁড়িয়ে, শেষ মাথায় একটা চেয়ার খালি, পিঠে কোট।\n\nকোটটা স্টোরের সেই লালটা।",
        "communal_room", "ch7_communal"),
    "ch7_child_shoes": N(
        "Two shoes by the bed, side by side, wet with lime and drying in a room where nothing has dried for fifty years.\n\nThe laces are tied. Nobody takes off tied shoes.",
        "বিছানার পাশে দুটো জুতা, পাশাপাশি, চুনে ভেজা, এমন ঘরে শুকোচ্ছে যেখানে পঞ্চাশ বছর কিছু শোকেনি।\n\nফিতা বাঁধা। কেউ ফিতা বাঁধা জুতা খোলে না।",
        "child_bedroom", "ch7_child_room"),
}

CH8 = {
    "ch8_door_count_again": N(
        "You count the doors again, out loud, touching each one. Seven.\n\nBehind you, a door closes that you did not open, and when you turn round the count is eleven and the corridor is longer by four doors.",
        "আবার দরজা গোনো, শব্দ করে, একটা একটা ছুঁয়ে। সাত।\n\nপেছনে এমন দরজা বন্ধ হয় যা তুমি খোলোনি, ঘুরে দাঁড়ালে গোনা এগারো, করিডোর চার দরজা লম্বা।",
        "endless_corridor", "ch8_corridor_intro"),
    "ch8_clock_back": N(
        "The clock has no hands and it is still ticking. You put your ear to it: the tick is your own pulse, at the speed of a pulse that has just climbed a stair.\n\nWhen you step back, it is a clock again.",
        "ঘড়ির কাঁটা নেই, তবু টিকটিক করছে। কান পাতো: টিকটা তোমার নিজের নাড়ি, এইমাত্র সিঁড়ি ওঠা নাড়ির গতি।\n\nসরে গেলে আবার ঘড়ি।",
        "endless_corridor", "ch8_corridor_intro"),
    "ch8_stair_echo": N(
        "Your footsteps come back from below one landing late, then two, then not at all, and then from above.\n\nYou have not moved.",
        "তোমার পায়ের শব্দ নিচ থেকে ফিরে আসে এক ল্যান্ডিং দেরিতে, তারপর দুই, তারপর একেবারেই না, তারপর ওপর থেকে।\n\nতুমি নড়োনি।",
        "repeating_stair", "ch8_stair_intro"),
    "ch8_landing_rain": N(
        "Rain runs down the outside of the landing window. The window faces the light well.\n\nThe light well has no sky, and the rain is going up.",
        "ল্যান্ডিংয়ের জানালার বাইরে বৃষ্টি নামছে। জানালাটা আলোক কূপের দিকে।\n\nআলোক কূপে আকাশ নেই, আর বৃষ্টি ওপরে যাচ্ছে।",
        "repeating_stair", "ch8_stair_intro"),
    "ch8_office_tape": N(
        "A cassette in the deck, labelled SHIFT 04:10. It plays the room you are standing in: the chair, the fan, a man breathing, and then your voice saying, \"Not yet.\"\n\nYou have not spoken.",
        "ডেকে একটা ক্যাসেট, লেবেল: শিফট ০৪:১০। এতে তুমি যে ঘরে দাঁড়িয়ে সেটাই বাজে: চেয়ার, ফ্যান, একজন মানুষের শ্বাস, তারপর তোমার গলা: \"এখনও না।\"\n\nতুমি কথা বলোনি।",
        "distorted_office", "ch8_office"),
    "ch8_exit_rain": N(
        "Rain hits the fire door from the outside. The door opens onto a corridor.\n\nYou put your hand flat on the steel and feel the rain on the other side of it, through the metal, warm.",
        "বাইরে থেকে বৃষ্টি ফায়ার ডোরে লাগছে। দরজা খোলে করিডোরে।\n\nইস্পাতে হাত চেপে ধরো, ধাতুর ওপার থেকে বৃষ্টি অনুভব করো, উষ্ণ।",
        "false_exit", "ch8_false_exit_door"),
    "ch8_lobby_desk": N(
        "The night porter's desk is staffed. The porter does not look up, and his ledger is open at tonight, and your signature is already there in wet ink.\n\nThere is a second line under it, empty, waiting.",
        "নাইট পোর্টারের ডেস্কে কেউ আছে। পোর্টার তাকায় না, তার খাতা আজ রাতে খোলা, তোমার সই আগেই দেওয়া, ভেজা কালিতে।\n\nতার নিচে দ্বিতীয় লাইন, খালি, অপেক্ষারত।",
        "lobby", "ch8_core_gate"),
    "ch8_chamber_air": N(
        "The air in the chamber is colder at chest height than at the floor, and it moves against the door, slowly, like a room inhaling.\n\nIn the cold you can hear a kettle, a radio, and a child being called in for tea.",
        "চেম্বারের বাতাস মেঝের চেয়ে বুকের উচ্চতায় ঠান্ডা, আর দরজার বিপরীতে ধীরে নড়ে, শ্বাস নেওয়া ঘরের মতো।\n\nঠান্ডায় শোনা যায় কেটলি, রেডিও, আর চা-এ ডাকা শিশু।",
        "anomaly_chamber", "ch8_chamber"),
}
