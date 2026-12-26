#!/usr/bin/env python3
"""What tools/city_views.py does with a town of several views, on a made-up lore of two towns.

    python3 tools/test_city_views.py

It follows the doors Sinoi may use and copies the views behind them, passes
over what it doesn't know, and stops on what is broken.
"""
import contextlib
import io
import json
import os
import struct
import tempfile

import city_views as cv

WALK = ["160f"] * 100
failed = []


def check(ok, what):
    if not ok:
        failed.append(what)
        print("FAIL: " + what)


def view(id, **more):
    folder = "sides/pixel" if "side" in more else "pixel"
    v = {"format": 1, "id": id, "size": [640, 400], "pictures": {"pixel": {"file": "%s/%s.png" % (folder, id)}}, "lamps": [], "points": [], "exits": [], "walk": WALK}
    return {**v, **more}


def door(id, to, arrive=None, **more):
    return {"id": id, "at": [100, 100], "to": to, **({"arrive": arrive} if arrive else {}), **more}


def lore():
    """The views by their file, whole and right."""
    return {
        "rock": view("rock", doors=[door("foot", "rock-inside", "way-in"), door("shop", "house", "front", point="shop"), door("pit", "rock-pit", "top", access="danger"), door("cave", "rock-cave", "mouth")],
                     points=[{"id": "shop", "kind": "landmark", "name": "The Shop", "at": [100, 100], "tall": 9, "new_key": 1}]),
        "sand": view("sand", enter="sand-outside", doors=[door("tunnel", "sand-outside", "gate")], ways=[{"id": "w", "points": [[0, 0], [9, 9]], "width": 12, "access": "public"}]),
        "sides/rock-inside": view("rock-inside", of="rock", side="inside", seen="cut", doors=[door("way-in", "rock", "foot")],
                                  points=[{"id": "lift", "kind": "elevator", "at": [5, 5], "floors": ["one"]}], floors=[{"id": "one", "n": 1, "name": "One", "y": 50, "x": [0, 90], "access": "staff"}]),
        "sides/house": view("house", side="embassy", shared=True, doors=[door("front", "back")]),
        "sides/rock-pit": view("rock-pit", of="rock", side="inside", doors=[door("top", "rock", "pit")]),
        "sides/rock-cave": view("rock-cave", of="rock", side="cavern", doors=[door("mouth", "rock", "cave")]),
        "sides/sand-outside": view("sand-outside", of="sand", side="outside", doors=[door("gate", "sand", "tunnel")]),
    }


def build(files):
    """(data, the pictures' names, what it said), or (None, the reason it stopped, "")."""
    with tempfile.TemporaryDirectory() as tmp:
        views = os.path.join(tmp, cv.VIEWS)
        for sub in ("pixel", "sides/pixel"):
            os.makedirs(os.path.join(views, sub))
        put = lambda path, o: open(os.path.join(tmp, path), "w", encoding="utf-8").write(json.dumps(o))
        put(cv.MAP, {})
        put(cv.VIEWS + "/types.json", {"default": "pixel", "types": [{"id": "pixel", "name": "Pixel", "filter": "nearest"}]})
        for name, v in files.items():
            put("%s/%s.json" % (cv.VIEWS, name), v)
            with open(os.path.join(views, v["pictures"]["pixel"]["file"]), "wb") as f:
                f.write(b"\x89PNG\r\n\x1a\n" + b"\0" * 8 + struct.pack(">II", 640, 400) + b"\0" * 8)
        said = io.StringIO()
        try:
            with contextlib.redirect_stdout(said):
                data, copies = cv.build(tmp)
            return data, sorted(to for _, to in copies), said.getvalue()
        except SystemExit as e:
            return None, str(e), ""


def stops(what, words, change):
    files = lore()
    change(files)
    data, why, _ = build(files)
    check(data is None and words in why, "%s stops it (%s)" % (what, why if data is None else "it went on"))


