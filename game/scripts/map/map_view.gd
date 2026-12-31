class_name MapView
extends Control
## The world map (issue #47): the map art at 1x, dragged to look around, the
## places on it (drawn by the game, so their names can be translated), where
## Sinoi is, and the route to the place the player tapped. The lands past
## the map's edge (#1002) show as an arrow and a name at the edge, and pick
## like places (`edge_lands = false` leaves them off).
##
##   var map := MapView.new()
##   map.here = "Sanbi"
##   map.picked.connect(func(id: String) -> void: ...)   # "" = tapped nothing
##   map.trip = Travel.find("Sanbi", "Deltacross")       # highlights the legs
##
## The art is the lore's world map for now (assets/placeholder/map/
## world_map.webp, 2400 x 1200, from tools/world_map.py), drawn smoothly
## behind everything else so it's sharp on a 4K screen (issue #574); places
## sit at their positions in data/places.json, as fractions of the map, on a
## 720 x 360 layout (LAYOUT) whatever the picture's size, so the
## illustrator's map can be any size.

signal picked(id: String)
## Zoomed in by hand with nothing closer left to see, on the town he's in
## (#1174): the screen goes into it.
signal town_zoomed
## A fish chip under a place's name was tapped (#785).
signal fish_picked(place: String, fish: String)
## A mark on a circle was tapped (Dev Mode's odds): its index in `marks`.
signal mark_picked(i: int)

const ART := "res://assets/placeholder/map/world_map.webp"
## The map's layout in game pixels at zoom 1: where places, roads and circles
## sit, whatever size the picture is (issue #574).
const LAYOUT := Vector2(720, 360)
const SEA := Color("124e89")
const TAP_SLOP := 4.0
const HIT := 12.0
const GLIDE := 0.3             # seconds the map takes to move to a place
const MARKER := Rect2(-22, -7, 44, 23)   # a place's dot and most of its name, around its spot
const HERE := Color("ffd166")
const PLACE := Color("eef6fa")
const PICKED := Color("2ce8f5")
const INK := Color("181425")
const LABEL_BOX := Color(0, 0, 0, 0.72)   # behind every place name (issue #202)
## The route (issue #251): a dark lane over the circles of each leg, drawn
## out from where Sinoi is to where he's going when a place is picked
## (REVEAL_TIME), with white chevrons riding it like a conveyor: they appear
## at the start, move towards the destination and fade out there. One every
## circle's spacing on the Vraki map (112 of its 5000 px), never closer than
## CHEVRON_MIN on screen.
const CIRCLE_STEP := 112.0 / 5000.0
const CHEVRON_MIN := 8.0
const CHEVRON_SPEED := 0.8     # steps a second
const REVEAL_TIME := 0.7       # seconds for the lane to reach the destination
const LANE := Color(0.03, 0.04, 0.07, 0.72)
const CHEVRON := Color("ffffff")
const STONE := Vector2(5.0, 3.5)       # a stone's half-width and half-height at zoom 1 (issue #456)
const PASSED_DARK := 0.6               # a circle he's been at: its colour, this much darker

var texture: Texture2D
## A place the intro quest line points to (issue #887: "Go to Waterfall (use
## the flash to guide the user)"): a gold ring pulses round it ("" for none).
var glow_place := "":
	set(value):
		glow_place = value
		queue_redraw()
var here := ""
var selected := ""
var trip := {}:
	set(value):
		if value != trip:
			_trip_ms = Time.get_ticks_msec()   # the lane draws itself out again
		trip = value
		queue_redraw()
var _trip_ms := 0
## How much of the way to the picked place is gold, 0 to 1: a controller's A
## held to set out (PlayMap).
var gold := 0.0:
	set(value):
		gold = value
		queue_redraw()
## The journey's circles (issue #456; Deovandski, 2026-12-09: "draw the
## circles themselves only when Sinoi is traveling", as stepping stones with
## no numbers): drawn only while he travels, in their road's colour, with
## narrow chevrons in the gaps towards where he's going instead of the lane.
## One per circle of the trip, in order: {"at": Vector2 (fractions of the
## map), "color": Color, "passed": bool (he's been there: darker), "icon":
## Texture2D or null (where he slept, or a road inn known ahead)}.
var stones: Array = []:
	set(value):
		stones = value
		queue_redraw()
## The chevrons between the stones point back to where he came from.
var stones_back := false
## Sinoi on the road (the journey screen, issue #253): where he is, as a
## fraction of the map, or (-1, -1) when he's in a town.
var traveller := Vector2(-1, -1):
	set(value):
		traveller = value
		queue_redraw()
