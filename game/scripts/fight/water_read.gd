class_name WaterRead
extends Control
## Read the Water (issue #740; proposals doc F9, approved by Deovandski with
## no changes): before the first cast at a spot each day, the water shows its
## signs (a seam where two currents meet, a line of foam, the shade of a bank)
## and Sinoi picks where fish are likely to hold. Where the signs meet is the
## spot. A good read brings the bite sooner and makes the fish's first section
## a little easier (Deovandski, 2026-12-18: both). It can always be skipped.
## Sinoi's Wozefaries blood senses fish and weather (Characters.md).
##
## Deovandski's playtest of 2026-12-22 (#1068): "it's almost like I was playing
## a different game for a little bit and then it suddenly flipped back into
## watching the tackle on top of the water". So the pick is his cast: the float
## drops where he picked, the words say what a good read gives, and Watch the
## Float carries on from that very spot (BiteWatch.start_wait()). A new game's
## first trips skip it until his first fish (taught()): one new thing at a time.
##
## The signs are a seeded roll of the day and the spot (#636): the same day
## at the same spot reads the same in every game. Harder (at night, on water
## high on Hash fish): fewer signs, fainter, and a decoy or two.
##
## Touch: tap the water. A controller (or the keyboard) moves a cursor with
## the stick (the arrows) and picks with A (Enter, Space); B (Esc) skips, and
## so does the Skip button. It fills the fight box like Watch the Float.
##
##   var read := WaterRead.new()
##   stage.box_view().add_child(read)
##   read.chose.connect(func(good): ...)
##   read.skipped.connect(...)
##   read.start(WaterRead.key(day, trip), WaterRead.difficulty_for(night, band))

signal landed(good: bool)   # his float hits the water where he picked
signal chose(good: bool)    # and, a moment later, the wait starts
signal skipped

enum State { IDLE, READING, SHOWN }

const WATER := Color("16324a")       # FightStage.BOX_WATER
const RIPPLE := Color("3d6680")
const SEAM := Color("0b1f31")
const FOAM := Color("eef6fa")        # FightMode.WHITE
const GREEN := Color("06d6a0")       # FightMode.GREEN
const RED := Color("ef476f")         # FightMode.RED
const GOLD := Color("ffd166")        # FightMode.GOLD
const SHOW_TIME := 1.6
const DROP_TIME := 0.35              # the float's fall onto the picked spot
const FLOAT_SCALE := 3.0             # the float, half as big as Watch the Float's
const CURSOR_SPEED := 0.7            # box widths a second, at a full push

var state := State.IDLE
var roll := {}
var cursor := Vector2(0.5, 0.5)      # in the box, 0..1
var picked := Vector2.INF
var good := false
var _show_left := 0.0
var _splashed := false
var _time := 0.0
var _skip: Button
var _float: Sheet


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	use_parent_material = true   # the box's look draws it too
	visible = false


## The tailor's float (#632), again when the Wardrobe changes it.
func restyle() -> void:
	_float = Sheet.open("res://assets/placeholder/" + str(Styles.skin("bobber").get("art", "fx/bobber")))
	queue_redraw()


func _ready() -> void:
	add_to_group(Styles.WEARS)
	restyle()
	_skip = UiParts.small_button(tr("Skip"), skip)
	_skip.focus_mode = Control.FOCUS_NONE   # A picks on the water, B skips
	_skip.set_meta("no_pad_focus", true)
	_skip.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_skip.offset_right = -2.0
	_skip.offset_bottom = -2.0
	add_child(_skip)


## The key of a spot on a day.
static func key(day: int, trip: Dictionary) -> String:
	return "%d|%s|%s|%s|%s" % [day, str(trip.get("place", "")), str(trip.get("kind", "")), str(trip.get("spot", "")), str(trip.get("water", ""))]


## Whether the water hasn't been read at this spot today.
static func due(save: Dictionary, k: String) -> bool:
	var r: Dictionary = save.play.get("water_read", {})
	return int(r.get("day", 0)) != int(save.play.get("day", 1)) or not (r.get("spots", []) as Array).has(k)


