extends SceneTree
## Play's webcomic intro (issue #57).

const IntroScript := preload("res://scripts/intro.gd")
const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _init() -> void:
	for name in ["intro_1_sleep", "intro_2_wake", "intro_3_steen", "intro_4_rod"]:
		var sheet := Sheet.open("res://assets/placeholder/intro/" + name)
		_check(sheet != null and sheet.frames.size() >= 2 and sheet.tags.size() == 1, "%s is an animated sheet" % name)
	_check(Sheet.open("res://assets/placeholder/intro/intro_1_sleep").size == Vector2(176, 96), "wide panels are 176 x 96")
	_check(Sheet.open("res://assets/placeholder/intro/intro_2_wake").size == Vector2(86, 90), "small panels are 86 x 90")
	_check(SaveManagerScript.default_data().play.intro_seen == false, "a new game hasn't seen the intro")

	var intro: Control = IntroScript.new()
	for panel in intro._panels:
		_check(typeof(panel[2]) == TYPE_VECTOR2 and Sheet.open(IntroScript.ART + str(panel[0])).has_tag(str(panel[1])), "panel %s has its tag and a place on the page" % panel[0])
	_check(intro.shown() == 0, "no panel before the first comes in")
	intro._time = 0.5
	_check(intro.shown() == 1, "the first panel comes in on its own")
	intro.advance()
	_check(intro.shown() == 2, "a tap brings the next panel in")
	intro.advance()
	intro.advance()
	_check(intro.shown() == 4, "taps bring in all four")
	intro.free()

	if _failures == 0:
		print("All intro tests passed.")
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("  FAIL ", label)