## Where the map's top-left corner is drawn (0 or less: the map is bigger
## than the view).
var offset := Vector2.ZERO
## Map pixels per screen pixel: 1 is the art's own size; less shows more of
## the world (the Play map zooms in from the whole world to Sinoi).
var zoom := 1.0:
	set(value):
		zoom = maxf(value, maxf(0.05, min_zoom()) if fills else 0.05)
		_clamp()
## The map always fills its view, with nothing beside it (the Play map;
## Deovandski, 2026-12-26: "so that there is no background without a map").
var fills := false:
	set(value):
		fills = value
		zoom = zoom
## The zoom the player has it at, by hand or as it opened. aim() comes closer
## for a place at the map's edge, and goes back to this for the next one.
var base_zoom := 1.0
## Where the map sits when it's shorter than the view: 0 at the top, 0.5 in
## the middle (the Play map keeps it at the top, issue #186, and uses the
## space under it).
var align := 0.5

## Today's fish under each place's name (#785): {place: [{"id", "dark"}]}
## (MapFish.all). Tapping one sends fish_picked instead of picking the place.
var fish_rows := {}:
	set(value):
		# Their pictures are loaded here, not while drawing: a texture loaded
		# for the first time inside _draw shows as a blank square.
		for place in value:
			for f in value[place]:
				f["art"] = FishCatalog.art("hash_sanbi" if str(f.id) == "hash" else str(f.id), 12)
		fish_rows = value
		queue_redraw()
var _fish_hits: Array = []   # [{"rect", "place", "id"}], from the last draw
## The lands past the map's edge (#1002; Travel.edge_lands()): an arrow the
## way each one lies and its name inside the map. Picking one picks its id
## like a place, and Travel calls it off limits.
var edge_lands := true:
	set(value):
		edge_lands = value
		queue_redraw()
var _edge_hits: Array = []   # [{"rect", "id"}], each name's box from the last draw
## Dev Mode's marks on circles of the road (the debug world map's odds where
## no road goes): [{"at": Vector2 (fractions of the map), "color": Color,
## "text": String}], a dot on each circle with its text over it, once the
## circles are far enough apart to read it (MARK_TEXT_GAP). Tapping one sends
## mark_picked. Drawn over the roads and under the towns.
var marks: Array = []:
	set(value):
		marks = value
		queue_redraw()
var mark_selected := -1:
	set(value):
		mark_selected = value
		queue_redraw()
const MARK_TEXT_GAP := 13.0   # screen pixels between circles needed to show their text
const MARK_HIT := 7.0
const EDGE := Color("e9b0a0")   # the edge lands' arrows and names: a warmer, warier white
const ARROW := 4.0              # an arrow's length from its middle to its tip

## Zooming by hand (issue #939): pinch, the mouse wheel or a trackpad, the
## + and - buttons at the map's right edge (`zoom_buttons`), and the Play
## map's zoom_in and zoom_out actions; between the whole world's width (or
## what fills the view, `fills`) and
## MAX_ZOOM times the art.
const MAX_ZOOM := 2.0
const TOWN_REACH := 60.0   # how near his town a zoom in goes into it, in screen pixels
const CLOSEST := 3.0         # aim()'s, for a corner like Sunland's: the art is still sharp there
const STEP := 1.25           # one press of + or -, one wheel notch is a third of it
var zoom_buttons := true:
	set(value):
		zoom_buttons = value
		if _zoom_box != null:
			_zoom_box.visible = value
var _zoom_box: VBoxContainer
var _touches := {}           # screen touch index -> where (pinching)
var _pinched := false        # a pinch happened during this press: no tap

var _press_at := Vector2.ZERO
var _press_offset := Vector2.ZERO
var _pressed := false
var _dragging := false
## When the player last dragged the map (Time.get_ticks_msec()), so a back
## gesture right after panning can be told from a real back (issue #196).
var last_drag_ms := -100000


