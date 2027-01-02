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
## Now and then he mumbles a line in a speech bubble (issue #210,
## data/sinoi_lines.json): casting, waiting, hooking, straining, catching
## (big catches get their own), losing one.
##
## In the test screens, tapping the view switches to the next spot.

signal spot_changed(id: String)

const LINE := Color("c0cbdc")
const HUD := Color("262b44")
const TAGS_WITH_LINE := ["wait", "hook", "reel", "strain", "shake", "tug"]

## The fight box this scene sits above (it reads its layout and state).
## Until the night art exists (issue #48), night scenes are tinted this colour.
## The night: the lore's moonlight green (issue #838; Deovandski: "See
## illustrations on Vol 1 and also world lore on night tint. It's into
## greenish"). World Lore, Vraki Night: "The night sky uses the color palette
## in the Moon section. #61f878"; Vol 1's moonlit night illustration (6_1)
## lights its scene the same green, blue about half of green in both. The
## scene is multiplied by it, so it's the moon's green darkened.
const NIGHT_TINT := Color(0.36, 0.62, 0.31)
const SUNSET_TINT := Color(1.0, 0.72, 0.55)
const SUNRISE_TINT := Color(1.0, 0.82, 0.7)


## The scene's tint at minute `m` of the day: white by day, the night's blue
## by night. It turns over the whole timehunk before sunset and sunrise (two
## half timehunks, 40 seconds of fishing; issue #834, Deovandski: "it's
## transitioning too fast. The transition start 1 time hunk before the switch
## from "monna" "sunna" time. Same from day to night"): day to the sunset's
## orange over the first half, orange to night over the second, full night as
## the watch turns to Nighttime; night to the sunrise's pink to day the same
## way before sunrise.
##
## Under clouds the night is darker (#838: "make nighttime darker if
## cloudy"): `weather` darkens it by its 'night_dark' in weather.json, eased
## in over the dusk and out over the dawn.
static func tint_at(m: float, weather := "clear") -> Color:
	var blend := TimeKeeper.half_minutes()   # each half of the timehunk
	var tint := Color.WHITE
	var night := 0.0   # how much of the night it is, 0 by day to 1
	var into_dusk := fposmod(m - (TimeKeeper.sunset() - 2.0 * blend), TimeKeeper.DAY)
	var into_dawn := fposmod(m - (TimeKeeper.start() - 2.0 * blend), TimeKeeper.DAY)
	if into_dusk < 2.0 * blend:
		var k := into_dusk / blend
		tint = Color.WHITE.lerp(SUNSET_TINT, k) if k < 1.0 else SUNSET_TINT.lerp(NIGHT_TINT, k - 1.0)
		night = k / 2.0
	elif into_dawn < 2.0 * blend:
		var k := into_dawn / blend
		tint = NIGHT_TINT.lerp(SUNRISE_TINT, k) if k < 1.0 else SUNRISE_TINT.lerp(Color.WHITE, k - 1.0)
		night = 1.0 - k / 2.0
	elif TimeKeeper.is_night_at(m):
		tint = NIGHT_TINT
		night = 1.0
	var dark := float(Weather.config().get("night_dark", {}).get(weather, 0.0)) * night
	if dark > 0.0:
		tint = Color(tint.r * (1.0 - dark), tint.g * (1.0 - dark), tint.b * (1.0 - dark), tint.a)
	return tint
## The season the backgrounds are drawn in (issue #154): "spring", "summer",
## "fall" or "winter" (Seasons.of(day)). Set it before set_spot(); "" is summer.
## The phone's column: every spot is laid out for it, and a wider layer
## (320, #521) keeps it in its middle.
const PHONE_WIDTH := 180.0

var season := ""

var stage: FightStage
## A landscape screen (issue #552) puts the fight box beside the scene: then
## Sinoi's feet go at (`sinoi_x`, `stand_at`), in the screen's left column,
## not in the middle above the box's meter. -1: unset.
var sinoi_x := -1.0
var stand_at := -1.0
## Rows above this belong to the screen's own controls.
var scene_top := 0.0
## Where his battery was last drawn, in the scene (#859: the quests' names stay clear of it).
var battery_rect := Rect2()
## His energy, as a battery over his head (issues #59, #798); -1 hides it.
var energy := -1:
	set(value):
		energy = value
		queue_redraw()
