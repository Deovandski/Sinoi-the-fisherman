#!/usr/bin/env python3
"""Ready games stay as they are (#409): game/data/game_status.json.

Deovandski, 2026-12-07: "We should start locking some games down as "Ready" and
avoid making further changes ... when a game is green, ask me before making
changes on that minigame code."

A game marked "ready" keeps a fingerprint (SHA-256) of its script and of its
entry in fight_modes.json, land_games.json or crafting.json (its tuning, hint,
name). --check
fails when either changed while the game is green: ask Deo, then either move it
back to "testing" or, with his OK, take a new fingerprint with --lock.

    python3 tools/game_status.py              # every game's light
    python3 tools/game_status.py --check      # CI: ready games unchanged
    python3 tools/game_status.py --lock ID    # mark ID ready and fingerprint it (only with Deo's OK)
"""
import datetime
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "game" / "data"
STATUS = DATA / "game_status.json"


def entries() -> dict:
    """id -> (entry, script path or None): fish games, land games and craft games."""
    out = {}
    for m in json.loads((DATA / "fight_modes.json").read_text(encoding="utf-8"))["modes"]:
        out[m["id"]] = (m, m.get("script"))
    for g in json.loads((DATA / "land_games.json").read_text(encoding="utf-8")).get("games", []):
        out[g["id"]] = (g, out.get(g.get("engine", ""), ({}, None))[1])   # a land game runs on a fish game's engine
    for g in json.loads((DATA / "crafting.json").read_text(encoding="utf-8")).get("games", []):
        out[g["id"]] = (g, out.get(g.get("engine", ""), ({}, None))[1])   # a craft game too (issue #351)
    return out


def sha(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def fingerprint(game_id: str) -> dict:
    entry, script = entries()[game_id]
    prints = {"entry": sha(json.dumps(entry, sort_keys=True, ensure_ascii=False).encode("utf-8"))}
    if script:
        prints["script"] = sha((ROOT / "game" / script.replace("res://", "")).read_bytes())
    return prints


def load() -> dict:
    return json.loads(STATUS.read_text(encoding="utf-8"))


def save(status: dict) -> None:
    # One game per line, sorted by id (#407: open PRs rarely touch the same line).
    games = status["games"]
    lines = [f'\t\t{json.dumps(k)}: {json.dumps(games[k], ensure_ascii=False)}' for k in sorted(games)]
    head = {k: v for k, v in status.items() if k != "games"}
    text = json.dumps(head, ensure_ascii=False, indent="\t")[:-2]
    text += ',\n\t"games": {\n' + ",\n".join(lines) + "\n\t}\n}\n"
    json.loads(text)
    STATUS.write_text(text, encoding="utf-8")


def check() -> int:
    status, known, bad = load(), entries(), 0
    for game_id, info in status["games"].items():
        if game_id not in known:
            print(f"{game_id}: not a game in fight_modes.json or land_games.json")
            bad += 1
            continue
        if info.get("status") not in status["states"]:
            print(f"{game_id}: unknown status {info.get('status')!r}")
            bad += 1
            continue
        if info.get("status") != "ready":
            continue
        now = fingerprint(game_id)
        for part, value in now.items():
            if info.get("lock", {}).get(part) != value:
                bad += 1
                print(f"{game_id} is Ready (green) and its {part} changed. Ask Deo before changing a Ready game; "
                      f"with his OK, run python3 tools/game_status.py --lock {game_id} (or set it back to \"testing\").")
    if not bad:
        ready = sorted(k for k, v in status["games"].items() if v.get("status") == "ready")
        print(f"ready games unchanged: {', '.join(ready) or 'none'}")
    return 1 if bad else 0


def lock(game_id: str) -> None:
    if game_id not in entries():
        sys.exit(f"{game_id}: not a game")
    status = load()
    info = status["games"].get(game_id, {})
    info.update({"status": "ready", "since": str(datetime.date.today()), "lock": fingerprint(game_id)})
    status["games"][game_id] = info
    save(status)
    print(f"{game_id}: Ready, fingerprint taken")


def show() -> None:
    status = load()
    for game_id in entries():
        print(f"{status['games'].get(game_id, {}).get('status', status['default']):8} {game_id}")


if __name__ == "__main__":
    args = sys.argv[1:]
    if "--check" in args:
        sys.exit(check())
    if "--lock" in args:
        lock(args[args.index("--lock") + 1])
    else:
        show()