## + and - go under `card` (what's at the map's top right) when it reaches
## them, or beside it when there's no room under it.
func clear_zoom(card: Rect2) -> void:
	if _zoom_box == null:
		return
	var tall := _zoom_box.size.y
	var top := (size.y - tall) / 2.0
	var down := 0.0
	var aside := 0.0
	var wide := _zoom_box.size.x
	var x := 3.0 if is_layout_rtl() else size.x - wide - 3.0
	if card.size.y > 0.0 and card.grow(2.0).intersects(Rect2(x, top, wide, tall)):
		if card.end.y + 3.0 + tall + 2.0 <= size.y:
			down = card.end.y + 3.0 - top
		else:
			aside = size.x - card.position.x + 1.0
	_zoom_box.offset_right = -3.0 - aside
	_zoom_box.offset_left = _zoom_box.offset_right - wide
	_zoom_box.offset_top = down - tall / 2.0
	_zoom_box.offset_bottom = down + tall / 2.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	texture = Art.tex(ART)
	resized.connect(_on_resized)
	_zoom_box = VBoxContainer.new()
	_zoom_box.add_theme_constant_override("separation", 6)   # a finger's width each (TapSize)
	_zoom_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_zoom_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_zoom_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	_zoom_box.offset_right = -3
	_zoom_box.visible = zoom_buttons
	add_child(_zoom_box)
	for sign in ["+", "-"]:
		var b := UiParts.small_button(sign, func(): zoom_by(STEP if sign == "+" else 1.0 / STEP))
		b.focus_mode = Control.FOCUS_NONE   # a controller zooms with its own buttons
		b.set_meta("no_pad_focus", true)
		b.custom_minimum_size = Vector2(14, 14)
		_zoom_box.add_child(b)
	# The picture is drawn by a layer of its own behind the rest, smoothly
	# (mipmaps for zoomed out), while the places and icons stay pixel art.
	_paper = Control.new()
	_paper.show_behind_parent = true
	_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_paper.draw.connect(_draw_paper)
	add_child(_paper)
	# The tailor's map paper (#632), on the picture only.
	add_to_group(Styles.WEARS)
	restyle()


func restyle() -> void:
	set_paper(str(Styles.skin("map_paper").get("paper", "")))


var _paper: Control

## Every map paper the shader knows, in order ("" is the plain map).
const PAPERS := ["", "parchment", "night", "blueprint", "pixel", "treasure", "ink", "watercolour", "lcd", "contour", "stained_glass"]


## Draws the picture on a map paper (#632, #660): "" plain or one of PAPERS. Debug › World map flips through them.
func set_paper(kind: String) -> void:
	var mode := PAPERS.find(kind)
	if mode <= 0:
		_paper.material = null
		return
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/map_paper.gdshader")
	m.set_shader_parameter("paper", mode)
	if kind in ["parchment", "treasure", "ink", "watercolour"]:
		m.set_shader_parameter("paper_tex", Art.tex("res://assets/placeholder/ui/map_paper_texture.png"))
	_paper.material = m
	_paper.queue_redraw()


func _draw_paper() -> void:
	_paper.draw_rect(Rect2(Vector2.ZERO, size), SEA)
	if texture != null:
		_paper.draw_texture_rect(texture, Rect2(offset, map_size() * zoom), false)


func map_size() -> Vector2:
	return LAYOUT


## Where a place is on the map, in map pixels.
func map_pos(id: String) -> Vector2:
	return (Travel.point(id) * map_size()).round()   # at the foot of the town's drawing (issue #460)


func center_on(id: String) -> void:
	_stop_glide()
	offset = (size / 2.0 - map_pos(id) * zoom).round()
	_clamp()


var _glide: Tween
## The zoom into his town has the map (TownZoom): nothing else moves it.
var held := false


