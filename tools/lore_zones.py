"""The World Lore's map files with their shapes filled in, for the tools that copy the lore's map into the game.

Since 2026-12-24 every border of the lore map is a zone's (Deovandski/HusbandOutWorld content/zones.json; Deovandski:
"we establish the zoning and all the structural for fauna, beasts, factions, hash, and everything else on top of the same
universal zoning and also once we update that, that's going to be pushed to the sinoi the same"). The lore's other map
files only name zones, so they're filled in here with the lore's own tools/zones.py, never a second copy of its rules.
The result has the fields the lore site publishes at /data/.

    from lore_zones import lore_files
    world, waters, habitats, zones = lore_files(local, ref)

Standard library only. It runs the lore's own script, from a clone or from GitHub, only when someone regenerates the
game's copies: never in CI, which checks the copies without the network.
"""
import json
import os
import types
import urllib.parse
import urllib.request

RAW = "https://raw.githubusercontent.com/Deovandski/HusbandOutWorld/%s/"


def read_lore(rel, local=None, ref="main"):
    """A file of the lore repository, as bytes: from a local clone, or from GitHub at a branch or commit."""
    if local:
        with open(os.path.join(local, rel), "rb") as f:
            return f.read()
    url = RAW % urllib.parse.quote(ref, safe="/") + urllib.parse.quote(rel)
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def lore_files(local=None, ref="main"):
    """(world map, water regions, habitats, zones), every zone name turned into shapes and full lists."""
    def data(name):
        return json.loads(read_lore("content/" + name, local, ref))

    tool = types.ModuleType("lore_zones_tool")
    tool.__file__ = "tools/zones.py"
    exec(compile(read_lore("tools/zones.py", local, ref), "zones.py", "exec"), tool.__dict__)
    world = data("world-map.json")
    files = (world, data(world["water"]), data("habitats.json"), data("zones.json"))
    bad = tool.check(*files)
    if bad:
        raise SystemExit("lore_zones: the lore's zones don't fit together: " + "; ".join(bad))
    return tool.expand(*files)
