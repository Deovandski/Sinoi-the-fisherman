class_name FishingScene
extends Control
## The space above the fight box (issue #43, docs/white-paper/07-fishing-scene.md):
## the fishing spot, Sinoi on the shore or in his boat, his line going down
## into the water (into the fight box, where the fish is), and Sinoi reacting
## to the fight. It fills the whole screen behind the fight box, so the water
## shows around the box too; the spot's stand line sits just above the meter,
## and taller phones show more sky.
##
## What Sinoi does (tags in the sprite sheet, see Sheet):
## - the fish's intro card: cast, then wait (bobber on the water);
## - the fight starts: hook, then by mode and by how the fight is going:
##   reel (meter steady or rising), strain (meter falling, or the box warning
##   between sections), shake (Shake), tug (Tap Tempo, Beat Notes), reel
##   (Reel Spin);
## - caught: catch (holds the fish up) until the dialog closes, then cast;
## - got away: fail, then cast.
##
## In the test screens, tapping the view switches to the next spot.

signal spot_changed(id: String)

const LINE := Color("c0cbdc")
const HUD := Color("262b44")
const TAGS_WITH_LINE := ["wait", "hook", "reel", "strain", "shake", "tug"]

## The fight box this scene sits above (it reads its layout and state).
## Until the night art exists (issue #48), night scenes are tinted this colour.
const NIGHT_TINT := Color(0.5, 0.56, 0.86)
## The season the backgrounds are drawn in (issue #154): "spring", "summer",
## "fall" or "winter" (Seasons.of(day)). Set it before set_spot(); "" is summer.
var season := ""

var stage: FightStage
## Rows above this belong to the screen's own controls.
var scene_top := 0.0
## Energy bars on the left, behind Sinoi (issue #59); -1 hides them.
var energy := -1:
	set(value):
		energy = value
		queue_redraw()
var energy_max := 10
## Ignore taps (a dialog is open).
var locked := false
var spot_id := ""
## False on a trip: the spot is where Sinoi went, so taps don't switch it.
var switchable := true
## Shown top-left instead of the spot's name (a trip shows where Sinoi is,
## since places without their own background borrow one).
var title := ""

var _info := {}           # the spot's JSON (stand line, horizon)
var _layers := {}         # layer name -> Texture2D
var _water: Sheet
var _boat := {}           # {"back", "front", "stand"}
var _sinoi: Sheet
var _rod: Sheet
var _bobber: Sheet
var _sky_top := Color("124e89")

var _tag := "idle"
var _tag_time := 0.0
var _queue: Array[String] = []   # one-shots to play before going back to auto
var _one_shot := false
var _hold_last := false
var _held_fish: Texture2D
var _time := 0.0
var _was_intro := false
var _last_auto := ""
var _trend := 0.0
var _last_fill := -1.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_sinoi = Sheet.open("res://assets/placeholder/characters/sinoi")
	_rod = Sheet.open("res://assets/placeholder/characters/sinoi_rod")
	_bobber = Sheet.open("res://assets/placeholder/fx/bobber")
	if spot_id == "":
		set_spot(SpotCatalog.for_region(""))


## Shows a spot (data/spots.json), with Sinoi on its shore or in its boat.
func set_spot(id: String) -> void:
	var s := SpotCatalog.spot(id)
	if s.is_empty():
		return
	spot_id = str(s.id)
	var art := str(s.art)
	_layers.clear()
	# The season's version of each layer (issue #154), else summer's (the plain one).
	var seasonal := "%s_%s" % [art, season] if season != "" and season != "summer" else art
	for layer in ["sky", "clouds", "far", "near", "fg"]:
		for base in [seasonal, art]:
			var path := "%s_%s.png" % [base, layer]
			if ResourceLoader.exists(path):
				_layers[layer] = load(path)
				break
	_water = Sheet.open((seasonal if FileAccess.file_exists(seasonal + "_water.json") else art) + "_water")
	_info = _read_json(art + ".json")
	if _layers.has("sky"):
		_sky_top = (_layers.sky as Texture2D).get_image().get_pixel(0, 0)
	_boat.clear()
	var b := SpotCatalog.boat(str(s.get("boat", "shore")))
	var boat_art := str(b.get("art", ""))
	if boat_art != "":
		var meta := _read_json(boat_art + ".json")
		_boat = {
			"back": load(boat_art + "_back.png"),
			"front": load(boat_art + "_front.png"),
			"stand": Vector2(float(meta.get("stand", {}).get("x", 0)), float(meta.get("stand", {}).get("y", 0))),
		}
	spot_changed.emit(spot_id)
	queue_redraw()


