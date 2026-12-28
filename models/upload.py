"""Uploads packs to Roblox as private models and notes their numbers in ids.json.

    python upload.py <folder with the packs> <pack> [<pack> ...]
    python upload.py --looked <folder with the packs> <pack> [<pack> ...]

Nothing goes up until somebody has looked at its pictures. The first command stops
at a new picture and saves it, with a copy that brings out faint writing, in
<folder>/look. Web addresses, brand names and phone numbers get the account banned,
even in a corner nobody sees in the game. The second command says they are fine.

The key is not kept here: requests go out through a proxy that adds it. To run
this elsewhere, set ROBLOX_KEY to a key that may write assets. ROBLOX_USER is the
number of the account that owns the game.
"""
import hashlib
import io
import json
import os
import struct
import subprocess
import sys
import time

import numpy as np
from PIL import Image, ImageFilter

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


def pictures(path):
    """Every picture in a .glb, by the hash of what it shows."""
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    book, rest = json.loads(raw[20:20 + size]), raw[28 + size:]
    found = {}
    for image in book.get("images", []):
        view = book["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        im = Image.open(io.BytesIO(rest[start:start + view["byteLength"]])).convert("RGB")
        found[hashlib.sha256(im.tobytes()).hexdigest()[:16]] = im
    return found


def faint(im):
    """The same picture with light and shade evened out, so faint writing shows."""
    gray = im.convert("L")
    a, soft = (np.asarray(x).astype(float) for x in (gray, gray.filter(ImageFilter.GaussianBlur(8))))
    return Image.fromarray(np.clip(128 + (a - soft) * 5, 0, 255).astype("uint8"))


def unseen(folder, name, seen):
    new = {k: im for k, im in pictures(os.path.join(folder, name + ".glb")).items() if k not in seen}
    os.makedirs(os.path.join(folder, "look"), exist_ok=True)
    for k, im in new.items():
        both = Image.new("RGB", (im.width * 2, im.height))
        both.paste(im, (0, 0))
        both.paste(faint(im), (im.width, 0))
        both.save(os.path.join(folder, "look", name + "-" + k + ".png"))
    return list(new)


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
    list_ = os.path.join(HERE, "looked.json")
    seen = json.load(open(list_)) if os.path.exists(list_) else []
    looked = sys.argv[1] == "--looked"
    folder, *packs = sys.argv[2 if looked else 1:]
    for pack in packs:
        new = unseen(folder, pack, seen)
        if looked:
            seen = sorted({*seen, *new})
            json.dump(seen, open(list_, "w"), indent=1)
        elif new:
            print(pack, "has", len(new), "pictures nobody has looked at. They are in", os.path.join(folder, "look"))
        else:
            upload(folder, pack, known)