def lit():
    """The lights of new pictures, on a copy of asset_status.json: AI for a drawn one, WIP for the illustrators', and never one that's there already."""
    before = cv.LIGHTS
    with tempfile.TemporaryDirectory() as tmp:
        cv.LIGHTS = os.path.join(tmp, "lights.json")
        try:
            with open(cv.LIGHTS, "w", encoding="utf-8") as f:
                f.write('{\n\t"assets": {\n\t\t"city/pixel/rock": "ai",\n\t\t"city/pixel-illustrators/rock": "done",\n\t\t"city/pixel/gone": "ai",\n\t\t"ui/x": "ai"\n\t}\n}\n')
            states = {"city/pixel/rock": "ai", "city/pixel/sand": "ai", "city/pixel-illustrators/rock": "wip", "city/pixel-illustrators/sand": "wip"}
            said = cv.lights(states)
            now = cv.read(cv.LIGHTS)["assets"]
            check(now == {**states, "city/pixel-illustrators/rock": "done", "ui/x": "ai"}, "a new picture's light is AI or WIP, and Deovandski's done stays (%s)" % now)
            check(len(said) == 3 and cv.lights(states) == [], "and a second run changes nothing (%s)" % said)
        finally:
            cv.LIGHTS = before


def main():
    lit()
    cv.our_places = lambda: {"rock": "Rock", "sand": "Sand"}
    data, pictures, said = build(lore())
    check(data is not None, "a whole lore is copied (%s)" % pictures)
    if data is not None:
        check(sorted(data["views"]) == ["house", "rock-inside", "sand-outside"], "the views behind the doors he uses, and no other (%s)" % sorted(data["views"]))
        check(pictures == ["pixel/rock.png", "pixel/sand.png", "sides/pixel/house.png", "sides/pixel/rock-inside.png", "sides/pixel/sand-outside.png"], "their pictures (%s)" % pictures)
        doors = {d["id"]: d for d in data["places"]["Rock"]["doors"]}
        check("cave" not in doors and "cavern" in said, "a kind of view it doesn't know is left out, and said")
        check("to" not in doors["pit"] and doors["pit"]["access"] == "danger", "a door he keeps out of is there, and leads nowhere")
        check(doors["shop"]["point"] == "shop" and data["views"]["rock-inside"]["doors"][0]["to"] == "Rock", "a door back leads to the game's place")
        check(data["places"]["Sand"]["enter"] == "sand-outside" and data["views"]["sand-outside"]["of"] == "Sand" and "of" not in data["views"]["house"], "where a town opens, and whose a view is")
        text = cv.text_of(data)
        back = json.loads(text)
        for v in cv.every(back).values():
            v["walk"] = v["walk"].split(" ")
        check(back == data, "the file says the same")
    files = {k: v for k, v in lore().items() if "/" not in k}
    for v in files.values():
        for k in ("doors", "enter", "ways"):
            v.pop(k, None)
    data, _, _ = build(files)
    check(data is not None and "views" not in data, "a lore without doors is as before")

    stops("a door to nothing", "doesn't have", lambda f: f["rock"]["doors"].append(door("x", "nowhere", "y")))
    stops("a door with no other side", "isn't there", lambda f: f["rock"]["doors"][0].update(arrive="nope"))
    stops("a door that doesn't lead back", "lead back", lambda f: f["sides/rock-inside"]["doors"][0].update(to="sand", arrive="tunnel"))
    stops("a door at no spot", "which isn't there", lambda f: f["rock"]["doors"][1].update(point="gone"))
    stops("a floor off the picture", "outside the picture", lambda f: f["sides/rock-inside"]["floors"][0].update(y=900))
    stops("another format", "in format 2", lambda f: f["sides/house"].update(format=2))
    if failed:
        raise SystemExit(1)
    print("CITY VIEWS COPY OK")


if __name__ == "__main__":
    main()