var energy_max := 10
## How much of the bar in use is left, 0..1 (issue #467: a bar is a timehunk
## of fishing, so the top one empties as he fishes).
var energy_part := 1.0
## On his last bar (issue #467): his wait
## lines are tired ones half the time.
var tired := false
## Waiting for a bite (issue #467): no fish on the line yet, he watches the
## bobber.
var waiting := false
## Ignore taps (a dialog is open).
var locked := false
var spot_id := ""
## False on a trip: the spot is where Sinoi went, so taps don't switch it.
var switchable := true
## Whether the spot's name is drawn at the top left (the Debug Fish games
## screen has a picker there instead, #616).
var show_name := true
## Shown top-left instead of the spot's name (a trip shows where Sinoi is,
## since places without their own background borrow one).
var title := ""
## False: Sinoi stands with no rod and no line (Dev Mode's Background &
## Day/Night Cycle, issue #824).
var holds_rod := true
## Today's weather (#838): it decides the clouds (weather.json 'clouds').
var weather := "clear":
	set(value):
		weather = value
		queue_redraw()

var _info := {}           # the spot's JSON (stand line, horizon)
var _layers := {}         # layer name -> Texture2D
var _water: Sheet
var _boat := {}           # {"back", "front", "stand"}
var _sinoi: Sheet
var _rod: Sheet
var _bobber: Sheet
var _line_color := LINE
var _glows := false   # the lantern float: lit at night (#632)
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
var _lines := {}          # data/sinoi_lines.json
var _say := ""            # the line in his bubble ("" when quiet)
var _say_left := 0.0
var _quiet := 0.0         # cooldown before the next line
var _next_wait := 9.0     # seconds of bobber-watching before a wait line
## A moment the wait lines borrow from half the time (issue #435: "steen_out",
## "steen_itchy" or "steen_bad" while he goes without Steen; "" for none).
var wait_moment := ""
var _rng := RandomNumberGenerator.new()
var _was_strain := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_sinoi = Sheet.open("res://assets/placeholder/characters/sinoi")
	_rod = Sheet.open("res://assets/placeholder/characters/sinoi_rod")
	add_to_group(Styles.WEARS)
	restyle()
	_lines = _read_json("res://data/sinoi_lines.json")
	_rng.randomize()
	if spot_id == "":
		set_spot(SpotCatalog.for_region(""))


## The float, the line and the boat's paint are the tailor's skins (#632),
## read again when the Wardrobe changes them.
func restyle() -> void:
	_bobber = Sheet.open("res://assets/placeholder/" + str(Styles.skin("bobber").get("art", "fx/bobber")))
	_line_color = Color(str(Styles.skin("line").get("color", LINE.to_html(false))))
	_glows = bool(Styles.skin("bobber").get("glow", false))
	if spot_id != "":
		_paint_boat(str(SpotCatalog.spot(spot_id).get("boat", "shore")))
	queue_redraw()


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
			var path := Art.find("%s_%s.png" % [base, layer])
			if ResourceLoader.exists(path):
				_layers[layer] = load(path)
				break
	_water = Sheet.open((seasonal if FileAccess.file_exists(seasonal + "_water.json") else art) + "_water")
	_info = _read_json(Art.find(art + ".json"))
	if _layers.has("sky"):
		_sky_top = (_layers.sky as Texture2D).get_image().get_pixel(0, 0)
	_paint_boat(str(s.get("boat", "shore")))
	spot_changed.emit(spot_id)
	queue_redraw()


