"""Uploads models (.glb), sounds (.ogg) and the logo (.png) for SK8TE and notes their numbers in ids.json.

    ROBLOX_USER=<account number> python tools/upload.py <file> [<file> ...]

Look at every picture inside a model first: web addresses, brand names and phone
numbers get the account banned. The skater is a real person's face: only for the
private game, and only with that person's yes. The key is added by a proxy, or
set ROBLOX_KEY to a key that may write assets.
"""
import concurrent.futures as cf
import hashlib
import json
import os
import subprocess
import sys
import time

BOOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "ids.json")
API = "https://apis.roblox.com/assets/v1/"


def ask(*args):
    key = ["-H", "x-api-key: " + os.environ["ROBLOX_KEY"]] if os.environ.get("ROBLOX_KEY") else []
    out = subprocess.run(["curl", "-sS", "-m", "170", *key, *args], capture_output=True, text=True)
    try:
        return json.loads(out.stdout)
    except ValueError:
        return {"problem": (out.stdout + out.stderr)[:400]}


def upload(path, known):
    name, kind = os.path.splitext(os.path.basename(path))
    mark = hashlib.sha256(open(path, "rb").read()).hexdigest()[:16]
    if known.get(name, {}).get("Mark") == mark:
        return name, known[name], "is already up"
    what, mime = {".glb": ("Model", "model/gltf-binary"), ".ogg": ("Audio", "audio/ogg"), ".png": ("Decal", "image/png")}[kind]
    request = {"assetType": what, "displayName": "SK8TE " + name, "description": "Made for SK8TE.", "creationContext": {"creator": {"userId": os.environ["ROBLOX_USER"]}}}
    answer = ask("-X", "POST", API + "assets", "--form-string", "request=" + json.dumps(request), "-F", "fileContent=@" + path + ";type=" + mime)
    operation = answer.get("operationId") or (answer.get("path") or "").split("/")[-1]
    if not operation:
        return name, None, "was refused: %s" % answer
    for _ in range(35):
        time.sleep(3)
        answer = ask(API + "operations/" + operation)
        if answer.get("done"):
            break
    found = answer.get("response", {})
    if not found.get("assetId"):
        return name, None, "did not finish: %s" % answer
    return name, {"Id": int(found["assetId"]), "Mark": mark}, str(found.get("moderationResult"))


if __name__ == "__main__":
    known = json.load(open(BOOK)) if os.path.exists(BOOK) else {}
    with cf.ThreadPoolExecutor(6) as pool:
        for name, entry, note in pool.map(lambda p: upload(p, known), sys.argv[1:]):
            print(name, entry and entry["Id"], note)
            if entry:
                known[name] = entry
    json.dump(known, open(BOOK, "w"), indent=1, sort_keys=True)