## Moves to where aim() says: a short glide, or at once with Reduce flashing
## and motion (issue #1058).
func glide(to: Dictionary, time := GLIDE) -> void:
	_stop_glide()
	var from := offset
	var from_zoom := zoom
	var step := func(k: float) -> void:
		zoom = lerpf(from_zoom, float(to.zoom), k)
		offset = from.lerp(to.offset, k)
		_clamp()
	if AccessSettings.calm or not is_inside_tree():
		step.call(1.0)
		return
	_glide = create_tween()
	_glide.tween_method(step, 0.0, 1.0, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Where the map goes to show `id`: {"zoom", "offset"}. In the middle of
## `free` (the part of the view nothing big covers), as near to it as the
## map's edges let it, clear of `cards` (what lies over the map's corners). A
## place at the edge that would stay under one brings the map closer: that
## moves it away from the edge.
func aim(id: String, free: Rect2, cards: Array[Rect2]) -> Dictionary:
	var least := maxf(base_zoom, min_zoom())
	var z := least
	while true:
		var spot := map_pos(id) * z
		var at := _clear_spot(spot, spot + (size - map_size() * z).min(Vector2.ZERO), free, cards)
		if at != Vector2.INF:
			return {"zoom": z, "offset": (at - spot).round()}
		if z >= CLOSEST:
			break
		z = minf(z * 1.1, CLOSEST)
	return {"zoom": least, "offset": (free.get_center() - map_pos(id) * least).round()}


## The point nearest the middle of `free` where a place shows clear of
## `cards`, between `low` and `high` (the map's edges); Vector2.INF if none.
func _clear_spot(high: Vector2, low: Vector2, free: Rect2, cards: Array[Rect2]) -> Vector2:
	var want := free.get_center().clamp(low, high)
	var xs: Array[float] = [want.x]
	var ys: Array[float] = [want.y]
	for c in cards:
		xs.append_array([c.position.x - MARKER.end.x - 1.0, c.end.x - MARKER.position.x + 1.0])
		ys.append_array([c.position.y - MARKER.end.y - 1.0, c.end.y - MARKER.position.y + 1.0])
	var best := Vector2.INF
	for x in xs:
		for y in ys:
			var at := Vector2(x, y)
			if at != at.clamp(low, high) or not free.has_point(at):
				continue
			var over := Rect2(at + MARKER.position, MARKER.size)
			if cards.any(func(c: Rect2) -> bool: return c.intersects(over)):
				continue
			if best == Vector2.INF or at.distance_to(want) < best.distance_to(want):
				best = at
	return best


func gliding() -> bool:
	return _glide != null and _glide.is_running()


## A glide lands at once.
func settle() -> void:
	if _glide != null and _glide.is_valid():
		_glide.custom_step(10.0)
	_stop_glide()


func _stop_glide() -> void:
	if _glide != null:
		_glide.kill()
		_glide = null


## Where a place is in this control.
func screen_pos(id: String) -> Vector2:
	return offset + map_pos(id) * zoom


## The zoom that shows the whole map's width.
func fit_zoom() -> float:
	return size.x / map_size().x if map_size().x > 0.0 else 1.0


## The place nearest `at` (in this control) within reach of a finger, or "".
func place_at(at: Vector2) -> String:
	var best := ""
	var best_d := HIT
	for p in Travel.places():
		var d := screen_pos(str(p.id)).distance_to(at)
		if d <= best_d:
			best = str(p.id)
			best_d = d
	if edge_lands:
		for e in Travel.edge_lands():
			var d := screen_pos(str(e.id)).distance_to(at)
			if d <= best_d:
				best = str(e.id)
				best_d = d
		if best == "":   # or its name, which sits further in
			for h in _edge_hits:
				if (h.rect as Rect2).has_point(at):
					return str(h.id)
	return best


## The mark nearest `at` (in this control) within a finger's reach, or -1.
func mark_at(at: Vector2) -> int:
	var best := -1
	var best_d := MARK_HIT
	for k in marks.size():
		var d := _mark_pos(k).distance_to(at)
		if d <= best_d:
			best = k
			best_d = d
	return best


func _mark_pos(k: int) -> Vector2:
	return offset + (marks[k].at as Vector2) * map_size() * zoom


## The marks: a dot on each circle, its text over it when there's room.
func _marks(font: Font) -> void:
	var r := clampf(2.0 * zoom, 2.0, 4.0)
	var room := CIRCLE_STEP * map_size().x * zoom >= MARK_TEXT_GAP
	var view := Rect2(Vector2(-10, -10), size + Vector2(20, 20))
	for k in marks.size():
		var c := _mark_pos(k)
		if not view.has_point(c):
			continue
		draw_circle(c, r + 1.0, INK)
		draw_circle(c, r, marks[k].color)
		if k == mark_selected:
			draw_arc(c, r + 3.0, 0.0, TAU, 16, PICKED, 1.0)
		var text := str(marks[k].get("text", ""))
		if text == "" or not (room or k == mark_selected):
			continue
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		var pos := (c + Vector2(-w / 2.0, -r - 2.0)).round()
		draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 2, INK)
		draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, marks[k].color.lightened(0.35))


## True while the player is panning the map, or just was: a swipe in from the
## screen's edge then is the phone's back gesture caught mid-pan, not a back.
func panning(within_ms := 900) -> bool:
	return _pressed or Time.get_ticks_msec() - last_drag_ms <= within_ms


func _clamp() -> void:
	var m := map_size() * zoom
	offset.x = (size.x - m.x) / 2.0 if m.x <= size.x else clampf(offset.x, size.x - m.x, 0.0)
	offset.y = (size.y - m.y) * align if m.y <= size.y else clampf(offset.y, size.y - m.y, 0.0)
	offset = offset.round()
	queue_redraw()


var _resize := {"frame": -1}   # the last change of size: when, and from and to where the map went


