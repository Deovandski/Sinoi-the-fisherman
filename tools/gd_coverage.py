#!/usr/bin/env python3
"""How much of the game's own code (game/scripts/) its tests run, for the "game coverage" badge in README.md.

    python3 tools/run_tests.py --coverage build/coverage/game.lcov     # every test, counted (the way to use this)
    python3 tools/gd_coverage.py --lines game/scripts/map/travel.gd    # which lines of a script count

Godot has no way of its own to measure this. So the tests play a copy of the game (build/coverage/<n>/game) in which
every line that does something first notes that it was reached:

    	if balls < fare:            	__n12[5] and __c12.hit(3405, __n12, 5); if balls < fare:
    		return false            		__n12[6] and __c12.hit(3406, __n12, 6); return false

__n12 is what's left to reach in script 12: once a line has been reached, passing it again costs next to nothing.
Nothing else changes, not even a line's number, and the game itself is never touched: only the copy is.

What counts is every statement inside a function, on the line it starts on. What doesn't, because Godot has no spot
there to note it: a script's own variables and constants, `func`, `else:` and `elif …:` lines, and a match's patterns
(what's under them counts). A script that no test opens counts as 0%.
"""
import argparse
import os
import pathlib
import re
import shutil

ROOT = pathlib.Path(__file__).resolve().parent.parent
GAME = ROOT / "game"
CODE = "scripts"                    # the folder of the game whose lines count
NOTES = "SINOI_COVERAGE"            # the folder where each test leaves the lines it reached
COUNTER = "__coverage.gd"
WORD = re.compile(r"[A-Za-z_]\w*")
OPENS, CLOSES = "([{", ")]}"

# Each line is written down the first time it's reached, so a test that stops halfway keeps what it had.
COUNTER_CODE = """extends RefCounted
static var _file := FileAccess.open(OS.get_environment("%s").path_join("%%d.lines" %% OS.get_process_id()), FileAccess.WRITE)
static var _seen := {}   # those of the classes inside scripts, which have no list of their own


static func left(lines: int) -> PackedByteArray:
	var all := PackedByteArray()
	all.resize(lines)
	all.fill(1)
	return all


static func hit(line: int, left_here := PackedByteArray(), at := 0) -> bool:
	if left_here:
		left_here[at] = 0
	elif _seen.has(line):
		return true
	else:
		_seen[line] = true
	_file.store_32(line)
	_file.flush()
	return true
"""


class Block:
    """The lines that belong to a line ending in ":"."""
    def __init__(self, indent: int, kind: str, inner: bool = False):
        self.indent = indent    # of the line that opened it
        self.kind = kind        # "class" (a script, a class, a property), "code" or "match" (its patterns)
        self.inner = inner      # a `class X:` inside the script


class Lambda:
    """A `func():` of several lines inside brackets: its lines are statements again, until it ends."""
    def __init__(self, indent: int, depth: int, blocks: int):
        self.indent, self.depth, self.blocks = indent, depth, blocks


def statements(text: str) -> list:
    """(line, column, whether it's in a class inside the script) of every statement that can be counted, in order.
    Lines are counted from 1."""
    out = []
    blocks, lambdas = [Block(-1, "class")], []
    depth = 0                   # open brackets, since the last Lambda
    quote = ""                  # the string we're in
    raw = joined = False        # an r"" string; a line that carries on from one ending in "\\"
    head = ""                   # the statement's code so far, without strings and comments
    indent = 0
    rows = text.split("\n")
    for number, row in enumerate(rows, 1):
        at, size = 0, len(row)
        if not quote:
            body = row.lstrip("\t ")
            if not body or body[0] == "#":
                continue
            width = size - len(body)
            while lambdas and width <= lambdas[-1].indent and not joined:   # a line further out ends the lambda
                depth = lambdas[-1].depth
                del blocks[lambdas[-1].blocks:]
                lambdas.pop()
            if depth == 0 and not joined:
                indent, head, at = width, "", width
                while len(blocks) > 1 and indent <= blocks[-1].indent:
                    blocks.pop()
                inner = any(b.kind == "class" and b.inner for b in blocks)
                word = WORD.match(body)
                word = word[0] if word else ""
                if blocks[-1].kind == "code" and word not in ("else", "elif") and body[0] != "@":
                    out.append((number, width, inner))
                column = one_line_body(row, width, word, blocks[-1].kind)
                if column >= 0:
                    out.append((number, column, inner))
        joined = False
        while at < size:
            c = row[at]
            if quote:
                if c == "\\":
                    at += 2
                elif row.startswith(quote, at):
                    at += len(quote)
                    quote = ""
                else:
                    at += 1
                continue
            if c == "#":
                break
            if c in "\"'":
                quote = c * 3 if row.startswith(c * 3, at) else c
                at += len(quote)
                head += '"'
                continue
            if c == "\\" and not row[at + 1:].strip():
                joined = True
                break
            if c in OPENS:
                depth += 1
            elif c in CLOSES or c == ",":
                if depth == 0 and lambdas and (c != "," or blocks[-1].kind != "match"):   # foo(func():⏎ bar()) ends here
                    depth = lambdas[-1].depth
                    del blocks[lambdas[-1].blocks:]
                    lambdas.pop()
                if c != ",":
                    depth -= 1
            head += c
            at += 1
        if quote or joined:
            if quote and len(quote) == 1:
                joined = True
            continue
        code = head.rstrip()
        if not code.endswith(":"):
            if depth:
                head += " "
            continue
        if depth and re.search(r"\bfunc\b[^()]*\((?:[^()]|\([^()]*\))*\)\s*(?:->\s*[\w.\[\], ]+)?:$", code):
            lambdas.append(Lambda(len(row) - len(row.lstrip("\t ")), depth, len(blocks)))
            blocks.append(Block(lambdas[-1].indent, "code"))
            depth, head = 0, ""
        elif depth == 0:
            blocks.append(Block(indent, kind_of(code, blocks[-1].kind), code.startswith("class ")))
    return out