## Sinoi holds up the fish (`icon`, 16 px) until release().
func caught(icon: Texture2D) -> void:
	_held_fish = icon
	_play("catch", true)
	_queue.clear()


## The catch dialog closed: Sinoi casts again.
func release() -> void:
	_held_fish = null
	_hold_last = false
	_queue = ["cast"]
	_next()


## The fish got away: Sinoi stumbles, then casts again.
func escaped() -> void:
	_held_fish = null
	_queue = ["cast"]
	_play("fail", false)


## The tag Sinoi is playing right now (tests read it).
func current_tag() -> String:
	return _tag


# --- Sinoi's animation ----------------------------------------------------------------

func _play(tag: String, hold_last: bool) -> void:
	if _sinoi == null or not _sinoi.has_tag(tag):
		return
	_tag = tag
	_tag_time = 0.0
	_one_shot = true
	_hold_last = hold_last


func _next() -> void:
	if not _queue.is_empty():
		_play(_queue.pop_front(), false)
	else:
		_one_shot = false
		_last_auto = ""


## What the fight says Sinoi should be doing (a looping tag).
func _auto() -> String:
	if stage == null or stage.mode == null:
		return "idle"
	if stage.intro_showing():
		return "wait"
	if stage.switching():
		return "strain"
	match stage.mode.id:
		"shake_rub":
			return "shake"
		"tap_tempo", "beat_notes":
			return "tug"
		"reel_spin":
			return "reel"
	return "strain" if _trend < -0.015 else "reel"


func _process(delta: float) -> void:
	_time += delta
	_tag_time += delta
	_read_trend(delta)
	var intro := stage != null and stage.intro_showing()
	if _one_shot:
		if not _hold_last and _sinoi != null and _tag_time >= _sinoi.length(_tag):
			_next()
	if not _one_shot:
		var want := _auto()
		if _was_intro and not intro and stage != null and not stage.held:
			# The player touched the box: strike.
			_queue = []
			_play("hook", false)
		elif want == "wait" and _last_auto != "wait" and _last_auto != "":
			_queue = ["wait"]
			_play("cast", false)
		elif want != _tag:
			_tag = want
			_tag_time = 0.0
		if not _one_shot:
			_last_auto = want
	_was_intro = intro
	queue_redraw()


## How the current meter segment is moving (fills per second, smoothed).
func _read_trend(delta: float) -> void:
	if stage == null or stage.meter.is_empty() or delta <= 0.0:
		return
	var fill: float = stage.meter[clampi(stage.meter_current, 0, stage.meter.size() - 1)]
	if _last_fill >= 0.0 and absf(fill - _last_fill) < 0.2:
		_trend = lerpf(_trend, (fill - _last_fill) / delta, 1.0 - exp(-3.0 * delta))
	_last_fill = fill


# --- Taps (test screens: next spot) -----------------------------------------------------
# The scene takes GUI input (a tap, or a click; phones send taps as mouse
# clicks too) only above the stand line; the fight box reads its own touches.

func _gui_input(event: InputEvent) -> void:
	if locked or not switchable or not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var at: Vector2 = (event as InputEventMouseButton).position
	if at.y > scene_top and at.y < _stand_y() + 6.0:
		set_spot(SpotCatalog.next_after(spot_id))
		accept_event()


# --- Drawing ------------------------------------------------------------------------------

## Where Sinoi's feet (or the boat's waterline) go: just above the meter.
func _stand_y() -> float:
	if stage != null:
		return floorf(stage.position.y + stage.meter_top() - 7.0)
	return floorf(size.y * 0.4)


