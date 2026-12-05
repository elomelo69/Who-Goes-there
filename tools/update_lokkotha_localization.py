import json
from pathlib import Path

base = Path("data/lokkotha/localization")
allowed_prefixes = {
    "app", "boot", "chapters", "collection", "credits", "ending", "episode",
    "folklore", "game", "inspect", "item", "journal", "listen", "memory", "menu",
    "narration", "narrator", "pause", "presence", "settings", "signs", "sys",
    "choice", "interaction", "room", "hotspot", "chapter",
}


def keep(key):
    if key.startswith("item.") and not key.startswith("item.turmeric"):
        return False
    if key.startswith("room.") and not key.startswith("room.shak"):
        return False
    if key.startswith("hotspot.") and not key.startswith("hotspot.shak"):
        return False
    if key.startswith("chapter.") and not key.startswith("chapter.folk_01"):
        return False
    return key.split(".")[0] in allowed_prefixes


EN = {
    "app.presentation": "A BENGALI STORYTELLING PROJECT",
    "app.subtitle": "A BENGALI FOLK-HORROR ANTHOLOGY",
    "app.tagline": "The story may end. The fear remains.",
    "app.build": "BUILD 1.0.0 · FIRST COLLECTION",
    "boot.line": "A village at dusk. A wife with dry feet. The story has already begun.",
    "boot.skip": "CLICK TO ENTER THE STORY",
    "chapter.folk_01.subtitle": "TALE ONE · THE GHOSTLY WIFE",
    "menu.begin": "BEGIN THE TALE",
    "menu.collection": "COLLECTION OF TALES",
    "menu.footer": "HEADPHONES RECOMMENDED · PLAY IN THE DARK · OFFLINE",
    "menu.warning": "Contains psychological tension, sudden knocking, grief and themes of identity.",
    "menu.overwrite_body": "A session is already saved. Beginning again will replace it. The story will not remember the first telling.",
    "ending.collection": "RETURN TO THE COLLECTION",
    "game.tale": "TALE",
    "collection.subtitle": "EIGHT TALES FROM BENGALI FOLKLORE AND LITERATURE",
    "collection.credits_note": "Each tale carries its source and rights basis. Literary tales are adaptations, never records of events.",
    "credits.legal": "All text, art and audio in this build were created for this project or are used under the licences listed in ASSET_LICENSES.md.",
    "credits.role_engine": "GODOT ENGINE 4.7",
    "credits.role_art": "ART DIRECTION & ENVIRONMENT PLATES\nPAINTED AND GENERATED IN-HOUSE",
    "credits.role_audio": "SOUND DESIGN & MUSIC\nORIGINAL SYNTHESIS, GENERATED IN-HOUSE",
    "credits.role_thanks": "THANK YOU FOR PLAYING\nTHE STORY REMAINS.",
    "item.turmeric.name": "A HANDFUL OF TURMERIC",
    "item.turmeric.desc": "A dry fistful from the open pot. The ojha said no bodiless thing can bear the smell of it burning.",
    "signs.title": "THE OJHA'S NICHE",
    "signs.intro": "Set down the three signs that do not belong to a living wife. The niche will accept only what you have already seen.",
    "signs.option.feet": "The sari is wet; the feet are dry and clean.",
    "signs.option.work": "Six water jars are full while the hearth is still cold.",
    "signs.option.shadow": "In the mirror, her bangle closes a breath after her hand.",
    "signs.option.bangle": "Her conch bangles pass through her fingers.",
    "signs.option.voice": "She answers in Bhadra's voice.",
    "signs.confirm": "SET DOWN THE THREE SIGNS",
    "signs.limit": "Only three signs can be set down.",
    "signs.success": "The lamp gutters. Three signs, and no fourth: the thing in this house is wearing a wife.",
    "signs.fail": "The lamp refuses. These are not the signs the niche wants.",
    "signs.need_clues": "The niche is not ready. You have seen %d of the three signs.",
    "signs.already": "The three signs are already set in the niche.",
    "signs.close": "STEP BACK",
    "journal.shk_pot.title": "THE WATER JAR",
    "journal.shk_pot.body": "Full to the brim, its mouth dry, no handprint in the earth beside it.",
    "journal.shk_foot.title": "THE HEARTH",
    "journal.shk_foot.body": "The hearth is cold, yet six jars stand filled. No living woman did that in the time it took me to cross the yard.",
    "journal.shk_arm.title": "THE VESSELS",
    "journal.shk_arm.body": "The water is still moving, but the vessels are dry. Wet work leaves wet hands.",
    "journal.shk_mirror.title": "THE MIRROR",
    "journal.shk_mirror.body": "Her reflection closes the bangle a breath after her hand does.",
    "journal.shk_photo.title": "THE OLD PHOTOGRAPH",
    "journal.shk_photo.body": "A dead sister-in-law; a warning on the back: know the name before you let it in.",
    "journal.shk_hollow.title": "THE HOLLOW TREE",
    "journal.shk_hollow.body": "Bhadra is in the hollow, almost dead. The voice behind me is wearing her voice but not her words.",
    "journal.shk_wife.title": "BHADRA",
    "journal.shk_wife.body": "I called her by name and pulled her out. Whatever sits in my house is not her.",
    "journal.shk_signs.title": "THE THREE SIGNS",
    "journal.shk_signs.body": "Dry feet. Cold hearth, full jars. The bangle through the fingers. Three signs, and no fourth.",
    "journal.shk_listen.title": "THE WALL",
    "journal.shk_listen.body": "Three knocks from the dark side of the wall: left, right, left. It knows I am listening.",
}

