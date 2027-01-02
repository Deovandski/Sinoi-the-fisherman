#!/usr/bin/env python3
"""Which lines of a script tools/gd_coverage.py counts, on a made-up script: a + marks each one it has to find.

    python3 tools/test_gd_coverage.py
"""
import sys

import gd_coverage as gc

SCRIPT = r'''
  class_name Made
  extends Node
  ## A note: with a colon at its end:
  const WORDS := {
  	"a": 1,
  }
  static var _rows: Array = []
  var size := 3:
  	set(v):
+ 		size = v
+ 	get: return size
  @export var big := false


+ func short() -> int: return 1


  func long(a: int, b := {"x": 1},
  		c := Vector2(1, 2)) -> void:   # the words go on below
  	# a comment: not a line
+ 	var text := "if # not a comment:" + 'it\'s'
+ 	var total := a \
  		+ 2
+ 	if a > 1 and (b.x == 1
  			or c.x > 2):
+ 		return
  	elif a == 0:
+ 		print("""
  if this:
  	isn't code
  """)
+ 	else: total = 0
  	@warning_ignore("unused_variable")
+ 	var rows := [1, 2].map(func(n):
+ 		if n == 1:
+ 			return [n, 2]
+ 		return n)
+ 	get_tree().create_timer(1.0).timeout.connect(func() -> void:
+ 		match total:
  			1, 2:
+ 				print(1)
+ 			_: print(2), CONNECT_ONE_SHOT)
+ 	var later := func():
+ 		total += 1
+ 	match text:
  		"a", "b":
+ 			later.call()
  		{"k": var k} when k == "c: d":
+ 			pass
+ 		"e: f": return


  class Inside extends RefCounted:
  	var one := 1

  	static func two() -> int:
+ 		return 2
'''


def main() -> None:
    rows = SCRIPT.strip("\n").split("\n")
    text = "\n".join(row[2:] for row in rows)
    wanted = [n for n, row in enumerate(rows, 1) if row.startswith("+")]
    found = [spot[0] for spot in gc.statements(text)]
    bad = [f"line {n} should count: {rows[n - 1]}" for n in wanted if n not in found]
    bad += [f"line {n} shouldn't count: {rows[n - 1]}" for n in found if n not in wanted]
    bad += ["a line counts twice"] * (len(found) != len(set(found)))

    noted, lines = gc.counted(text, 100, 7)
    after = noted.split("\n")
    at = {n: after[n - 1].strip() for n in wanted}
    say = lambda row: next(n for n in wanted if rows[n - 1].endswith(row))
    checks = {
        "every line keeps its number": lines == found and all(a.endswith(b[2:].lstrip()) or "__c7" in a for a, b in zip(after, rows)),
        "a line notes itself first": at[say("\t\treturn")].endswith("); return") and at[say("\t\treturn")].startswith("__n7["),
        "a body on its func's line is noted inside it": at[say("int: return 1")].startswith("func short() -> int: __n7["),
        "so is one after an else": at[say("total = 0")].startswith("else: __n7["),
        "a class inside the script only calls the counter": at[say("return 2")].startswith("__c7.hit("),
        "what's left to reach comes before the script's static variables": "; static var _rows" in noted,
    }
    bad += [f"no: {what}" for what, ok in checks.items() if not ok]
    if bad:
        sys.exit("test_gd_coverage:\n  " + "\n  ".join(bad))
    print(f"test_gd_coverage: {len(wanted)} lines count, {len(rows) - len(wanted)} don't, {len(checks)} checks: all as they should")


if __name__ == "__main__":
    main()
