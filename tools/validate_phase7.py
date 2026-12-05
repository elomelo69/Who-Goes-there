#!/usr/bin/env python3
"""Structural validation for Phase 7 content (mirrors the GDScript QA rules)."""
import json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
errs, notes = [], []

def load(rel):
    return json.loads((DATA / rel).read_text(encoding="utf-8"))

def check(cond, msg):
    if not cond:
        errs.append(msg)

chapters = load("narrative/chapters.json")["chapters"]
reg = {c["id"]: c for c in chapters}
rooms = load("rooms/rooms.json")["rooms"]
puzzles = load("puzzles/puzzles.json")["puzzles"]
seqs = load("horror/sequences.json")["sequences"]
ev = load("evidence/evidence.json")
ev_ids = {e["id"] for e in ev["entries"]}
en = load("localization/en.json")
bn = load("localization/bn.json")

check(len(chapters) == 8, "chapter registry has %d entries" % len(chapters))
for loc in ("en", "bn"):
    check(Path(ROOT, "data/localization", loc + ".json").exists(), "missing locale " + loc)
check(set(en) == set(bn), "locale key mismatch: %s" % sorted(set(en) ^ set(bn))[:10])

node_total = 0
for cid in ("chapter_6", "chapter_7", "chapter_8"):
    c = reg[cid]
    doc = load("narrative/" + c["file"].rsplit("/", 1)[-1])
    nodes = doc["nodes"]
    node_total += len(nodes)
    allowed = set(c["rooms"])
    for nid, n in nodes.items():
        check("text" in n or "narration" in n, "%s/%s has no text" % (cid, nid))
        room = n.get("room")
        if room:
            check(room in rooms, "%s/%s unknown room %s" % (cid, nid, room))
        nxt = []
        if "next" in n:
            nxt.append(n["next"])
        for ch in n.get("choices", []) or []:
            nxt.append(ch.get("next"))
        for nx in nxt:
            check(nx in nodes, "%s/%s points at missing node %s" % (cid, nid, nx))
        if n.get("type") == "ending":
            check(n.get("ending", {}).get("id", "").startswith(cid.replace("chapter_", "ch")), "%s/%s ending id" % (cid, nid))
        for blob in (n.get("text"), n.get("narration")):
            if isinstance(blob, dict):
                for lang, txt in blob.items():
                    check("\\" not in txt, "%s/%s backslash in %s text" % (cid, nid, lang))
                    check(txt.strip() != "", "%s/%s empty %s text" % (cid, nid, lang))
    # reachability
    start = doc["start"]
    seen, stack = set(), [start]
    start_doc = doc.get("entry_routes")
    for route in c.get("entry_routes", []):
        check(route["node"] in nodes, "%s route node missing %s" % (cid, route["node"]))
        stack.append(route["node"])
    while stack:
        nid = stack.pop()
        if nid in seen or nid not in nodes:
            continue
        seen.add(nid)
        n = nodes[nid]
        if "next" in n:
            stack.append(n["next"])
        for ch in n.get("choices", []) or []:
            if ch.get("next"):
                stack.append(ch["next"])
    missing = sorted(set(nodes) - seen)
    check(not missing, "%s unreachable nodes: %s" % (cid, missing[:6]))
    endings = [n for n in nodes.values() if n.get("type") == "ending"]
    check(len(endings) == 4, "%s has %d endings" % (cid, len(endings)))
    titles = [n.get("title") if isinstance(n.get("title"), dict) else n.get("ending", {}).get("title") for n in endings]
    notes.append("%s: %d nodes, %d rooms, %d endings" % (cid, len(nodes), len(allowed), len(endings)))

check(node_total >= 150, "only %d narrative nodes" % node_total)

for p in puzzles:
    check(p["room"] in rooms, "puzzle %s unknown room" % p["id"])
    check(p["hotspot"] in [h["id"] for h in rooms[p["room"]]["hotspots"]],
          "puzzle %s hotspot %s not in %s" % (p["id"], p["hotspot"], p["room"]))
    r = p.get("reward", {})
    for eid in r.get("evidence", []) or []:
        check(eid in ev_ids, "puzzle %s rewards unknown evidence %s" % (p["id"], eid))
    for loc, val in p["title"].items():
        check(bool(val), "puzzle %s empty %s title" % (p["id"], loc))

for s in seqs:
    check(s["room"] in rooms, "sequence %s unknown room" % s["id"])
    check(s["steps"][-1]["kind"] == "choice", "sequence %s does not end on a choice" % s["id"])
    opts = {o["outcome"] for o in s["steps"][-1]["options"]}
    check(opts == set(s["outcomes"]), "sequence %s outcome mismatch %s" % (s["id"], opts ^ set(s["outcomes"])))
    for o in s["outcomes"].values():
        if "evidence" in o:
            check(o["evidence"] in ev_ids, "sequence %s unknown evidence %s" % (s["id"], o["evidence"]))

for rid in ("basement_plant_stair", "flooded_corridor", "generator_room", "underground_store",
            "maintenance_office", "sealed_tunnel", "forgotten_floor", "old_caretaker_flat",
            "records_office", "communal_room", "child_bedroom", "endless_corridor",
            "repeating_stair", "inverted_apartment", "distorted_office", "false_exit",
            "anomaly_chamber"):
    check(rid in rooms, "missing room " + rid)
    check("room." + rid in en, "missing locale room." + rid)
    for h in rooms.get(rid, {}).get("hotspots", []):
        key = h.get("label_key", "")
        check(key in en, "missing locale %s (%s)" % (key, rid))
    for h in rooms.get(rid, {}).get("hotspots", []):
        act = h.get("action", {})
        if act.get("type") == "inspect":
            check(bool(act.get("node") or act.get("puzzle") or act.get("sequence")),
                  "inspect %s has no target" % h["id"])

check("hotspot.plant_room.hatch" in en, "missing hatch label")

print("\n".join(notes))
if errs:
    print("\n%d PROBLEM(S):" % len(errs))
    for e in errs[:40]:
        print(" - " + e)
    sys.exit(1)
print("\nphase 7 validation passed")