func _draw() -> void:
	var width := 180.0
	var x0 := floorf((size.x - width) / 2.0)
	var y0 := _stand_y() - float(_info.get("stand_y", 150))
	# Taller than the art: the sky's top colour fills the rest.
	draw_rect(Rect2(0, 0, size.x, maxf(y0, 0.0) + 1.0), _sky_top)
	_tiled(_layers.get("sky"), x0, y0, 0.0)
	_tiled(_layers.get("clouds"), x0, y0, fposmod(_time * 2.5, width))
	_tiled(_layers.get("far"), x0, y0, 0.0)
	if _water != null:
		var wf := _water.frame_at("loop", _time)
		var x := x0 - ceilf(x0 / width) * width
		while x < size.x:
			_water.draw(self, wf, Vector2(x, y0))
			x += width
	_tiled(_layers.get("near"), x0, y0, 0.0)
	# The boat (back), Sinoi and his rod, the line, the boat (front).
	var stand_x := x0 + float(_info.get("stand_x", 36))
	var feet_y := _stand_y()
	if energy >= 0:
		_draw_energy(Vector2(stand_x - 30.0, feet_y))
	var boat_at := Vector2.ZERO
	if not _boat.is_empty():
		var bob := roundf(sin(_time * 1.6))
		boat_at = Vector2(stand_x - _boat.stand.x, _stand_y() + 2.0 - _boat.stand.y + bob)
		draw_texture(_boat.back, boat_at)
		feet_y = boat_at.y + _boat.stand.y
	if _sinoi != null:
		var frame := _sinoi.frame_at(_tag, _tag_time, not _one_shot)
		var anchor: Dictionary = _sinoi.meta.get("anchor", {"x": 20, "y": 46})
		var at := Vector2(stand_x - float(anchor.x), feet_y - float(anchor.y))
		_sinoi.draw(self, frame, at)
		if _rod != null:
			_rod.draw(self, frame, at)
		var tip := _rod.slice("rod_tip", frame) if _rod != null else Vector2(-1, -1)
		var cast_released: bool = _tag != "cast" or frame - _sinoi.tags["cast"].x >= 5
		if tip.x >= 0.0 and _tag in TAGS_WITH_LINE + ["cast"] and cast_released:
			var from := at + tip
			var to := _line_end(from)
			draw_line(from + Vector2(0.5, 0.5), to + Vector2(0.5, 0.5), LINE, 1.0)
			if _tag in ["wait", "cast"] and _bobber != null:
				_bobber.draw(self, _bobber.frame_at("bob", _time), to - Vector2(4, 4))
		if _tag == "catch" and _held_fish != null:
			var hold := _sinoi.slice("hold", frame)
			if hold.x >= 0.0:
				draw_texture(_held_fish, (at + hold - _held_fish.get_size() / 2.0).round())
	if not _boat.is_empty():
		draw_texture(_boat.front, boat_at)
	_tiled(_layers.get("fg"), x0, y0, 0.0)
	# The screen's own rows (pickers, stats) sit on a plain strip.
	if scene_top > 0.0:
		draw_rect(Rect2(0, 0, size.x, scene_top), HUD)
	var spot_name := title if title != "" else tr(str(SpotCatalog.spot(spot_id).get("name", "")))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(4, scene_top + 11), spot_name + ("  >" if switchable else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.75))


## A column of bars standing on the stand line, left of Sinoi: full ones
## gold, used ones dark (issue #59). Drawn before Sinoi, so he's in front.
func _draw_energy(bottom_left: Vector2) -> void:
	var bar := Vector2(7, 3 if energy_max <= 12 else 2)
	var gap := 1.0
	var height := energy_max * (bar.y + gap) + 3.0
	var top := bottom_left.y - height
	draw_rect(Rect2(bottom_left.x - 2.0, top - 2.0, bar.x + 4.0, height + 2.0), Color(0.07, 0.08, 0.15, 0.75))
	for i in energy_max:
		var y := bottom_left.y - 2.0 - (i + 1) * (bar.y + gap) + gap
		var full := i < energy
		draw_rect(Rect2(bottom_left.x, y, bar.x, bar.y), Color("feae34") if full else Color("3a4466"))
		if full:
			draw_rect(Rect2(bottom_left.x, y, bar.x, 1.0), Color("fee761"))


## Where the line goes: the bobber on the water while waiting, else down into
## the fight box, where the fish is.
func _line_end(from: Vector2) -> Vector2:
	if _tag in ["wait", "cast"] or stage == null:
		return Vector2(minf(from.x + 34.0, size.x - 10.0), _stand_y() + 9.0).round()
	return (stage.position + stage.line_target()).round()


## Draws a 180-wide layer across the whole width (tablets are wider), shifted
## right by `dx` (drifting clouds).
func _tiled(tex: Texture2D, x0: float, y0: float, dx: float) -> void:
	if tex == null:
		return
	var w := float(tex.get_width())
	var x := x0 + dx - ceilf((x0 + dx) / w) * w
	while x < size.x:
		draw_texture(tex, Vector2(x, y0))
		x += w


static func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}
