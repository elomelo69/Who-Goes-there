"""Create the Lok Kotha-only content tree from the authored folk assets, then
remove the discontinued apartment campaign data. Run once."""
from __future__ import annotations

import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
OUT = DATA / "lokkotha"
STORY = OUT / "stories" / "folk_01"
STORY.mkdir(parents=True, exist_ok=True)


def read(rel: str):
    return json.loads((DATA / rel).read_text(encoding="utf-8"))


def write(rel: str, value) -> None:
    path = OUT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print("write", path.relative_to(ROOT))


# Collection: the eight intended tales, one playable.
catalog = read("episodes/catalog.json")
catalog["collection"]["id"] = "lok_kotha_collection_01"
catalog["collection"]["title_en"] = "LOK KOTHA · FIRST COLLECTION"
catalog["collection"]["policy"] = (
    "Lok Kotha is a Bengali folk-horror anthology. Every entry carries its "
    "author, source and rights basis. Literary fiction is presented as an "
    "adaptation, never as a documented event."
)
write("collection.json", catalog)

# Story registry: only the flagship tale has an executable story file.
chapter = {
    "id": "folk_01",
    "order": 1,
    "episode": "folk_01",
    "title_key": "chapter.folk_01.title",
    "subtitle_key": "chapter.folk_01.subtitle",
    "file": "res://data/lokkotha/stories/folk_01/story.json",
    "start": "shk_open",
    "start_room": "shak_angin",
    "clock": "19:20",
    "unlocked": True,
    "rooms": ["shak_angin", "shak_kitchen", "shak_ghar", "shak_ghat"],
}
write("chapters.json", {"chapters": [chapter]})

# Narrative, rooms and the authored horror systems.
write("stories/folk_01/story.json", read("narrative/folk_01.json"))
all_rooms = read("rooms/rooms.json")
folk_rooms = {
    "start_room": "shak_angin",
    "rooms": {key: all_rooms["rooms"][key] for key in chapter["rooms"]},
}
write("stories/folk_01/rooms.json", folk_rooms)
write("stories/folk_01/presence.json", read("horror/folk_01.json"))
write("stories/folk_01/variants.json", read("horror/folk_variants.json"))
write("stories/folk_01/memories.json", read("memories/folk_01.json"))
write("stories/folk_01/listen.json", read("memories/folk_01_listen.json"))
write("stories/folk_01/events.json", read("narration/folk_01_events.json"))
write("stories/folk_01/narration.json", read("narration/folk_01.json"))

# Items: only the turmeric the tale actually uses.
items = read("items/items.json")
raw_items = items.get("items", items)
turmeric = {
    "name_key": "item.turmeric.name",
    "desc_key": "item.turmeric.desc",
    "icon": "res://assets/textures/items/turmeric.png",
    "key_item": True,
}
write("items.json", {"items": {"turmeric": turmeric}})

# Glossary is the subset of localization keys used by the folklore screen.
for code in ("en", "bn"):
    table = read(f"localization/{code}.json")
    write(f"localization/{code}.json", table)

# Remove the discontinued campaign data after extraction.
for rel in [
    "narrative",
    "rooms",
    "horror",
    "memories",
    "narration",
    "episodes",
    "items",
    "localization",
    "cctv",
    "electrical",
    "evidence",
    "puzzles",
    "residents",
    "tasks",
]:
    target = DATA / rel
    if target.exists():
        shutil.rmtree(target)
        print("remove", target.relative_to(ROOT))
print("content tree ready")
