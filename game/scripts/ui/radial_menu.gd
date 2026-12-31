class_name RadialMenu
extends Control
## A wheel of choices around a point (Deovandski, 2026-12-25: "it's going to
## pop up a radio style menu around that for the user to select What they want
## to do … see ark Survival Evolved", white paper chapter 16, "The wheel").
## Every option is a slice with its picture and its name, and a direction picks
## one, so ten options are as near as two.
##
##   var wheel := RadialMenu.new()
##   wheel.options = [{"id": "eat", "icon": tex, "name": tr("Eat"), "about": func() -> Dictionary: …}, …]
##   wheel.around = func() -> Vector2: return pin_on_the_screen   # INF: the middle
##   wheel.middle = SheetArt.new(…)            # what sits in the open middle
##   wheel.chosen.connect(func(id): …)
##   wheel.dismissed.connect(close)
##
## An option can also have "badge" (a small picture on its corner), "count" (a
## number there instead), "price" (in pearls, shown in the picture's place),
## "glow" (true: "press this", like Glow) and "off" (why it can't be taken now:
## it's faded, and taking it only emits `refused`), and "short" (what to call it
## where its name doesn't fit).
##
## - Controller: the left stick points at a slice, A takes it. Or as in ARK:
##   keep A held from the press that opened the wheel, point, and let go. The
##   d-pad and the arrow keys go round it a slice at a time.
## - Mouse: the slice the pointer is on lights up, a click takes it, the right
##   button explains, a click outside the wheel closes it.
## - Touch: a tap takes a slice. A finger that slides over the wheel lights each
##   one, and lifting takes it; lifted in the middle or outside, nothing. A hold
##   explains, a tap outside closes.
##
## With `look_first` (a wheel whose middle shows the picked option: the beds),
## a press on a slice that isn't lit only lights it; a second one, there or on
## the middle, takes it. A mouse has it lit already.
##
## It fills its parent's room and stays wholly inside it, as near the point as
## it can. Whoever opens it is the panel (closes_on_back, close()): WheelMenu.

signal chosen(id: String)
signal refused(id: String)
signal picked(id: String)  # "" when nothing is
signal dismissed()
signal laid_out()          # `centre` and `rim` are set

const HUB := 35.0          # the open middle's radius, unless `hub` says
const MOST := 104.0        # the wheel's radius where there's room
const MARGIN := 4.0        # the picked slice comes out 3, and its outline
const HOLD := 0.45
const SLOP := 6.0
const GROW := 0.16
const CLOSER := -3         # between a name's lines
const INK := Color("0f1622")
const BREAKS := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE   # a Label's
const DIRS := {"ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT, "ui_up": Vector2.UP, "ui_down": Vector2.DOWN}

var options: Array = []
var around := Callable()
var middle: Control
var start := ""            # the option a controller starts on ("": the first)
var hub := HUB
var look_first := false
var spare := Vector2.ZERO  # room to leave beside it on a wide screen (x), over or under it on an upright one (y)
var still := false         # there at once, not growing out of the point

var at := -1               # the picked option, or -1
var rim := MOST
var centre := Vector2.ZERO # of the wheel, on this control
static var _measured := {}
var _want_hub := HUB
var _wheel := Control.new()
var _ring := ColorRect.new()
var _slots: Array[Control] = []
var _sticks: Array[int] = []
var _from_press := false   # A is still down from the press that opened it…
var _pointed := false      # …and has pointed at something since
var _stick_free := false   # it rested since the wheel opened: one still held from the way here points at nothing
var _press := Vector2.INF
var _hold := -1.0
var _held := false
var _was_at := -1          # what was lit before the press
var _laid := Vector2.ZERO
var _t := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	layout_direction = Control.LAYOUT_DIRECTION_LTR   # a wheel has no reading direction
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	for meta in ["pad_focus", "pad_handles", "own_focus_look", "pad_start"]:
		set_meta(meta, true)


func _ready() -> void:
	_want_hub = hub
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wheel)
	var back := Panel.new()   # behind the names, and the middle's ground
	back.name = "Ground"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.add_child(back)
	set_middle(middle)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/radial_menu.gdshader")
	_ring.material = m
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.add_child(_ring)
	for o in options:
		_slots.append(_slot(o))
		_wheel.add_child(_slots.back())
	m.set_shader_parameter("n", options.size())
	m.set_shader_parameter("lit", options.find_custom(func(o): return bool(o.get("glow", false))))
	resized.connect(_lay_out)
	_lay_out()
	if start != "" or _buttons():
		at = maxi(index(start), 0)
	_show_picked()
	_from_press = _buttons() and Input.is_action_pressed("ui_accept")
	if not AccessSettings.calm and not still:
		_wheel.scale = Vector2(0.2, 0.2)
		create_tween().tween_property(_wheel, "scale", Vector2.ONE, GROW).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## What sits in the open middle, instead of what did. The ring covers what's
