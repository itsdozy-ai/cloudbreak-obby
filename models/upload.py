"""Uploads packs to Roblox as private models and notes their numbers in ids.json.

    python upload.py <folder with the packs> <pack> [<pack> ...]

The key is not kept here: requests go out through a proxy that adds it. To run
this elsewhere, set ROBLOX_KEY to a key that may write assets. ROBLOX_USER is the
number of the account that owns the game.
"""
import hashlib
import json
import os
import subprocess
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
OWNER = os.environ.get("ROBLOX_USER", "")  # whose account the models go on
API = "https://apis.roblox.com/assets/v1/"


def ask(*args):
    key = ["-H", "x-api-key: " + os.environ["ROBLOX_KEY"]] if os.environ.get("ROBLOX_KEY") else []
    out = subprocess.run(["curl", "-sS", "-m", "170", *key, *args], capture_output=True, text=True)
    try:
        return json.loads(out.stdout)
    except ValueError:
        return {"problem": (out.stdout + out.stderr)[:400]}


def upload(folder, name, ids):
    path = os.path.join(folder, name + ".glb")
    mark = hashlib.sha256(open(path, "rb").read()).hexdigest()[:16]
    if ids.get(name, {}).get("Mark") == mark:
        print(name, "is already up as", ids[name]["Id"])
        return
    request = json.dumps({"assetType": "Model", "displayName": "Lakeside " + name, "description": "Scenery and people for Lakeside.", "creationContext": {"creator": {"userId": OWNER}}})
    answer = ask("-X", "POST", API + "assets", "--form-string", "request=" + request, "-F", "fileContent=@" + path + ";type=model/gltf-binary")
    operation = answer.get("operationId") or (answer.get("path") or "").split("/")[-1]
    if not operation:
        print(name, "was refused:", answer)
        return
    for _ in range(50):
        time.sleep(3)
        answer = ask(API + "operations/" + operation)
        if answer.get("done"):
            break
    found = answer.get("response", {})
    if not found.get("assetId"):
        print(name, "did not finish:", answer)
        return
    print(name, "->", found["assetId"], found.get("moderationResult"))
    ids[name] = {"Id": int(found["assetId"]), "Mark": mark}
    json.dump(ids, open(os.path.join(HERE, "ids.json"), "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    book = os.path.join(HERE, "ids.json")
    known = json.load(open(book)) if os.path.exists(book) else {}
    for pack in sys.argv[2:]:
        upload(sys.argv[1], pack, known)