BN = {
    "app.presentation": "একটি বাংলা গল্প-প্রকল্প",
    "app.subtitle": "বাংলার ভয়ের গল্পসমগ্র",
    "app.tagline": "গল্প শেষ হলেও, ভয় শেষ হয় না।",
    "app.build": "বিল্ড ১.০.০ · প্রথম গল্পসমগ্র",
    "boot.line": "সন্ধ্যার গ্রাম। শুকনো পায়ে ফিরে আসা এক বউ। গল্পটা ইতিমধ্যেই শুরু হয়ে গেছে।",
    "boot.skip": "গল্পে ঢোকার জন্য ক্লিক করুন",
    "chapter.folk_01.subtitle": "প্রথম গল্প · এক ভূতুড়ে বউ",
    "menu.begin": "গল্প শুরু করো",
    "menu.collection": "গল্পসমগ্র",
    "menu.footer": "হেডফোন ব্যবহার করুন · অন্ধকারে খেলুন · ইন্টারনেট ছাড়াই",
    "menu.warning": "মনস্তাত্ত্বিক টান, হঠাৎ জোরালো কড়া নাড়া, শোক এবং পরিচয়-বিষয়ক থিম রয়েছে।",
    "menu.overwrite_body": "একটি সেশন সেভ করা আছে। নতুন করে শুরু করলে সেটি মুছে যাবে। গল্প প্রথমবারের কথা মনে রাখবে না।",
    "ending.collection": "গল্পসমগ্রে ফিরে যাও",
    "game.tale": "গল্প",
    "collection.subtitle": "বাংলা লোককথা ও সাহিত্যের আটটি গল্প",
    "collection.credits_note": "প্রতিটি গল্পের উৎস ও স্বত্বের ভিত্তি লেখা আছে। সাহিত্যের গল্পগুলো রূপান্তর, ঘটনার দলিল নয়।",
    "credits.legal": "এই বিল্ডের সব লেখা, ছবি ও শব্দ এই প্রকল্পের জন্য তৈরি অথবা ASSET_LICENSES.md-এ উল্লিখিত লাইসেন্সে ব্যবহৃত।",
    "credits.role_engine": "গডট ইঞ্জিন ৪.৭",
    "credits.role_art": "আর্ট ডিরেকশন ও পরিবেশের প্লেট\nনিজস্ব আঁকা ও নির্মাণ",
    "credits.role_audio": "সাউন্ড ডিজাইন ও সংগীত\nমূল সিন্থেসিস, নিজস্ব নির্মাণ",
    "credits.role_thanks": "খেলার জন্য ধন্যবাদ\nগল্পটা থেকে যায়।",
    "item.turmeric.name": "এক মুঠো হলুদ",
    "item.turmeric.desc": "খোলা কৌটা থেকে নেওয়া শুকনো এক মুঠো হলুদ। ওঝা বলতেন, পোড়া হলুদের গন্ধ কোনো অশরীরী সহ্য করতে পারে না।",
    "signs.title": "ওঝার কুলুঙ্গি",
    "signs.intro": "যে তিনটি চিহ্ন জীবিত বউয়ের নয়, সেগুলো কুলুঙ্গিতে রাখো। তুমি যা כבר দেখেছ, কুলুঙ্গি কেবল তাই গ্রহণ করবে।",
    "signs.option.feet": "শাড়ি ভেজা; কিন্তু পা শুকনো, পরিষ্কার।",
    "signs.option.work": "উনুন তখনো ঠান্ডা, অথচ ছয় কলসি জলে ভরা।",
    "signs.option.shadow": "আয়নায় তার হাতের পরে এক নিঃশ্বাস দেরিতে শাঁখা বন্ধ হয়।",
    "signs.option.bangle": "শাঁখা তার আঙুলের ভেতর দিয়ে চলে যায়।",
    "signs.option.voice": "সে ভদ্রার গলায় উত্তর দেয়।",
    "signs.confirm": "তিনটি চিহ্ন রাখো",
    "signs.limit": "তিনটির বেশি চিহ্ন রাখা যায় না।",
    "signs.success": "প্রদীপটা নিভে যায়। তিনটি চিহ্ন, চতুর্থটি নেই: ঘরের ভেতরের জিনিসটা একটা বউয়ের চেহারা পরে আছে।",
    "signs.fail": "প্রদীপ মানল না। কুলুঙ্গি এই চিহ্নগুলো চায় না।",
    "signs.need_clues": "কুলুঙ্গি এখনো প্রস্তুত নয়। তিনটি চিহ্নের মধ্যে %dটি তুমি দেখেছ।",
    "signs.already": "তিনটি চিহ্ন ইতিমধ্যেই কুলুঙ্গিতে রাখা আছে।",
    "signs.close": "পিছিয়ে যাও",
    "journal.shk_pot.title": "জলের কলসি",
    "journal.shk_pot.body": "কানায় কানায় ভরা, মুখ শুকনো, পাশের মাটিতে হাতের ছাপ নেই।",
    "journal.shk_foot.title": "উনুন",
    "journal.shk_foot.body": "উনুন ঠান্ডা, তবু ছয় কলসি ভরা। উঠোন পার হওয়ার সময়ে কোনো জীবিত মেয়ে এটা পারেনি।",
    "journal.shk_arm.title": "বাসন",
    "journal.shk_arm.body": "জল এখনো নড়ছে, কিন্তু বাসন শুকনো। ভেজা কাজে হাত ভেজে।",
    "journal.shk_mirror.title": "আয়না",
    "journal.shk_mirror.body": "তার হাতের এক নিঃশ্বাস পরে আয়নায় শাঁখা বন্ধ হয়।",
    "journal.shk_photo.title": "পুরোনো ছবি",
    "journal.shk_photo.body": "এক অকালমৃতা ননদ; ছবির পিছনে সতর্কবাণী: ঘরে ঢোকার আগে নাম জেনো।",
    "journal.shk_hollow.title": "গর্তওয়ালা গাছ",
    "journal.shk_hollow.body": "ভদ্রা গর্তের ভেতর, প্রায় মৃত। পেছনের গলা তার গলায়, কিন্তু কথাগুলো তার নয়।",
    "journal.shk_wife.title": "ভদ্রা",
    "journal.shk_wife.body": "নাম ধরে ডেকে তাকে টেনে তুললাম। আমার ঘরে যে বসে আছে, সে ভদ্রা নয়।",
    "journal.shk_signs.title": "তিনটি চিহ্ন",
    "journal.shk_signs.body": "শুকনো পা। ঠান্ডা উনুন, ভরা কলসি। আঙুলের ভেতর দিয়ে শাঁখা। তিনটি চিহ্ন, চতুর্থটি নেই।",
    "journal.shk_listen.title": "দেওয়াল",
    "journal.shk_listen.body": "দেওয়ালের অন্ধকার দিক থেকে তিনটি ঠোকা: বাঁ, ডান, বাঁ। সে জানে আমি শুনছি।",
}

for lang, addition in (("en", EN), ("bn", BN)):
    path = base / f"{lang}.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    out = {key: value for key, value in data.items() if keep(key)}
    out.update(addition)
    path.write_text(json.dumps(out, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(lang, len(out))
