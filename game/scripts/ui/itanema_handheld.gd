class_name ItanemaHandheld
extends Control
## Itanema on the world map, as a little egg-shaped handheld pet (issue
## #839; Deovandski: "In the world map, left bottom, a small animated
## Tamagotchi will always exist for Itanema (its looks will map to the fight
## box skin currently choose)"; from the Deovandski site's PixelPet). Its
## shell and screen take the fight box look (styles.json, data/itanema.json
## 'shells'); on the screen, her face shows her mood, and she blinks now and
## then. A tap opens her panel. The map hides it at home in Sanbi unless
## she's sad (ItanemaCare.on_screen, issue #849).
##
##   var pet := ItanemaHandheld.new()
##   pet.px = 1                       # screen pixels to a pixel of art
##   pet.show_for(SaveManager.data)
##   add_child(pet)

const SIZE := Vector2(22, 26)
const OUT := Color("110e16")
const FACE := [
	"..IIIIIIII..",
	".IIIIIIIIII.",
	".IILLLLLLII.",
	".ILLLLLLLLI.",
	".IL.LLLL.LI.",
	".ILLLLLLLLI.",
	".ILLLLLLLLI.",
	"..LLLLLLLL..",
	"...LLLLLL...",
	"....LLLL....",
]
const MOUTHS := {
	"happy": ["......", "..M..M", "...MM."],
	"fine": ["......", "..MMMM", "......"],
	"sad": ["......", "...MM.", "..M..M"],
	"very_sad": ["......", "...MM.", "..M..M"],
}

var px := 1
var _mood := "fine"
var _shell := Color("e8e0c8")
var _screen := Color("a3b49b")
var _ink := Color("232b23")
var _time := 0.0
var _blink := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = SIZE * px
	set_process(not AccessSettings.calm)


## Her mood and the fight box look from the save.
func show_for(save: Dictionary) -> void:
	_mood = str(ItanemaCare.mood(save).get("id", "fine"))
	var look_id := Styles.active(save, "minigames")
	var look: Dictionary = Styles.find(look_id).get("look", Styles.find("lcd").get("look", {}))
	_screen = Color(str(look.get("backdrop", "a3b49b")))
	_ink = Color(str(look.get("ink", "232b23")))
	var shells: Dictionary = ItanemaCare.config().get("shells", {})
	_shell = Color(str(shells[look_id])) if shells.has(look_id) else _screen.lightened(0.35)
	tooltip_text = tr("Itanema")
	queue_redraw()


func _get_minimum_size() -> Vector2:
	return SIZE * px


## She blinks for a moment every few seconds; redraw only then.
func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	var blink := fposmod(_time, 4.0) > 3.85
	if blink != _blink:
		_blink = blink
		queue_redraw()


func _draw() -> void:
	var p := float(px)
	var dark := _shell.darkened(0.35)
	# The egg: an ellipse, a little flatter at the bottom, outlined.
	var inside := {}
	for y in int(SIZE.y):
		for x in int(SIZE.x):
			var ry := 13.0 if y < 13.5 else 12.0
			if pow((x - 10.5) / 10.5, 2) + pow((y - 13.5) / ry, 2) <= 1.0:
				inside[Vector2i(x, y)] = true
	for cell in inside:
		var edge := false
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not inside.has(cell + n):
				edge = true
		_dot(cell.x, cell.y, OUT if edge else _shell, p)
	# The screen.
	for y in 12:
		for x in 14:
			_dot(4 + x, 6 + y, dark if x in [0, 13] or y in [0, 11] else _screen, p)
	var skin := _screen.lerp(_ink, 0.55)
	for y in FACE.size():
		var row: String = FACE[y]
		for x in row.length():
			match row[x]:
				"I":
					_dot(5 + x, 7 + y, _ink, p)
				"L":
					_dot(5 + x, 7 + y, skin, p)
	for x in [3, 8]:
		_dot(5 + x, 11, skin if _blink else _ink, p)
	var mouth: Array = MOUTHS.get(_mood, MOUTHS.fine)
	for y in mouth.size():
		var row: String = mouth[y]
		for x in row.length():
			if row[x] == "M":
				_dot(8 + x, 12 + y, _ink, p)
	if _mood in ["sad", "very_sad"]:
		_dot(7, 13, Color("9fe8f5"), p)   # a tear
	# Three buttons.
	for i in 3:
		_dot(6 + i * 4, 20 + (1 if i == 1 else 0), dark, p, 2)


func _dot(x: int, y: int, c: Color, p: float, w := 1) -> void:
	draw_rect(Rect2(Vector2(x, y) * p, Vector2(w, 1) * p), c)