def kind_of(code: str, inside: str) -> str:
    """What the lines under `code` are."""
    if inside == "class":
        return "code" if re.match(r"(?:@\w+\s+)*(?:static\s+)?func\b|set\b|get\b", code) else "class"
    return "match" if inside == "code" and re.match(r"match\b", code) else "code"


def one_line_body(row: str, start: int, word: str, kind: str) -> int:
    """Where the body starts in `func f(): return 1`, `else: return 1`, `get: return 1` or `"a": return 1` (a match's), or -1."""
    if not (kind == "match" or (kind == "code" and word in ("else", "elif"))
            or (kind == "class" and re.match(r"(?:static\s+)?func\b|set\b|get\b", row[start:]))):
        return -1
    depth, quote, at = 0, "", start
    while at < len(row):
        c = row[at]
        if quote:
            if c == "\\":
                at += 1
            elif c == quote:
                quote = ""
        elif c in "\"'":
            quote = c
        elif c == "#":
            return -1
        elif c in OPENS:
            depth += 1
        elif c in CLOSES:
            depth -= 1
        elif c == ":" and depth == 0:
            rest = row[at + 1:]
            body = rest.lstrip()
            return len(row) - len(body) if body and body[0] != "#" else -1
        at += 1
    return -1


def scripts() -> list:
    return sorted(p.relative_to(GAME).as_posix() for p in (GAME / CODE).rglob("*.gd"))


def counted(text: str, first: int, n: int) -> tuple:
    """Script `n` with its notes, and the lines they stand for (the first of them is number `first`)."""
    rows, spots = text.split("\n"), statements(text)
    for i in range(len(spots) - 1, -1, -1):   # from the end, so the columns before it stay true
        line, column, inner = spots[i]
        row = rows[line - 1]
        # A class inside the script can't see the script's own variables.
        note = f"__c{n}.hit({first + i})" if inner else f"__n{n}[{i}] and __c{n}.hit({first + i}, __n{n}, {i})"
        rows[line - 1] = f"{row[:column]}{note}; {row[column:]}"
    left = f"static var __n{n} := __c{n}.left({len(spots)})"
    # Before the script's own static variables: what they start with may come from a function here.
    early = next((i for i, row in enumerate(rows) if row.startswith("static var ")), -1)
    if early >= 0:
        rows[early] = f"{left}; {rows[early]}"
    else:
        rows.append(left)
    return "\n".join(rows) + f'\nconst __c{n} = preload("res://{COUNTER}")\n', [spot[0] for spot in spots]


class Copy:
    """A copy of the game that notes the lines it reaches."""
    def __init__(self, folder: pathlib.Path):
        shutil.rmtree(folder, ignore_errors=True)
        self.game, self.notes = folder / "game", folder / "notes"
        self.notes.mkdir(parents=True)
        wanted = set(scripts())

        def put(src: str, dst: str) -> None:   # the pictures and sounds are links to the same files: nothing writes to them
            if src.endswith((".gd", ".godot", ".cfg")) or os.sep + ".godot" + os.sep + "editor" in src:
                shutil.copy2(src, dst)
            else:
                try:
                    os.link(src, dst)
                except OSError:
                    shutil.copy2(src, dst)
        shutil.copytree(GAME, self.game, copy_function=put)
        self.spots = []                        # (script, line) of each number
        for n, name in enumerate(sorted(wanted)):
            text, lines = counted((GAME / name).read_text(encoding="utf-8"), len(self.spots), n)
            (self.game / name).write_text(text, encoding="utf-8")
            self.spots += [(name, line) for line in lines]
        (self.game / COUNTER).write_text(COUNTER_CODE % NOTES, encoding="utf-8")

    def reached(self) -> set:
        out = set()
        for f in self.notes.glob("*.lines"):
            data = f.read_bytes()
            out |= {int.from_bytes(data[i:i + 4], "little") for i in range(0, len(data) - 3, 4)}
        return out

    def write(self, path: pathlib.Path) -> tuple:
        """The result as LCOV, the format Deovandski/Repo-Badges reads. Returns how many lines ran, and how many there are."""
        reached, files = self.reached(), {}
        for n, (name, line) in enumerate(self.spots):
            lines = files.setdefault(name, {})
            lines[line] = lines.get(line, 0) or int(n in reached)
        path.parent.mkdir(parents=True, exist_ok=True)
        with open(path, "w", encoding="utf-8", newline="\n") as f:
            for name, lines in files.items():
                f.write(f"SF:game/{name}\n" + "".join(f"DA:{line},{ran}\n" for line, ran in lines.items()))
                f.write(f"LF:{len(lines)}\nLH:{sum(lines.values())}\nend_of_record\n")
        return sum(sum(v.values()) for v in files.values()), sum(len(v) for v in files.values())


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--lines", metavar="SCRIPT", required=True, help="print a script with a + before every line that counts")
    a = ap.parse_args()
    text = pathlib.Path(a.lines).read_text(encoding="utf-8")
    marked = {spot[0] for spot in statements(text)}
    for n, row in enumerate(text.split("\n"), 1):
        print("+" if n in marked else " ", row)


if __name__ == "__main__":
    main()
