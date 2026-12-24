extends SceneTree
## Reporting a problem (issue #475): a crash is noticed at the next start,
## the game's errors are kept, and a report is GitHub's new-issue page with
## the title, the player's words and the game's details filled in, never too
## long for a browser.
##   godot --headless --path game -s res://tests/test_bug_report.gd

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	_test_crash()
	_test_errors()
	_test_info()
	_test_input_info()
	_test_url()
	_test_crash_title()
	_test_long_words()
	if _failures == 0:
		print("BUG REPORT OK")
	quit(1 if _failures > 0 else 0)


## After a crash the title is a hint, sent when the box is left empty, so a
## phone's keyboard never types in front of it (issue #479).
func _test_crash_title() -> void:
	var p := ReportPanel.new()
	p.crash = true
	p.build()
	_check(p._title.text == "" and p._title.placeholder_text == "The game closed unexpectedly", "after a crash the title starts empty, with the hint")
	_check(p.title_text() == "The game closed unexpectedly", "left empty, the hint is the title")
	p._title.text = "Froze on the map"
	_check(p.title_text() == "Froze on the map", "typed, the player's words are the title")
	var q := ReportPanel.new()
	q.build()
	_check(q.title_text() == "", "from Settings an empty title stays empty")
	p.free()
	q.free()


func _restart() -> void:
	BugReport._started = false
	BugReport.start()


func _test_crash() -> void:
	BugReport.mark()   # a session that never ended well
	_restart()
	_check(BugReport.crashed(), "a session still marked as running means it crashed")
	_check(FileAccess.file_exists(BugReport.RUNNING), "the new session is marked as running")
	BugReport.forget_crash()
	_check(not BugReport.crashed(), "answered: no more asking")
	BugReport.stop()
	_check(not FileAccess.file_exists(BugReport.RUNNING), "a clean end clears the mark")
	_restart()
	_check(not BugReport.crashed(), "after a clean end, no crash")
	BugReport.stop()


func _test_errors() -> void:
	_restart()
	BugReport.logger.add("SCRIPT ERROR: test one at trip_screen.gd:10 (_land)")
	_check(BugReport.logger.lines().size() == 1, "an error is kept")
	for i in 20:
		BugReport.logger.add("ERROR: number %d" % i)
	_check(BugReport.logger.lines().size() == ErrorLog.KEEP and BugReport.logger.lines()[-1] == "ERROR: number 19", "only the last few, the newest last")
	_check(ErrorLog.previous()[-1] == "ERROR: number 19", "and written down, for after a crash")
	BugReport.mark()
	_restart()
	_check(BugReport.crashed() and BugReport.previous_errors()[-1] == "ERROR: number 19", "the next start has the crashed session's errors")
	_check(BugReport.logger.lines().is_empty(), "and starts a fresh list")
	BugReport.stop()


func _test_info() -> void:
	var save: Dictionary = SaveManagerScript.default_data()
	save.location = "Sanbi"
	var text := BugReport.info(save)
	for key in ["Game: Sinoi the Fisherman", "System: ", "Screen: ", "Language: ", "Save: version %d" % int(save.version), "at Sanbi"]:
		_check(text.contains(key), "the details say %s" % key.strip_edges())
	_check(BugReport.info(save, true).contains("closed unexpectedly"), "a crash report says so")


## Issue #608: the controllers and the input settings go in too.
func _test_input_info() -> void:
	var pad: Node = load("res://scripts/autoload/pad_input.gd").new()
	pad.reset_controls()
	var text := "\n".join(BugReport.input_lines(pad))
	for key in ["Controllers: ", "Touch screen: ", "Last input: ", "button style", "aim assist", "rumble", "hold to play", "Remapped: nothing"]:
		_check(text.contains(key), "the details say %s" % key.strip_edges())
	pad.bindings["ui_cancel"] = {"pad": [["button", JOY_BUTTON_PADDLE1]], "key": [KEY_ESCAPE]}
	_check("\n".join(BugReport.input_lines(pad)).contains("Remapped: ui_cancel"), "a remapped action is named")
	_check(BugReport.info(SaveManagerScript.default_data()).contains("Controllers: "), "the report has the controllers")
	pad.free()


func _test_url() -> void:
	var u := BugReport.url("Fish vanished", "I sold a fish & it came back?", "Game: x\nLast errors:\n- ERROR: one")
	_check(u.begins_with(Credits.link("github").trim_suffix("/") + "/issues/new?title="), "GitHub's new-issue page of this repo")
	_check(u.contains("Fish%20vanished") and u.contains("%26") and u.contains("ERROR"), "with the title, the words and the details, encoded")
	_check(BugReport.url("", "", "x").contains("title=Problem%20report"), "a blank title gets one")
	var many := "Game: x\nLast errors:"
	for i in 200:
		many += "\n- SCRIPT ERROR: a long error number %d with a lot of words in it at somewhere.gd:%d" % [i, i]
	var long := BugReport.url("Too much", "Words", many)
	_check(long.length() <= BugReport.MAX_URL and long.contains("Game%3A%20x"), "too many errors: the oldest go, the rest fits (%d)" % long.length())


## Very long words are shortened before they're encoded (#636): the link
## fits and never ends halfway through an encoded character.
func _test_long_words() -> void:
	var words := ""
	for i in 3000:
		words += "Ça’ "   # each one encodes to many characters
	var u := BugReport.url("Long", words, "Game: x")
	_check(u.length() <= BugReport.MAX_URL, "long words: the link fits (%d)" % u.length())
	_check(u.uri_decode().contains("Game: x") and u.uri_decode().contains("Ça’"), "long words: the details stay and the words are cut, whole")
	var tail := u.right(9)
	var whole := true
	for i in tail.length():
		if tail[i] == "%" and i + 2 >= tail.length():
			whole = false
	_check(whole, "long words: it doesn't end halfway through an encoded character (%s)" % tail)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("  ok   ", label)
	else:
		_failures += 1
		print("  FAIL ", label)
