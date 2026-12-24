class_name MenuScene
extends Control
## The main menu's backdrop (issue #208): Sinoi asleep in his boat at sunset,
## laid bottom-centred at 1x, its sky and sea carried on to the sides of a
## wider screen (#526) (assets/placeholder/menu/menu_sunset, tag
## "sleep"), with the sky's top colour above it on tall screens and a Zzz
## drawn at the sheet's "zzz" slice, so it needs no translation.
##
## Since #702 the boat, Sinoi and his rod are layers on the sky's canvas
## (Deovandski, 2026-12-12: "the boat that appears on the main menu should
## link up with the boat color the user has picked. Let's have the fishing
## rod also map into the current best rod the player has bought"): the hull
## (menu/menu_boat) takes the tailor's boat paint, the rod (menu/menu_rod)
## shows the one he carries (tag <weight>_<ball>), and Sinoi (menu/menu_sinoi)
## carries the "zzz" slice. Now and then something pops up in the water
## (game/data/menu_events.json): every second a roll of 1 in 39 (9 seconds
## until #787, 3 until #878: "1/39 every 1 sec"), then one
## of the list, each as likely (Deovandski on #703: "Have something appear at
## 1/39 chance in the background every 9 seconds, and then one of those will
## happen with equal probability. Keep a list in case we add more random
## events"): the True Sanbi King's shadow, a Winga, a leaping Sanbi...
##
##   add_child(MenuScene.new())   # full screen, behind the buttons

const SHEET := "res://assets/placeholder/menu/menu_sunset"
const TOP := Color("262b44")        # the sky's top row, for screens taller than the art
## A screen wider than the art (issue #526) gets the sky and sea carried on
## to both sides: strips this wide from the art's own edges, each one flipped,
## so every seam meets its mirror image and the bands run on unbroken.
const EDGE := 32.0

## The art's horizon row (the illustrator brief: horizon at y 252).
const HORIZON := 252.0

## Where the horizon goes down the screen (issue #552: on a landscape screen
## the title sits in the sky above it); -1 lays the art on the screen's bottom.
## Never so high that the sea stops short of the bottom.
var horizon_at := -1.0:
	set(value):
		horizon_at = value
		queue_redraw()

## Where the boat's middle goes across the screen (issue #552: the right
## half on a landscape screen); -1 is the screen's middle.
var center_x := -1.0:
	set(value):
		center_x = value
		queue_redraw()

var _sheet: Sheet
var _t := 0.0
## The art and its tag: the menu's own by default; Dev Mode's pier (#622)
## sets them before the scene enters the tree.
var sheet_path := SHEET
var tag := "sleep"