func _paint_boat(id: String) -> void:
	_boat.clear()
	var b := SpotCatalog.boat(id)
	var boat_art := str(b.get("art", ""))
	if boat_art != "":
		var meta := _read_json(Art.find(boat_art + ".json"))
		var paint := str(Styles.skin("boat").get("paint", ""))   # the tailor's boat paint (#632)
		_boat = {
			"back": BoatPaint.paint(Art.tex(boat_art + "_back.png"), paint),
			"front": BoatPaint.paint(Art.tex(boat_art + "_front.png"), paint),
			"stand": Vector2(float(meta.get("stand", {}).get("x", 0)), float(meta.get("stand", {}).get("y", 0))),
		}


## Sinoi holds up the fish (`icon`, 16 px) until release().
func caught(icon: Texture2D, big := false) -> void:
	_held_fish = icon
	_play("catch", true)
	_queue.clear()
	say("big" if big else "catch", true)


## A held pose for the Journal's photo (#727): `tag` played once and held on
## its last frame, `held` in his hands where the pose has a hold point (the
## catch); nothing said.
func pose(tag: String, held: Texture2D = null) -> void:
	_held_fish = held
	_queue.clear()
	_say = ""
	_quiet = 1.0e9
	_play(tag, true)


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
	say("lost", true)


## Sinoi mumbles a line for `moment` (cast, wait, hook, strain, catch, big,
## lost), if it's his turn: not too often (cooldown), and only some of the
## time unless `sure`. Returns the line ("" if he stays quiet).
func say(moment: String, sure := false) -> String:
	var options: Array = _lines.get("lines", {}).get(moment, [])
	if options.is_empty() or (_quiet > 0.0 and not sure):
		return ""
	if not sure and _rng.randf() >= float(_lines.get("chance", 0.5)):
		return ""
	_say = tr(str(options[_rng.randi() % options.size()].say))
	_say_left = float(_lines.get("show", 2.6))
	_quiet = float(_lines.get("cooldown", 6.0))
	queue_redraw()
	return _say


## The line in his bubble right now ("" when quiet; tests read it).
func saying() -> String:
	return _say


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
	if waiting:
		return "wait"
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
	var intro := stage != null and stage.intro_showing()
	# The scenery holds still behind the fight's intro card (issue #964): the
	# water, the clouds and the float stop, so the card is what moves. Sinoi
	# goes on, or a card that opens as he casts would leave him frozen mid-cast.
	if not intro:
		_time += delta
	_tag_time += delta
	_read_trend(delta)
	if _one_shot:
		if not _hold_last and _sinoi != null and _tag_time >= _sinoi.length(_tag):
			_next()
	if not _one_shot:
		var want := _auto()
		if _was_intro and not intro and stage != null and not stage.held:
			# The player touched the box: strike.
			_queue = []
			_play("hook", false)
			say("hook")
		elif want == "wait" and _last_auto != "wait" and _last_auto != "":
			_queue = ["wait"]
			_play("cast", false)
			say("cast")
		elif want != _tag:
			_tag = want
			_tag_time = 0.0
		if not _one_shot:
			_last_auto = want
	_was_intro = intro
	_update_say(delta)
	queue_redraw()