## Kept inside its new size. What's above or under it can change its height a
## few times on the way to the right one, all in one frame: each starts from
## where the map was before the first, so a wrong one leaves nothing behind.
func _on_resized() -> void:
	var now := Engine.get_process_frames()
	if now != int(_resize.frame) or offset != _resize.to or zoom != _resize.to_zoom:
		_resize = {"frame": now, "from": offset, "from_zoom": zoom}
	offset = _resize.from
	zoom = _resize.from_zoom   # its setter clamps, and fills the view (fills)
	_resize.to = offset
	_resize.to_zoom = zoom


## The furthest it zooms out: the whole world's width (or the art's size, on
## a screen wider than the map); where it fills its view, as far as it does.
func min_zoom() -> float:
	if fills:
		return maxf(size.x / map_size().x, size.y / map_size().y)
	return minf(fit_zoom(), 1.0)


## Zooms by `factor` around `pivot` (in this control; the middle by default),
## keeping the spot under it in place (issue #939).
func zoom_by(factor: float, pivot := Vector2(-1, -1)) -> void:
	if held:
		return
	if pivot.x < 0.0:
		pivot = size / 2.0
	_stop_glide()
	var z := clampf(zoom * factor, min_zoom(), maxf(MAX_ZOOM, zoom))
	if is_equal_approx(z, zoom):
		_push_in(factor, pivot)
		return
	_pushed = 1.0
	var spot := (pivot - offset) / zoom
	zoom = z
	base_zoom = z
	offset = pivot - spot * z
	_clamp()
	last_drag_ms = Time.get_ticks_msec()   # like a pan: a back gesture now isn't a back


var _pushed := 1.0   # how much he has zoomed in past the closest the map goes


## Zooming in further than the map goes: a whole step of it over the town he's
## in goes into the town (Deovandski, #1174). Another town has to be reached first.
func _push_in(factor: float, pivot: Vector2) -> void:
	if factor <= 1.0 or here == "" or screen_pos(here).distance_to(pivot) > TOWN_REACH or _nearest(pivot) != here:
		_pushed = 1.0
		return
	_pushed *= factor
	if _pushed >= STEP - 0.001:
		_pushed = 1.0
		town_zoomed.emit()


func _nearest(at: Vector2) -> String:
	var best := ""
	for p in Travel.places():
		if best == "" or screen_pos(str(p.id)).distance_to(at) < screen_pos(best).distance_to(at):
			best = str(p.id)
	return best


## Moves the map by `d` screen pixels (a controller's right stick, issue #560).
func pan_by(d: Vector2) -> void:
	if held:
		return
	_stop_glide()
	offset += d
	_clamp()


func _gui_input(event: InputEvent) -> void:
	# Zooming by hand (issue #939): the wheel, a trackpad's pinch, two fingers.
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom_by(pow(STEP, 1.0 / 3.0) if event.button_index == MOUSE_BUTTON_WHEEL_UP else pow(STEP, -1.0 / 3.0), event.position)
		accept_event()
		return
	if event is InputEventMagnifyGesture:
		zoom_by(event.factor, event.position)
		accept_event()
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() >= 2:
			_pinched = true
		return   # the first finger's emulated mouse does the rest
	if event is InputEventScreenDrag:
		if _touches.size() >= 2 and _touches.has(event.index):
			var other: Vector2 = _touches[_touches.keys().filter(func(i): return i != event.index)[0]]
			var before: float = (_touches[event.index] as Vector2).distance_to(other)
			var after: float = event.position.distance_to(other)
			_touches[event.index] = event.position
			if before > 4.0:
				zoom_by(after / before, (event.position + other) / 2.0)
			accept_event()
		elif _touches.has(event.index):
			_touches[event.index] = event.position
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _touches.size() < 2:
				_pinched = false
			_stop_glide()
			_pressed = true
			_dragging = false
			_press_at = event.position
			_press_offset = offset
		elif _pressed:
			_pressed = false
			if _dragging:
				last_drag_ms = Time.get_ticks_msec()
			if _pinched:   # it was a pinch, not a tap
				_pinched = _touches.size() > 0
			elif not _dragging:
				for h in _fish_hits:   # a fish chip under a name first (#785)
					if (h.rect as Rect2).has_point(event.position):
						fish_picked.emit(str(h.place), str(h.id))
						accept_event()
						return
				var mark := mark_at(event.position)
				var place := place_at(event.position)
				if mark >= 0 and (place == "" or _mark_pos(mark).distance_to(event.position) < screen_pos(place).distance_to(event.position)):
					mark_picked.emit(mark)
					accept_event()
					return
				selected = place
				picked.emit(selected)
				queue_redraw()
		accept_event()
	elif event is InputEventMouseMotion and _pressed:
		if _touches.size() >= 2:   # pinching: the zoom moves the map
			_press_at = event.position
			_press_offset = offset
			accept_event()
			return
		if _dragging or event.position.distance_to(_press_at) > TAP_SLOP:
			_dragging = true
			last_drag_ms = Time.get_ticks_msec()
			offset = _press_offset + (event.position - _press_at)
			_clamp()
		accept_event()


