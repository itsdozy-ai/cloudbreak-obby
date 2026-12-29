"""Writes src/server/Packs.json, which tells the game what is in each upload.

    python to_game.py <folder with the packs> [all]

Packs that have not been uploaded are left out, unless `all` is given (for checks
off Roblox, where the number does not matter).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ORDER = ["kyree", "damari", "mike", "raman", "officera", "officerb", "officerc", "neighbor", "driver", "cars", "props", "town"]
KEEP = ("Id", "Group", "Name", "Middle", "Size", "Shift", "Block", "Color", "Material", "Joint", "Face", "Fist", "Eye", "Sit", "Stand", "Spins", "Shell", "Swings", "Beam", "Reflectance", "Transparency")

book = os.path.join(HERE, "ids.json")
ids = json.load(open(book)) if os.path.exists(book) else {}
out, taken = [], set()
for name in ORDER:
    if name not in ids and "all" not in sys.argv[2:]:
        continue
    base = os.path.join(sys.argv[1], name)
    pack = {"Id": ids.get(name, {}).get("Id", 1), "Name": name, "Pieces": [{k: p[k] for k in KEEP if k in p} for p in json.load(open(base + ".json")) if p["Group"] not in taken]}
    taken |= {p["Group"] for p in pack["Pieces"]}  # a better one in an earlier pack wins
    if os.path.exists(base + ".joints.json"):
        pack["Joints"] = json.load(open(base + ".joints.json"))
    out.append(pack)
where = sys.argv[3] if len(sys.argv) > 3 else os.path.join(HERE, "..", "src", "server", "Packs.json")
json.dump(out, open(where, "w"), separators=(",", ":"))
print(len(out), "packs", os.path.getsize(where) // 1024, "KB")