func _update_say(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if _say != "":
		_say_left -= delta
		if _say_left <= 0.0:
			_say = ""
	# Watching the bobber: a mumble now and then.
	if _tag == "wait" and _say == "":
		_next_wait -= delta
		if _next_wait <= 0.0:
			var every: Array = _lines.get("wait_every", [7.0, 13.0])
			_next_wait = _rng.randf_range(float(every[0]), float(every[1]))
			var moment := "wait"
			if wait_moment != "" and _rng.randf() < 0.5:
				moment = wait_moment
			if tired and _rng.randf() < 0.5:   # issue #467
				moment = "tired"
			say(moment, true)
	# A hard pull starts.
	var strain := _tag == "strain"
	if strain and not _was_strain:
		say("strain")
	_was_strain = strain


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
	if stand_at >= 0.0:
		return floorf(stand_at)
	if stage != null:
		return floorf(stage.position.y + stage.meter_top() - 7.0)
	return floorf(size.y * 0.4)


func _draw() -> void:
	# x0 is where the phone's 180-wide column starts; a wider layer (#521)
	# puts its own middle 180 there and shows the rest on wider screens.
	var x0 := floorf((size.x - PHONE_WIDTH) / 2.0)
	if sinoi_x >= 0.0:
		x0 = floorf(sinoi_x - float(_info.get("stand_x", 36)))
	var y0 := _stand_y() - float(_info.get("stand_y", 150))
	# Taller than the art: the sky's top colour fills the rest.
	draw_rect(Rect2(0, 0, size.x, maxf(y0, 0.0) + 1.0), _sky_top)
	draw_rect(Rect2(0, y0 + 398.0, size.x, size.y), Color("262b44"))   # the deep, on under the art of a tall phone
	_tiled(_layers.get("sky"), x0, y0, 0.0)
	_draw_clouds(x0, y0)
	_tiled(_layers.get("far"), x0, y0, 0.0)
	if _water != null:
		var wf := _water.frame_at("loop", _time)
		var ww := _water.size.x
		var left := _layer_left(x0, ww)
		var x := left - ceilf(left / ww) * ww
		while x < size.x:
			_water.draw(self, wf, Vector2(x, y0))
			x += ww
	_tiled(_layers.get("near"), x0, y0, 0.0)
	# The boat (back), Sinoi and his rod, the line, the boat (front).
	var stand_x := x0 + float(_info.get("stand_x", 36))
	var feet_y := _stand_y()
	if energy >= 0:
		_draw_energy(Vector2(stand_x, feet_y))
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
		if _rod != null and holds_rod:
			_rod.draw(self, frame, at)
		var tip := _rod.slice("rod_tip", frame) if _rod != null and holds_rod else Vector2(-1, -1)
		var cast_released: bool = _tag != "cast" or frame - _sinoi.tags["cast"].x >= 5
		if tip.x >= 0.0 and _tag in TAGS_WITH_LINE + ["cast"] and cast_released:
			var from := at + tip
			var to := _line_end(from)
			var in_game := not (_tag in ["wait", "cast"]) and stage != null and stage.mode != null and stage.mode.own_line()
			if not in_game:   # the new fishing fight draws its own, from its reel
				draw_line(from + Vector2(0.5, 0.5), to + Vector2(0.5, 0.5), _line_color, 1.0)
			if _tag in ["wait", "cast"] and _bobber != null:
				if _glows and TimeKeeper.is_night(Styles._game_save()):
					draw_circle(to, 6.0, Color(1.0, 0.9, 0.5, 0.18))
					draw_circle(to, 3.5, Color(1.0, 0.9, 0.5, 0.25))
				_bobber.draw(self, _bobber.frame_at("bob", _time), to - Vector2(4, 4))
		if _tag == "catch" and _held_fish != null:
			var hold := _sinoi.slice("hold", frame)
			if hold.x >= 0.0:
				draw_texture(_held_fish, (at + hold - _held_fish.get_size() / 2.0).round())
	if not _boat.is_empty():
		draw_texture(_boat.front, boat_at)
	_tiled(_layers.get("fg"), x0, y0, 0.0)
	if _say != "" and _sinoi != null:
		var anchor2: Dictionary = _sinoi.meta.get("anchor", {"x": 20, "y": 46})
		_draw_bubble(Vector2(stand_x, feet_y - float(anchor2.y) + 12.0))
	# The screen's own rows (pickers, stats) sit on a plain strip.
	if scene_top > 0.0:
		draw_rect(Rect2(0, 0, size.x, scene_top), HUD)
	if not show_name:
		return
	var spot_name := title if title != "" else tr(str(SpotCatalog.spot(spot_id).get("name", "")))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(4, scene_top + 11), spot_name + ("  >" if switchable else ""), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, 0.75))