func _process(_delta: float) -> void:
	if not trip.is_empty() or (glow_place != "" and not AccessSettings.calm):
		queue_redraw()   # the chevrons march, the ring pulses


## The whole trip as one screen polyline, leg after leg (a leg with no
## traced path is a straight line between its towns).
func _route_points() -> PackedVector2Array:
	var pts := PackedVector2Array()
	for leg in trip.get("legs", []):
		var path := Travel.path(str(leg.from), str(leg.to), str(leg.get("via", "")))
		var leg_pts := PackedVector2Array()
		if path.size() < 2:
			leg_pts = PackedVector2Array([screen_pos(str(leg.from)), screen_pos(str(leg.to))])
		else:
			for f in path:
				leg_pts.append(offset + f * map_size() * zoom)
		if not pts.is_empty() and not leg_pts.is_empty() and pts[pts.size() - 1].distance_to(leg_pts[0]) < 1.0:
			leg_pts.remove_at(0)
		pts.append_array(leg_pts)
	return pts


## The point `at` along `pts` (lengths in `lengths`, cumulative), and the
## direction there: [point, direction].
static func _along(pts: PackedVector2Array, lengths: PackedFloat32Array, at: float) -> Array:
	var i := 1
	while i < pts.size() - 1 and lengths[i] < at:
		i += 1
	var a := pts[i - 1]
	var b := pts[i]
	var dir := (b - a).normalized() if a != b else Vector2.RIGHT
	return [a + dir * (at - lengths[i - 1]), dir]


## The route: the lane drawn out to `reveal` (0..1), then the chevrons on it.
func _route(pts: PackedVector2Array) -> void:
	if pts.size() < 2:
		return
	var lengths := PackedFloat32Array([0.0])
	for i in range(1, pts.size()):
		lengths.append(lengths[i - 1] + pts[i - 1].distance_to(pts[i]))
	var total := lengths[lengths.size() - 1]
	var step := maxf(CIRCLE_STEP * map_size().x * zoom, CHEVRON_MIN)
	var width := clampf(step * 0.6, 6.0, 10.0)
	var reveal := clampf((Time.get_ticks_msec() - _trip_ms) / 1000.0 / REVEAL_TIME, 0.0, 1.0)
	var shown := total * (1.0 - pow(1.0 - reveal, 2.0))   # eases out
	# The lane, as far as it has got; then what's gold of it.
	for part in [[shown, LANE, width], [shown * gold, HERE, width - 2.0]]:
		if float(part[0]) <= 0.0:
			continue
		var lane := PackedVector2Array([pts[0]])
		for i in range(1, pts.size()):
			if lengths[i] <= float(part[0]):
				lane.append(pts[i])
			else:
				lane.append(_along(pts, lengths, float(part[0]))[0])
				break
		draw_polyline(lane, part[1], float(part[2]), true)
		for p in [lane[0], lane[lane.size() - 1]]:
			draw_circle(p, float(part[2]) / 2.0, part[1])
	# The chevrons: a conveyor from the start towards the destination.
	var arm := width * 0.46
	var phase := fmod(Time.get_ticks_msec() / 1000.0 * CHEVRON_SPEED, 1.0) * step
	var at := phase
	while at < shown:
		var here_dir: Array = _along(pts, lengths, at)
		var p: Vector2 = here_dir[0]
		var dir: Vector2 = here_dir[1]
		# Fade in at the start, out at the end (and at the lane's tip while it grows).
		var fade := clampf(at / step, 0.0, 1.0) * clampf((shown - at) / step, 0.0, 1.0)
		if fade > 0.02 and Rect2(Vector2(-10, -10), self.size + Vector2(20, 20)).has_point(p):
			var side := Vector2(-dir.y, dir.x)
			var arrow := PackedVector2Array([
				p + dir * arm,
				p - dir * arm * 0.4 + side * arm,
				p - dir * arm * 0.05,
				p - dir * arm * 0.4 - side * arm,
			])
			draw_colored_polygon(arrow, Color(CHEVRON, fade))
		at += step