## wider than it.
func set_middle(art: Control) -> void:
	if middle != null and middle != art and middle.get_parent() == _wheel:
		_wheel.remove_child(middle)
	middle = art
	if art == null or not _wheel.is_inside_tree():
		return
	if art.get_parent() != _wheel:
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wheel.add_child(art)
	_wheel.move_child(art, 1)   # on the ground, under the ring
	_place_middle()


func _place_middle() -> void:
	if middle != null:
		middle.size = middle.get_combined_minimum_size()
		middle.position = ((_wheel.size - middle.size) / 2.0).round()


func index(id: String) -> int:
	return options.find_custom(func(o): return str(o.id) == id)


## An option's picture and name; _lay_out() finds them their places.
func _slot(o: Dictionary) -> Control:
	var slot := Control.new()
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.set_meta("option", str(o.id))
	var pic: Control
	if o.has("price"):
		pic = Money.new(int(o.price), 8, Color("ffd166"))
		(pic as Money).interactive = false
	else:
		pic = TextureRect.new()
		(pic as TextureRect).texture = o.icon
	pic.name = "Picture"
	pic.size = pic.get_combined_minimum_size()
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(pic)
	var words := UiParts.paragraph(str(o.name))
	words.name = "Name"
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_constant_override("line_spacing", CLOSER)
	slot.add_child(words)
	if o.get("badge") != null:
		var badge := TextureRect.new()
		badge.texture = o.badge
		badge.position = Vector2(pic.size.x - 4.0, 1.0)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.set_meta("badge", true)
		pic.add_child(badge)
	elif str(o.get("count", "")) != "":
		var count := CountTag.new(str(o.count))
		# On the picture's corner, clear of a name above it and of a small picture.
		count.position = Vector2(pic.size.x - floorf(pic.size.x / 4.0), minf(1.0, pic.size.y - count.size.y))
		pic.add_child(count)
	if off(o) != "":
		slot.modulate.a = 0.45
	return slot


## Why `o` can't be taken now ("": it can).
static func off(o: Dictionary) -> String:
	return str(o.get("off", ""))


# --- Where everything goes ---------------------------------------------------------------

func _lay_out() -> void:
	if _slots.is_empty() or size == _laid or size.x < 40.0 or size.y < 40.0:
		return
	_laid = size
	rim = floorf(clampf(minf(size.x, size.y) / 2.0 - MARGIN, _want_hub + 20.0, MOST))
	var from := _around()
	var room := Rect2(Vector2.ZERO, size).grow(-(rim + MARGIN))
	centre = from.clamp(room.position, room.end.max(room.position)).round() if from.is_finite() else (size / 2.0).round()
	# Room left for words on one side: over by as little as it takes.
	var axis := Vector2.AXIS_X if ScreenFit.landscape(size) else Vector2.AXIS_Y
	var out := rim + MARGIN + spare[axis]
	if spare[axis] > 0.0 and maxf(centre[axis], size[axis] - centre[axis]) < out:
		var far := size[axis] - out
		centre[axis] = maxf(far, room.position[axis]) if centre[axis] <= size[axis] / 2.0 else minf(out, room.end[axis])
	var half := Vector2.ONE * (rim + MARGIN)
	_wheel.position = centre - half
	_wheel.size = half * 2.0
	_wheel.pivot_offset = (from if from.is_finite() else centre) - _wheel.position   # it grows out of the point
	_ring.size = _wheel.size
	var m := _ring.material as ShaderMaterial
	m.set_shader_parameter("px", _ring.size)
	m.set_shader_parameter("rim", rim)
	var back := _wheel.get_node("Ground") as Panel
	var style := StyleBoxFlat.new()
	style.bg_color = INK
	style.set_corner_radius_all(int(rim))
	back.add_theme_stylebox_override("panel", style)
	back.position = half - Vector2(rim, rim)
	back.size = Vector2(rim, rim) * 2.0
	_place_middle()
	_place_names(half)
	m.set_shader_parameter("hub", hub)
	laid_out.emit()