## Whether he's ready for it (#1068): not before a new game's first fish, so
## the first thing he learns is the bite.
static func taught(save: Dictionary) -> bool:
	return FirstCatch.stage(save) == FirstCatch.DONE


## Kept in the save (only today's), so a new game or another save reads its own.
static func mark(save: Dictionary, k: String) -> void:
	var day := int(save.play.get("day", 1))
	var r: Dictionary = save.play.get("water_read", {})
	if int(r.get("day", 0)) != day:
		r = {"day": day, "spots": []}
	r.spots.append(k)
	save.play["water_read"] = r


## How hard the read is: harder at night and on water high on Hash fish.
static func difficulty_for(night: bool, band: int) -> float:
	return clampf(0.2 + (0.3 if night else 0.0) + (0.35 if band == 1 or band == 2 else 0.0), 0.0, 1.0)


## The signs on the water: {"hold": Vector2 (0..1), "radius" (0..1),
## "signs": [{"kind": "seam"|"foam"|"shade", "a", "b" or "at", "r", "alpha",
## "decoy"}]}. A seeded roll of the spot and the day (#636).
static func make_roll(k: String, difficulty: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("water_read|" + k).hash()
	var d := clampf(difficulty, 0.0, 1.0)
	var hold := Vector2(rng.randf_range(0.25, 0.75), rng.randf_range(0.3, 0.75))
	var alpha := lerpf(0.85, 0.4, d)
	var kinds := ["seam", "foam", "shade"]
	for i in range(kinds.size() - 1, 0, -1):   # shuffled by the same roll
		var j := rng.randi_range(0, i)
		var t: String = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = t
	var signs: Array = []
	var count := clampi(roundi(lerpf(3.0, 1.0, d)), 1, 3)
	for i in count:
		signs.append(_sign(rng, str(kinds[i]), hold, alpha, false))
	for i in roundi(lerpf(0.0, 2.0, d)):
		var at := hold
		for tries in 12:
			at = Vector2(rng.randf_range(0.15, 0.85), rng.randf_range(0.2, 0.85))
			if at.distance_to(hold) > 0.35:
				break
		signs.append(_sign(rng, str(kinds[rng.randi() % 3]), at, alpha, true))
	return {"hold": hold, "radius": lerpf(0.17, 0.11, d), "signs": signs}


static func _sign(rng: RandomNumberGenerator, kind: String, at: Vector2, alpha: float, decoy: bool) -> Dictionary:
	var ang := rng.randf_range(-PI, PI)
	match kind:
		"seam":
			var half := Vector2.from_angle(ang) * 0.34
			return {"kind": kind, "a": _inside(at - half), "b": _inside(at + half), "alpha": alpha, "decoy": decoy}
		"foam":
			return {"kind": kind, "a": _inside(at + Vector2.from_angle(ang) * 0.32), "b": at, "alpha": alpha, "decoy": decoy}
		_:
			return {"kind": "shade", "at": at + Vector2(rng.randf_range(-0.03, 0.03), rng.randf_range(-0.03, 0.03)), "r": 0.13, "alpha": alpha, "decoy": decoy}


static func _inside(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, 0.04, 0.96), clampf(p.y, 0.12, 0.96))


## Whether a pick at `at` (0..1) is where fish hold; `widen` from Generous timing.
static func is_good(r: Dictionary, at: Vector2, widen := 1.0) -> bool:
	return at.distance_to(r.hold) <= float(r.radius) * widen


func start(k: String, difficulty: float) -> void:
	roll = make_roll(k, difficulty)
	state = State.READING
	cursor = Vector2(0.5, 0.5)
	picked = Vector2.INF
	visible = true
	if _skip != null:
		_skip.visible = true
	queue_redraw()


func is_open() -> bool:
	return state != State.IDLE