## The journey's stepping stones (issue #456): narrow chevrons in the gaps
## between them, then the stones, darker where he's been.
func _stones(pts: PackedVector2Array) -> void:
	var half := STONE * zoom
	var centres := PackedVector2Array()
	for s in stones:
		centres.append(offset + (s.at as Vector2) * map_size() * zoom)
	if pts.size() >= 2:
		var line := pts.duplicate()
		if stones_back:
			line.reverse()
		var lengths := PackedFloat32Array([0.0])
		for i in range(1, line.size()):
			lengths.append(lengths[i - 1] + line[i - 1].distance_to(line[i]))
		var total := lengths[lengths.size() - 1]
		var step := maxf(3.0 * zoom, 5.0)
		var arm := maxf(1.2 * zoom, 2.0)
		var at := fmod(Time.get_ticks_msec() / 1000.0 * CHEVRON_SPEED, 1.0) * step
		var view := Rect2(Vector2(-10, -10), size + Vector2(20, 20))
		while at < total:
			var here_dir: Array = _along(line, lengths, at)
			var p: Vector2 = here_dir[0]
			var clear := at > half.x and total - at > half.x and view.has_point(p)
			for c in centres:
				if clear and _in_stone(p - c, half + Vector2(arm + 1.0, arm + 1.0)):
					clear = false
			if clear:
				var dir: Vector2 = here_dir[1]
				var side := Vector2(-dir.y, dir.x)
				draw_colored_polygon(PackedVector2Array([
					p + dir * arm,
					p - dir * arm * 0.4 + side * arm,
					p - dir * arm * 0.05,
					p - dir * arm * 0.4 - side * arm,
				]), CHEVRON)
			at += step
	for k in stones.size():
		var c := centres[k]
		_oval(c, half + Vector2.ONE, INK)
		var color: Color = stones[k].color
		# Where he's been, darker: grey on a grey road would look like the road's own circles.
		_oval(c, half, color.darkened(PASSED_DARK) if bool(stones[k].get("passed", false)) else color)


## Each stone's icon, just above it, over Sinoi's marker: where he slept, or a
## road inn known ahead.
func _stone_icons() -> void:
	if trip.is_empty():
		return
	var half := STONE * zoom
	for s in stones:
		var icon: Texture2D = s.get("icon")
		if icon == null:
			continue
		var c := offset + (s.at as Vector2) * map_size() * zoom
		draw_texture(icon, (c - Vector2(icon.get_width() / 2.0, half.y + icon.get_height() + 1.0)).round())


static func _in_stone(d: Vector2, half: Vector2) -> bool:
	return (d.x * d.x) / (half.x * half.x) + (d.y * d.y) / (half.y * half.y) <= 1.0


func _oval(c: Vector2, half: Vector2, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * half.x, sin(a) * half.y))
	draw_colored_polygon(pts, color)


func _draw() -> void:
	if _paper != null:
		_paper.queue_redraw()
	# The route: a dark lane over the circles with white chevrons riding it
	# towards the destination (issue #251).
	if not trip.is_empty():
		if stones.is_empty():
			_route(_route_points())
		else:
			_stones(_route_points())
	if traveller.x >= 0.0:
		var t := offset + traveller * map_size() * zoom
		draw_circle(t, 5.0, INK)
		draw_circle(t, 4.0, HERE)
		draw_arc(t, 7.0, 0.0, TAU, 20, HERE, 1.0)
	_stone_icons()
	_fish_hits.clear()
	var font := ThemeDB.fallback_font
	if not marks.is_empty():
		_marks(font)
	for p in Travel.places():
		var id := str(p.id)
		var at := screen_pos(id)
		if not Rect2(Vector2(-40, -20), size + Vector2(80, 40)).has_point(at):
			continue
		var color := HERE if id == here else (PICKED if id == selected else PLACE)
		draw_circle(at, 4.0, INK)
		draw_circle(at, 3.0, color)
		if id == here:
			draw_arc(at, 6.0, 0.0, TAU, 16, HERE, 1.0)
		if id == glow_place:
			# Pulses out from the marker; steady with Reduce flashing and motion.
			var k := 0.0 if AccessSettings.calm else fmod(Time.get_ticks_msec() / 900.0, 1.0)
			draw_arc(at, 7.0 + 5.0 * k, 0.0, TAU, 24, Color(HERE, 1.0 - 0.7 * k), 2.0)
			draw_arc(at, 8.0, 0.0, TAU, 24, INK, 1.0)
		var label := tr(str(p.get("name", id)))
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		var pos := (at + Vector2(-w / 2.0, 12.0)).round()
		# A dark box behind the name, so it reads over any part of the map
		# (issue #202), and the four kingdoms in the Forway logo's colours.
		var ascent := font.get_ascent(7)
		draw_rect(Rect2(pos + Vector2(-2, -ascent - 1), Vector2(w + 4, ascent + font.get_descent(7) + 2)).abs(), LABEL_BOX)
		var kingdom := Travel.kingdom_color(id)
		var text_color := kingdom if kingdom.a > 0.0 and id != selected else color
		draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 2, INK)
		draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, text_color)
		if fish_rows.has(id):
			_fish_row(id, Vector2(at.x, pos.y + font.get_descent(7) + 2.0))
	_edge_hits.clear()
	if edge_lands:
		for e in Travel.edge_lands():
			_edge_land(e, font)