func _around() -> Vector2:
	if not around.is_valid():
		return Vector2.INF
	var p: Vector2 = around.call()
	return p - global_position if p.is_finite() else p


## The middle of option `i`'s slice, as a direction (0 is up, then clockwise).
func way(i: int) -> Vector2:
	return Vector2.UP.rotated(TAU * i / options.size())


## The names all at one size, the biggest that fits every slice; on a small
## screen the middle gives way for a long one, and one that still doesn't fit
## is said the option's shorter way.
func _place_names(half: Vector2) -> void:
	var big := 9 if AccessSettings.large_text else 8
	hub = _want_hub
	for i in _slots.size():
		_say(i, str(options[i].name))
		var pic := _slots[i].get_node("Picture") as Control
		pic.size = pic.get_combined_minimum_size()   # a price knows its font only now
	if not _fits_at(FitLabel.MIN_SIZE):
		while hub > minf(HUB, _want_hub) and not _fits_at(FitLabel.MIN_SIZE):
			hub = maxf(hub - 3.0, minf(HUB, _want_hub))
		for i in _slots.size():
			if options[i].has("short") and not place(i, FitLabel.MIN_SIZE).fits:
				_say(i, str(options[i].short))
	for font_size in range(big, FitLabel.MIN_SIZE - 1, -1):
		if font_size > FitLabel.MIN_SIZE and not _fits_at(font_size):
			continue
		var places := range(_slots.size()).map(func(i): return place(i, font_size))
		for i in _slots.size():
			var pic := _slots[i].get_node("Picture") as Control
			var words := _slots[i].get_node("Name") as Label
			words.add_theme_font_size_override("font_size", font_size)
			for k in 2:   # the second time it knows how tall it is at that width
				words.size = (places[i].name as Rect2).size
				words.get_line_count()
				words.update_minimum_size()
			words.position = (half + (places[i].name as Rect2).position).round()
			pic.position = (half + (places[i].picture as Vector2) - pic.size / 2.0).round()
		return


func _fits_at(font_size: int) -> bool:
	return range(_slots.size()).all(func(i): return place(i, font_size).fits)


## A long word may break at its hyphen or its slash.
func _say(i: int, words: String) -> void:
	(_slots[i].get_node("Name") as Label).text = words.replace("-", "-\u200b").replace("/", "/\u200b")


## Whether option `id` goes by its shorter name here.
func shortened(id: String) -> bool:
	var i := index(id)
	return i >= 0 and options[i].has("short") and (_slots[i].get_node("Name") as Label).text == str(options[i].short).replace("-", "-\u200b").replace("/", "/\u200b") and options[i].short != options[i].name


## Where option `i`'s name and picture go at a font size, from the wheel's
## middle: {"name": Rect2, "picture": its middle, "fits"} (with a little room
## round it, but at the smallest size). The name takes one
## line if it can, else two (three at the smallest size), and is on the outer
## side of the picture, where a slice is wider. Of the places with room, the
## one nearest the slice's middle.
func place(i: int, font_size: int) -> Dictionary:
	var words := _slots[i].get_node("Name") as Label
	var font := words.get_theme_font("font")
	var mid := way(i) * (hub + rim) / 2.0
	var over := way(i).y < -0.5
	var priced: bool = options[i].has("price")
	var pic_wide := maxf((_slots[i].get_node("Picture") as Control).size.x, 12.0) if priced else 12.0
	var line_tall := font_size + 2.0
	if _tall_script(words.text):
		line_tall = maxf(line_tall, ceilf(font.get_multiline_string_size(words.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).y))
	var out := {}
	for lines in range(1, 4 if font_size == FitLabel.MIN_SIZE else 3):
		var need := wrapped(words.text, font, font_size, lines)
		var good := need + 8.0   # off the border on both sides, where there's room for it
		var tall := line_tall * lines
		var pic := Vector2(pic_wide, 13.0 if lines < 3 or priced else 10.0)
		var widest := -1.0
		var nearest := INF
		for y in range(-int(rim), int(rim - tall - pic.y)):
			var name_y := float(y) if over else y + pic.y
			var a := _across(i, name_y)
			var b := _across(i, name_y + tall)
			var row := Vector2(maxf(a.x, b.x), minf(a.y, b.y))
			var wide := row.y - row.x
			if wide < minf(good, widest):
				continue
			var clear := minf(need / 2.0 + 4.0, wide / 2.0)
			var x := clampf(mid.x, row.x + clear, row.y - clear)
			# The picture stays in the slice too, off the name's middle if it has to.
			var c := _across(i, y + tall if over else float(y))
			var d := _across(i, y + tall + pic.y if over else y + pic.y)
			var pic_row := Vector2(maxf(c.x, d.x), minf(c.y, d.y))
			if pic_row.y - pic_row.x < pic.x:
				continue
			var far := Vector2(x, y + (tall + pic.y) / 2.0).distance_to(mid)
			if wide < good and wide <= widest or wide >= good and widest >= good and far >= nearest:
				continue
			widest = wide
			nearest = far
			out = {"fits": wide >= need + (4.0 if font_size > FitLabel.MIN_SIZE else 0.0), "name": Rect2(x - need / 2.0, name_y, need, tall),
				"picture": Vector2(clampf(x, pic_row.x + pic.x / 2.0, pic_row.y - pic.x / 2.0), y + (tall + pic.y / 2.0 if over else pic.y / 2.0))}
		if out.get("fits", false):
			return out
	return out if not out.is_empty() else {"fits": false, "name": Rect2(mid - Vector2(20, 0), Vector2(40, 8)), "picture": mid - Vector2(0, 7)}