const LAYERS := "res://assets/placeholder/menu/"
const EVENTS := "res://data/menu_events.json"
## Whether the boat, Sinoi and his rod are drawn over the sky (not on Dev
## Mode's pier).
var boat := true
var _hull: Sheet
var _hull_tex: Texture2D
var _sinoi: Sheet
var _rod: Sheet
var _rod_tag := ""
var _event: Dictionary = {}   # the one playing: {"id", "sheet": Sheet, "tag"}
var _event_t := 0.0
var _roll := 0.0
static var _events_data: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The home screen's sky is a tailor's skin (#632); another sheet set
	# before (Dev Mode's pier) stays.
	if sheet_path == SHEET:
		sheet_path = _tailored_sky()
		add_to_group(Styles.WEARS)
	_sheet = Sheet.open(sheet_path)
	boat = boat and sheet_path.get_file().begins_with("menu_")
	if boat:
		_hull = Sheet.open(LAYERS + "menu_boat")
		_sinoi = Sheet.open(LAYERS + "menu_sinoi")
		_rod = Sheet.open(LAYERS + "menu_rod")
		refresh_gear()


func _tailored_sky() -> String:
	return "res://assets/placeholder/" + str(Styles.skin("sky").get("art", "menu/menu_sunset"))


## The sky and the boat's paint again, when the Wardrobe changes them.
func restyle() -> void:
	if sheet_path != _tailored_sky():
		sheet_path = _tailored_sky()
		_sheet = Sheet.open(sheet_path)
	refresh_gear()


## Reads the boat paint and the rod he carries from the save (call again
## after either changes).
func refresh_gear() -> void:
	var saves := get_node_or_null("/root/SaveManager")
	var save: Dictionary = saves.data if saves != null else {}
	if _hull != null:
		_hull_tex = BoatPaint.paint(_hull.texture, str(Styles.skin("boat").get("paint", "")))
	_rod_tag = rod_tag(save)
	queue_redraw()


## The menu rod's tag for the rod Sinoi carries: "<weight>_<ball>", like
## "light_pearl" (the starter) or "heavy_sapphire" (the legend rod).
static func rod_tag(save: Dictionary) -> String:
	var rod: Dictionary = Gear.starter()
	if save.has("play"):
		rod = Gear.carried(Bags.backpack(save.play)).rod
	return "%s_%s" % [str(rod.get("weight", "light")), str(rod.get("ball", "pearl"))]


## The list of things that pop up in the water, and how often.
static func events_data() -> Dictionary:
	if _events_data.is_empty():
		var file := FileAccess.open(EVENTS, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_events_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {"events": []}
	return _events_data


static func every() -> float:
	return float(events_data().get("every", 3.0))


static func odds() -> int:
	return maxi(1, int(events_data().get("odds", 39)))


## One of the events, each as likely as the others unless it has a 'weight'.
static func pick_event(roll: float) -> Dictionary:
	var list: Array = events_data().get("events", [])
	var total := 0.0
	for e in list:
		total += float(e.get("weight", 1.0))
	var at := roll * total
	for e in list:
		at -= float(e.get("weight", 1.0))
		if at < 0.0:
			return e
	return list.back() if not list.is_empty() else {}


## Plays an event now: its id ("king", "winga"...) or a random one ("").
## Debug, screenshots and the tests call it.
func play_event(id := "") -> void:
	var e := {}
	if id == "":
		e = pick_event(randf())
	else:
		for x in events_data().get("events", []):
			if str(x.id) == id:
				e = x
	if e.is_empty():
		return
	var sheet := Sheet.open("res://assets/placeholder/" + str(e.sheet))
	if sheet == null:
		return
	_event = {"id": str(e.id), "sheet": sheet, "tag": str(e.get("tag", "play"))}
	_event_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	if boat:
		if not _event.is_empty():
			_event_t += delta
			if _event_t >= (_event.sheet as Sheet).length(str(_event.tag)):
				_event = {}
		else:   # no roll while one plays, however long it is (#787)
			_roll += delta
			if _roll >= every():
				_roll -= every()
				if randi() % odds() == 0:   # scenery: live, not seeded
					play_event()
	queue_redraw()


## Where the art's top-left goes: centred, its bottom on the screen's bottom.
func origin() -> Vector2:
	if _sheet == null:
		return Vector2.ZERO
	var mid := center_x if center_x >= 0.0 else size.x / 2.0
	return Vector2(floorf(mid - _sheet.size.x / 2.0), horizon_y() - HORIZON)


## The horizon's row on a screen `height` tall (the scene's own by default).
func horizon_y(height := -1.0) -> float:
	if _sheet == null:
		return 0.0
	var h := height if height >= 0.0 else size.y
	var y := h - _sheet.size.y
	if horizon_at >= 0.0:
		y = maxf(y, floorf(horizon_at - HORIZON))
	return y + HORIZON


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), TOP)
	if _sheet == null:
		return
	var at := origin()
	var frame := _sheet.frame_at(tag, _t)
	_sheet.draw(self, frame, at)
	_draw_sides(frame, at)
	var snorer := _sheet
	if boat and _sinoi != null:
		if not _event.is_empty():
			var es: Sheet = _event.sheet
			es.draw(self, es.frame_at(str(_event.tag), _event_t, false), at)
		var f := _sinoi.frame_at(tag, _t)
		if _rod != null:
			var rod_tag := _rod_tag if _rod.has_tag(_rod_tag) else "light_pearl"
			_rod.draw(self, _rod.frame_at(rod_tag, _t), at)
		_sinoi.draw(self, f, at)
		if _hull != null and _hull_tex != null:
			var hf := _hull.frame_at(tag, _t)
			draw_texture_rect_region(_hull_tex, Rect2(at.round(), _hull.size), _hull.frames[hf])
		snorer = _sinoi
		frame = f
	# His snore: three z's rising from his mouth and fading, one after another.
	var mouth := snorer.slice("zzz", frame)
	if mouth.x < 0.0:
		return
	var font := ThemeDB.fallback_font
	for k in 3:
		var p := fmod(_t * 0.5 + k / 3.0, 1.0)
		var pos := at + mouth + Vector2(4.0 + p * 10.0 + sin(p * 6.0) * 2.0, -p * 22.0)
		var size_px := 6 + k
		var c := Color(1, 1, 1, 1.0 - p)
		draw_string_outline(font, pos.round(), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 2, Color(0.1, 0.08, 0.15, 1.0 - p))
		draw_string(font, pos.round(), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)


## The sides beyond the art: its left and right edge strips, repeated outward,
## every other one flipped, so the sunset and the sea carry on to the edges.
func _draw_sides(frame: int, at: Vector2) -> void:
	# Off the screen's left edge (the boat moved right on a landscape screen,
	# #552) the left side needs nothing, but the right may still.
	var src: Rect2 = _sheet.frames[frame]
	var w := minf(EDGE, src.size.x / 2.0)
	var h := src.size.y
	var left_strip := Rect2(src.position, Vector2(w, h))
	var right_strip := Rect2(src.position + Vector2(src.size.x - w, 0.0), Vector2(w, h))
	var k := 0
	var x := at.x
	while x > 0.0:
		# Flipped first: the strip next to the art mirrors the art's own edge.
		var flipped := k % 2 == 0
		_strip(left_strip, Rect2(x - w, at.y, w, h), flipped)
		x -= w
		k += 1
	k = 0
	x = at.x + src.size.x
	while x < size.x:
		_strip(right_strip, Rect2(x, at.y, w, h), k % 2 == 0)
		x += w
		k += 1


func _strip(source: Rect2, dest: Rect2, flipped: bool) -> void:
	if not flipped:
		draw_texture_rect_region(_sheet.texture, dest, source)
		return
	# Mirrored: draw it at the origin through a transform that flips x.
	draw_set_transform(Vector2(dest.end.x, dest.position.y), 0.0, Vector2(-1.0, 1.0))
	draw_texture_rect_region(_sheet.texture, Rect2(Vector2.ZERO, dest.size), source)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