## Skip it (the Skip button, B or Esc through the trip screen).
func skip() -> void:
	if state != State.READING:
		return
	state = State.IDLE
	visible = false
	skipped.emit()


## Pick a spot (0..1 in the box).
func pick(at: Vector2) -> void:
	if state != State.READING:
		return
	picked = at
	good = is_good(roll, at, 1.3 if AccessSettings.generous else 1.0)
	state = State.SHOWN
	_show_left = SHOW_TIME
	_splashed = false
	if _skip != null:
		_skip.visible = false
	queue_redraw()


## The PadInput autoload (looked up, so this also works in a test).
func _pad() -> Node:
	return get_node_or_null("/root/PadInput") if is_inside_tree() else null


func _process(delta: float) -> void:
	if state == State.IDLE:
		return
	_time += delta
	if state == State.READING:
		var pad := _pad()
		if pad != null and pad.uses_buttons():
			cursor = (cursor + (pad.stick(1) as Vector2) * CURSOR_SPEED * delta).clamp(Vector2(0.02, 0.02), Vector2(0.98, 0.98))
	elif state == State.SHOWN:
		_show_left -= delta
		if not _splashed and _show_left <= SHOW_TIME - (0.0 if AccessSettings.calm else DROP_TIME):
			_splashed = true
			landed.emit(good)
		if _show_left <= 0.0:
			state = State.IDLE
			visible = false
			chose.emit(good)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var down: bool = (event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if down and state == State.READING and size.x > 0.0 and size.y > 0.0:
		pick(event.position / size)
		accept_event()


## A on a controller (or Enter, Space): pick where the cursor is, whatever has
## the focus. The stick moves the cursor, so it doesn't move the focus too.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or state != State.READING or TopPanel.covers(self):
		return
	var pad := _pad()
	if pad != null and pad.uses_buttons():
		for dir in ["ui_left", "ui_right", "ui_up", "ui_down"]:
			if event.is_action(dir):
				get_viewport().set_input_as_handled()
				return
	if not event.is_action_pressed("ui_accept") or event.is_echo():
		return
	pick(cursor)
	get_viewport().set_input_as_handled()


func _draw() -> void:
	if state == State.IDLE:
		return
	draw_rect(Rect2(Vector2.ZERO, size), WATER)
	for i in 4:
		var y := roundf(size.y * (0.25 + 0.2 * i) + sin(_time * 0.8 + i) * 2.0)
		var x := fposmod(_time * (5.0 + i * 2.0) + i * 37.0, size.x + 40.0) - 40.0
		draw_line(Vector2(x, y), Vector2(x + 20.0 + i * 4.0, y), RIPPLE, 1.0)
	for s in roll.get("signs", []):
		_draw_sign(s)
	var font := ThemeDB.fallback_font
	var shown := state == State.SHOWN
	if shown:
		var hold: Vector2 = (roll.hold as Vector2) * size
		var r := float(roll.radius) * minf(size.x, size.y)
		draw_arc(hold, r, 0.0, TAU, 32, Color(GREEN, 0.9 if good else 0.5), 1.0)
		_draw_cast(picked * size, GREEN if good else RED)
		_word(font, tr("Fish hold here!") if good else tr("Not there"), Vector2(size.x / 2.0, 12.0), 9, GREEN if good else RED)
		if good:
			_lines(font, tr("The bite comes sooner"), 22.0, 7, FOAM)
		return
	_word(font, tr("Read the water"), Vector2(size.x / 2.0, 11.0), 9, GOLD)
	_lines(font, tr("Cast where the signs meet"), 21.0, 7, FOAM)
	var pad := _pad()
	if pad != null and pad.uses_buttons():
		var c := cursor * size
		draw_arc(c, 5.0, 0.0, TAU, 16, Color("181425"), 3.0)
		draw_arc(c, 5.0, 0.0, TAU, 16, GOLD, 1.0)
		var glyph := ButtonGlyph.for_action("ui_accept", "", ButtonGlyph.box_style())
		if glyph != null:
			draw_texture(glyph, (c + Vector2(8.0, -glyph.get_size().y / 2.0)).round())
		var back := ButtonGlyph.for_action("ui_cancel", "", ButtonGlyph.box_style())
		if back != null and _skip != null and _skip.visible:
			draw_texture(back, (_skip.position + Vector2(-back.get_size().x - 2.0, (_skip.size.y - back.get_size().y) / 2.0)).round())


func _draw_sign(s: Dictionary) -> void:
	var alpha := float(s.get("alpha", 0.8))
	match str(s.kind):
		"seam":
			# Where two currents meet: a dark line with the water's ripples bent along it.
			var a: Vector2 = (s.a as Vector2) * size
			var b: Vector2 = (s.b as Vector2) * size
			draw_line(a, b, Color(SEAM, alpha), 3.0)
			var n := (b - a).orthogonal().normalized() * 3.0
			for i in 5:
				var p := a.lerp(b, (i + 0.5) / 5.0)
				draw_line(p + n, p - n * 0.5 + (b - a).normalized() * 3.0, Color(RIPPLE.lightened(0.3), alpha), 1.0)
		"foam":
			# A line of foam: white dots along the current.
			var a: Vector2 = (s.a as Vector2) * size
			var b: Vector2 = (s.b as Vector2) * size
			var steps := maxi(int(a.distance_to(b) / 4.0), 2)
			for i in steps + 1:
				var p := a.lerp(b, float(i) / steps) + Vector2(0, sin(_time * 2.0 + i) * 0.6)
				draw_circle(p.round(), 1.0 if i % 2 == 0 else 0.6, Color(FOAM, alpha))
		_:
			# The shade of a bank or a log: a dark patch.
			var at: Vector2 = (s.at as Vector2) * size
			var r := float(s.r) * minf(size.x, size.y)
			draw_circle(at, r, Color(SEAM, alpha * 0.55))
			draw_arc(at, r, 0.0, TAU, 24, Color(SEAM, alpha * 0.8), 1.0)


## His cast (#1068): the float drops onto the spot he picked, then sits there
## with the rings spreading, where Watch the Float picks it up.
func _draw_cast(at: Vector2, color: Color) -> void:
	var gone := SHOW_TIME - _show_left
	var fall := 1.0 if AccessSettings.calm else clampf(gone / DROP_TIME, 0.0, 1.0)
	if fall >= 1.0:
		var k := clampf((gone - DROP_TIME) / 0.6, 0.0, 1.0)
		draw_arc(at, 9.0 + 9.0 * k, 0.0, TAU, 24, Color(color, 1.0 - 0.5 * k), 1.0)
	if _float == null or _float.texture == null:
		return
	var fs := _float.size * FLOAT_SCALE
	var top := at - fs / 2.0 - Vector2(0.0, (1.0 - fall * fall) * (at.y + fs.y))
	draw_texture_rect_region(_float.texture, Rect2(top.round(), fs), _float.frames[_float.frame_at("bob", _time)])


## Words centred on `at` (their baseline), shrunk to fit the box.
func _word(font: Font, text: String, at: Vector2, font_size: int, color: Color) -> void:
	var fs := font_size
	while fs > 6 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 6.0:
		fs -= 1
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := clampf(at.x - w / 2.0, 3.0, maxf(3.0, size.x - w - 3.0))
	draw_string_outline(font, Vector2(roundf(x), roundf(at.y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color("181425"))
	draw_string(font, Vector2(roundf(x), roundf(at.y)), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


## Words centred under `top`, wrapped onto a second line when they don't fit.
func _lines(font: Font, text: String, top: float, font_size: int, color: Color) -> void:
	var width := size.x - 8.0
	var fs := font_size
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs = 6
	var at := Vector2(4.0, roundf(top))
	draw_multiline_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, 2, 3, Color("181425"))
	draw_multiline_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, fs, 2, color)