## Written in a script whose letters stand taller than Latin ones (its Noto
## font's do): Arabic, Hindi, Thai, Chinese, Japanese, Korean.
static func _tall_script(text: String) -> bool:
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= 0x0600 and c < 0x1E00 or c >= 0x2E80:
			return true
	return false


## The narrowest `text` can be on so many lines (measured once: a wheel asks
## the same again and again).
static func wrapped(text: String, font: Font, font_size: int, lines: int) -> float:
	var key := "%d|%d|%d|%s" % [font.get_instance_id(), font_size, lines, text]
	if not _measured.has(key):
		_measured[key] = _wrapped(text, font, font_size, lines)
	return _measured[key]


static func _wrapped(text: String, font: Font, font_size: int, lines: int) -> float:
	var whole := ceilf(FitLabel.widest_line(text, font, font_size)) + 1.0
	if lines == 1:
		return whole
	var one := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).y
	var w := ceilf(FitLabel.widest_word(text.replace("\u200b", " "), font, font_size))
	while w < whole and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, w, font_size, -1, BREAKS).y > one * (lines + 0.5):
		w += 1.0
	return w + 1.0   # a Label breaks a touch sooner


## Option `i`'s slice at height `y` from the wheel's middle: from x to x, inside
## its border (the second below the first when it isn't there).
func _across(i: int, y: float) -> Vector2:
	const INSIDE := 1.0
	var r := rim - INSIDE
	if absf(y) >= r:
		return Vector2(1, 0)
	var x := Vector2(-sqrt(r * r - y * y), sqrt(r * r - y * y))
	# Its two sides: clockwise of the first and not yet at the second.
	var spread := PI / options.size()
	for b: Vector2 in [-way(i).rotated(-spread), way(i).rotated(spread)]:
		var least := INSIDE + y * b.x     # b.y * x has to be at least this
		if absf(b.y) < 0.001:
			if least > 0.0:
				return Vector2(1, 0)
		elif b.y > 0.0:
			x.x = maxf(x.x, least / b.y)
		else:
			x.y = minf(x.y, least / b.y)
	var inner := hub + INSIDE
	if absf(y) < inner:
		var h := sqrt(inner * inner - y * y)
		if -h - x.x > x.y - h:
			x.y = minf(x.y, -h)
		else:
			x.x = maxf(x.x, h)
	return x


## The option at a point of this control; -1 in the middle and off the wheel.
func hit(p: Vector2) -> int:
	var d := p - centre
	return toward(d) if d.length() >= hub and d.length() <= rim + MARGIN else -1


## The option that way.
func toward(d: Vector2) -> int:
	return posmod(roundi(Vector2.UP.angle_to(d) / (TAU / options.size())), options.size())


func on_wheel(p: Vector2) -> bool:
	return p.distance_to(centre) <= rim + MARGIN


# --- Picking and taking --------------------------------------------------------------------

func pick(i: int, quiet := false) -> void:
	if i == at:
		return
	at = i
	if i >= 0 and not quiet:
		Sound.play("tick")
	_show_picked()
	picked.emit(str(options[i].id) if i >= 0 else "")


func take() -> void:
	if at < 0:
		pick(maxi(index(start), 0))
		return
	if off(options[at]) != "":
		refused.emit(str(options[at].id))
		return
	Sound.play("ui_tap")
	chosen.emit(str(options[at].id))