## His line in a small bubble over his head, its tail pointing down at him;
## kept on screen and below the screen's own rows.
func _draw_bubble(head: Vector2) -> void:
	var font := ThemeDB.fallback_font
	var fs := 7
	var w := font.get_string_size(_say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var box := Rect2(Vector2(head.x - 6.0, head.y - 15.0), Vector2(w + 8.0, 11.0))
	box.position.x = clampf(box.position.x, 2.0, maxf(2.0, size.x - box.size.x - 2.0))
	box.position.y = maxf(box.position.y, scene_top + 14.0)
	box.position = box.position.round()
	var tail := [Vector2(head.x - 1.0, box.end.y), Vector2(head.x + 3.0, box.end.y), Vector2(head.x, box.end.y + 3.0)]
	draw_rect(box.grow(1.0), Color("181425"))
	draw_colored_polygon(PackedVector2Array([tail[0] + Vector2(-1, 0), tail[1] + Vector2(1, 0), tail[2] + Vector2(0, 1)]), Color("181425"))
	draw_rect(box, Color("f3e3b3"))
	draw_colored_polygon(PackedVector2Array(tail), Color("f3e3b3"))
	draw_string(font, box.position + Vector2(4.0, 8.0), _say, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("262b44"))


## His battery, over his head (#798; Deovandski: "On the fight screen it
## will still be the same battery render but larger"): the world map's and
## the road's battery at twice the size. Drawn before Sinoi.
func _draw_energy(feet: Vector2) -> void:
	var px := 2
	var most := maxi(energy_max, energy)
	var f := 0.0 if energy <= 0 or most <= 0 else clampf((float(energy - 1) + energy_part) / float(most), 0.0, 1.0)
	# In the yellow frame the map's top left has too (#804).
	var at := Vector2(maxf(feet.x - 31.0, 2.0), feet.y - 42.0 - Battery.card_size(px).y).round()
	battery_rect = Rect2(at, Battery.card_size(px))
	Battery.draw_card(self, at, f, px, _time)


## Where the line goes: the bobber on the water while waiting, else down into
## the fight box, where the fish is.
func _line_end(from: Vector2) -> Vector2:
	if _tag in ["wait", "cast"] or stage == null:
		return Vector2(minf(from.x + 34.0, size.x - 10.0), _stand_y() + 9.0).round()
	return (stage.position + stage.line_target()).round()


## The clouds layer, as the weather has it (issue #838; Deovandski: "the
## clouds that currently appear on the bg needs to be detached into their own
## layer for better control of the animation"): none when it's clear; one or
## two passes (the second a little lower and slower, to fill more of the sky),
## in the weather's colour, drifting at its speed.
func _draw_clouds(x0: float, y0: float) -> void:
	var clouds: Texture2D = _layers.get("clouds")
	if clouds == null:
		return
	var look: Dictionary = Weather.config().get("clouds", {}).get(weather, {"passes": 1})
	var color := Color(str(look.get("color", "ffffff")))
	var speed := float(look.get("speed", 2.5))
	var w := float(clouds.get_width())
	for i in int(look.get("passes", 1)):
		_tiled(clouds, x0, y0 + 9.0 * i, fposmod(_time * speed * (1.0 - 0.35 * i) + 97.0 * i, w), color)


## Draws a layer across the whole width, shifted right by `dx` (drifting
## clouds). Its middle PHONE_WIDTH pixels sit on the phone's column at x0;
## a layer is 320 wide (#521), so up to 320 shows once, and only a wider
## screen (a tablet) repeats it. An old 180-wide layer still lines up.
func _tiled(tex: Texture2D, x0: float, y0: float, dx: float, tint := Color.WHITE) -> void:
	if tex == null:
		return
	var w := float(tex.get_width())
	var left := _layer_left(x0, w) + dx
	var x := left - ceilf(left / w) * w
	while x < size.x:
		draw_texture(tex, Vector2(x, y0), tint)
		x += w


## Where a layer `w` wide starts so its middle PHONE_WIDTH pixels begin at x0.
static func _layer_left(x0: float, w: float) -> float:
	return x0 - floorf((w - PHONE_WIDTH) / 2.0)


static func _read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = JSON.parse_string(file.get_as_text())
	return data if typeof(data) == TYPE_DICTIONARY else {}