## Which way a land past the edge lies, as a unit vector ("east", "south-west").
static func edge_dir(toward: String) -> Vector2:
	var d := Vector2.ZERO
	for part in toward.split("-"):
		match part:
			"east":
				d.x += 1.0
			"west":
				d.x -= 1.0
			"north":
				d.y -= 1.0
			"south":
				d.y += 1.0
	return d.normalized() if d != Vector2.ZERO else Vector2.RIGHT


## A land past the map's edge (#1002): an arrow on its point, the way it lies,
## and its name on the map's side of the arrow, kept inside the map and the view.
func _edge_land(e: Dictionary, font: Font) -> void:
	var id := str(e.id)
	var at := screen_pos(id)
	if not Rect2(Vector2(-60, -30), size + Vector2(120, 60)).has_point(at):
		return
	var dir := edge_dir(str(e.get("toward", "")))
	var color := PICKED if id == selected else EDGE
	var side := Vector2(-dir.y, dir.x)
	var tip := at + dir * ARROW
	var back := at - dir * ARROW * 0.6
	draw_colored_polygon(PackedVector2Array([tip + dir * 1.5, back + side * (ARROW + 1.5) - dir * 1.0, back - side * (ARROW + 1.5) - dir * 1.0]), INK)
	draw_colored_polygon(PackedVector2Array([tip, back + side * ARROW, back - side * ARROW]), color)
	var label := tr(str(e.get("name", id)))
	var ascent := font.get_ascent(7)
	var box := Vector2(font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 4.0, ascent + font.get_descent(7) + 2.0)
	# Its middle away from the arrow, against the way the land lies.
	var mid := at - Vector2(dir.x * (box.x / 2.0 + ARROW + 3.0), dir.y * (box.y / 2.0 + ARROW + 3.0))
	var rect := Rect2(mid - box / 2.0, box)
	var area := Rect2(offset, map_size() * zoom).intersection(Rect2(Vector2.ZERO, size))
	rect.position.x = clampf(rect.position.x, area.position.x + 1.0, maxf(area.position.x + 1.0, area.end.x - box.x - 1.0))
	rect.position.y = clampf(rect.position.y, area.position.y + 1.0, maxf(area.position.y + 1.0, area.end.y - box.y - 1.0))
	rect.position = rect.position.round()
	draw_rect(rect, LABEL_BOX)
	var pos := rect.position + Vector2(2.0, ascent + 1.0)
	draw_string_outline(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, 2, INK)
	draw_string(font, pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, color)
	_edge_hits.append({"rect": rect.grow(2.0), "id": id})


## The place's fish chips, centred under its name (#785): a 15 x 13 tile
## each, like FishChips, with the green ▲ in the corner; a fish not caught
## or sensed yet is a silhouette.
func _fish_row(id: String, top_mid: Vector2) -> void:
	var row: Array = fish_rows[id]
	var w := row.size() * 16.0 - 1.0
	var x := roundf(top_mid.x - w / 2.0)
	var y := roundf(top_mid.y)
	for f in row:
		var r := Rect2(x, y, 15, 13)
		draw_rect(r.grow(1.0), INK)
		draw_rect(r, Color("22305a"))
		draw_rect(r, Color("3d5596"), false, 1.0)
		var art: Texture2D = f.get("art")
		if art != null:
			draw_texture(art, (r.position + (r.size - art.get_size()) / 2.0).round(), Color(0.16, 0.18, 0.3) if f.get("dark", false) else Color.WHITE)
		var up := FishChips.UP
		draw_rect(Rect2(x + 13, y - 1, 1, 1), up)
		draw_rect(Rect2(x + 12, y, 3, 1), up)
		draw_rect(Rect2(x + 11, y + 1, 5, 1), up)
		_fish_hits.append({"rect": r.grow(1.0), "place": id, "id": str(f.id)})
		x += 16.0