func explain(i: int) -> void:
	if i < 0 or not options[i].has("about"):
		return
	pick(i, true)
	Input.vibrate_handheld(25)
	ExplainDialog.show_for(self, (options[i].about as Callable).call())


func hover_info() -> Dictionary:
	var i := hit(get_local_mouse_position())
	return (options[i].about as Callable).call() if i >= 0 and options[i].has("about") else {}


func _show_picked() -> void:
	(_ring.material as ShaderMaterial).set_shader_parameter("on", at)
	for i in _slots.size():
		(_slots[i].get_node("Name") as Label).add_theme_color_override("font_color", Color("ffd166") if i == at else Color("eef6fa"))


func _process(delta: float) -> void:
	_t += delta
	(_ring.material as ShaderMaterial).set_shader_parameter("pulse", 1.0 if AccessSettings.calm else 0.5 + 0.5 * sin(_t * 5.0))
	if TopPanel.covers(self):
		_stick_free = false
		_from_press = false
		_hold = -1.0
		return
	var stick := StickSteps.read(_sticks)
	if stick.length() < StickSteps.REST:
		_stick_free = true
	if _stick_free and stick.length() >= StickSteps.PUSH:
		_pointed = true
		pick(toward(stick))
	if _from_press and not Input.is_action_pressed("ui_accept"):
		_from_press = false
		if _pointed:
			take()
	if _hold >= 0.0:
		_hold -= delta
		if _hold < 0.0:
			_held = true
			explain(hit(_press))


func _buttons() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


# --- Input ---------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _pad_event(event):
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		explain(hit(event.position))
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			_held = false
			_was_at = at
			_hold = HOLD if hit(_press) >= 0 else -1.0
			_light(_press)
		else:
			_let_go(event.position)
		accept_event()
	elif event is InputEventMouseMotion:
		if _press.is_finite() and event.position.distance_to(_press) > SLOP:
			_hold = -1.0
		if not _held:
			_pointed = true
			_light(event.position)
		accept_event()


## Lights the slice at `p`. Off every slice nothing is, but for a wheel whose
## middle shows the picked one.
func _light(p: Vector2) -> void:
	if hit(p) >= 0 or not look_first:
		pick(hit(p))


func _let_go(p: Vector2) -> void:
	var was := _press
	_press = Vector2.INF
	_hold = -1.0
	if _held or not was.is_finite():
		return
	if hit(p) >= 0 and on_wheel(was):
		var lit := hit(p) == _was_at
		pick(hit(p), true)
		if lit or not look_first:
			take()
	elif look_first and _was_at >= 0 and p.distance_to(centre) < hub and was.distance_to(centre) < hub:
		pick(_was_at, true)
		take()
	elif not on_wheel(was) and not on_wheel(p):
		dismissed.emit()


func _pad_event(event: InputEvent) -> bool:
	if not has_focus():
		return false
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if not event.device in _sticks:
			_sticks.append(event.device)
		return true   # _process() reads the stick
	if event.is_action_pressed("ui_accept"):
		if not event.is_echo():
			take()
		return true
	if event.is_action_pressed("ui_explain") and not event.is_echo():
		explain(at)
		return true
	for dir in DIRS:
		if event.is_action_pressed(dir, true):
			if not (event is InputEventAction and StickSteps.read(_sticks).length() > StickSteps.REST):
				step(DIRS[dir])
			return true
	return false


## One slice round towards `dir`, the shorter way; already there, it stays.
func step(dir: Vector2) -> void:
	_pointed = true
	if at < 0:
		pick(toward(dir))
		return
	var turn := way(at).angle_to(dir)
	# Straight across, either way is as short: on round clockwise.
	if absf(turn) >= TAU / options.size() * 0.5 + 0.01:
		pick(posmod(at + (1 if turn > 0.0 or absf(turn) > PI - 0.01 else -1), options.size()))


## A little number on a slice's picture.
class CountTag extends Control:
	var _text := ""

	func _init(text: String) -> void:
		name = "Count"
		_text = text
		size = Vector2(maxi(NoticeChips.text_width(text) + 4, 9), 9)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r.grow_individual(-1, 0, -1, 0), Color("63c74d"))
		draw_rect(r.grow_individual(0, -1, 0, -1), Color("63c74d"))
		NoticeChips.draw_glyphs(self, _text, Vector2(floorf((size.x - NoticeChips.text_width(_text)) / 2.0), 2), Color("181425"))
