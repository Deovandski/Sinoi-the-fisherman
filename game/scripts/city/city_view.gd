class_name CityView
extends Control
## The town Sinoi is in, as a picture he walks through (white paper chapter 9,
## "The city view"; Deovandski, 2026-12-24: "instead of simply showing a city
## view with tons of buttons … we actually popup a city view with point on the
## city where Sinoi could go"). Every service, dock, inn and road out is a pin
## on its spot (CityPoints); a card says what the picked one is, and its button
## goes in. PlayMap lays it over the world map and opens what's picked.
##
##   var city := CityView.new()
##   city.entered.connect(func(pin): …)   # he goes in: PlayMap._enter_pin()
##   city.show_town(save, "Sanbi")
##
## - Touch: a tap picks a pin, a second tap (or the card's button) goes in, a
##   hold explains it, a drag moves the picture.
## - Mouse: pointing picks, a click goes in, the right button explains.
## - Controller and keys: a direction goes to the pin that way, A goes in,
##   the right stick moves the picture.
## Sinoi walks the streets to the pin that's picked; nobody waits for him.
##
## A town can have several views ("Inside a town": Gandew's mountain, the
## embassy's floors). A door's pin puts the view behind it on top of this one;
## Back takes it off and lands on the door he used. At the bottom, Back is the
## world map.

signal moved()   # another view of the town shows
signal entered(pin: Dictionary)
signal picked(pin: Dictionary)

const INK := Color("0f1622")
const CREAM := Color("fff6dc")      # a pin's border, thick, so it shows on any ground
const GOLD := Color("ffd166")       # the picked one's
const GREY := Color("8b9bb4")       # closed, or done for today
const FILL := Color("22384c")
const BEYOND := Color("0d1b2a")     # past the picture's edge
const CARD_W := 136.0
const REACH := 14.0                 # how far from a pin's middle a finger still hits it
const SLOP := 6.0
const HOLD := 0.45
const WALK := 95.0                  # his steps, in game pixels a second…
const WALK_MOST := 1.1              # …but never longer than this on the way
const GLIDE := 7.0                  # how fast the picture follows the picked pin
const SINOI := "res://assets/placeholder/characters/sinoi_town_%d.png"

## The pin he picked last in a town ({"place", "view", "trail", "pin"}): coming
## back from a shop the selection is on its door, in the view it's in.
static var last := {}

var place := ""
var view := ""                      # the view of it that shows (CityViews)
var trail: Array = []               # the views he came through: [{"view", "pin"}, …]
var pins: Array = []
var at := -1                        # the picked pin
var _save := {}
var _picture: TextureRect
var _life: CityLife                 # who is in its streets
var _light: Control
var _top: Control
var _card: PanelContainer
var _box: VBoxContainer
var _go: FitButton
var _cam := Vector2.ZERO            # the picture's point at the top left corner
var _follow := true                 # the picture goes to the picked pin (a drag stops it)
var _place_cam := true              # put it there at once (it has just opened)
var _me := Vector2.ZERO
var _sinoi: Array = []
var _way := PackedVector2Array()
var _gone := 0.0
var _long := 0.0
var _press := Vector2(-1, -1)
var _hold := -1.0
var _dragging := false
var _held := false                  # the press explained something: letting go does nothing
var _steps := StickSteps.new()
var _sticks: Array[int] = []        # the controllers heard from, besides the connected ones
var _kind := ""
var _side_left := false             # the card's side on a wide screen


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("pad_focus", true)
	set_meta("pad_handles", true)
	set_meta("own_focus_look", true)
	set_meta("pad_start", true)


func _ready() -> void:
	var beyond := ColorRect.new()
	beyond.color = BEYOND
	beyond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	beyond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(beyond)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/city_night.gdshader")
	_picture.material = m
	_life = CityLife.new()
	_light = Control.new()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_light.material = add
	_light.draw.connect(_draw_lamps)
	_top = Control.new()
	_top.draw.connect(_draw_top)
	for c in [_picture, _life, _light, _top]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_card = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.16, 0.94)
	style.border_color = GOLD
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	_card.add_theme_stylebox_override("panel", style)
	_card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_card)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 2)
	_card.add_child(_box)
	_card.minimum_size_changed.connect(func(): _fit_card.call_deferred())
	resized.connect(func():
		_place_cam = true
		_fit_card.call_deferred())
	focus_entered.connect(func(): _top.queue_redraw())
	focus_exited.connect(func(): _top.queue_redraw())


## Shows the town as it is now, on the pin he left by, else on the docks.
func show_town(save: Dictionary, id: String) -> void:
	if place != id:
		place = id
		var there: bool = str(last.get("place", "")) == id and CityViews.all(id).has(str(last.get("view", "")))
		trail = (last.get("trail", []) as Array).duplicate(true) if there else []
		_show_view(str(last.view) if there else CityViews.entry(id))
	refresh(save)
	if TownShops.go_to != "":   # sent to a shop, once: its pin, or the door it's behind
		var i := pins.find_custom(func(p): return CityPoints.offers(p, TownShops.go_to))
		if i < 0:
			i = pins.find_custom(func(p): return str(p.service) == "door" and bool(p.glow) or str(p.service) == "market")
		TownShops.go_to = ""
		pick(i, true)


func _show_view(id: String) -> void:
	view = id
	_place_cam = true
	var pic := CityViews.picture(id)
	_picture.texture = pic.get("texture")
	_picture.size = CityViews.size(id)
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(pic.get("filter", "")) == "linear" else CanvasItem.TEXTURE_FILTER_NEAREST
	var m := _picture.material as ShaderMaterial
	m.set_shader_parameter("has_windows", pic.get("windows") != null)
	if pic.get("windows") != null:
		var w: Color = pic.windows
		m.set_shader_parameter("windows", Vector3(w.r, w.g, w.b))
	_life.size = _picture.size
	_light.size = _picture.size
	_top.size = _picture.size
	at = -1


# --- From one view to another ---------------------------------------------------------

## Through a door's pin: onto the view behind it, or back to one he came
## through, coming out at that door's other side.
func go_through(p: Dictionary) -> void:
	var to := str(p.to)
	var i := trail.size() - 1 if to == "back" else trail.map(func(t): return str(t.view)).find(to)
	if i >= 0:
		var land := str(trail[i].pin) if to == "back" else _door_at(to, str(p.arrive))
		to = str(trail[i].view)
		trail = trail.slice(0, i)
		_change(to, land, true)
	elif to != "back":
		trail.append({"view": view, "pin": str(p.id)})
		_change(to, _door_at(to, str(p.arrive)), false)


## Straight into the town's view of kind `side` ("embassy"), as if he had walked
## in by its door, on the pin of `part` when it's given. False when it has none.
func go_into(side: String, part := "") -> bool:
	if str(CityViews.of(view).get("side", "")) != side:
		var way := CityViews.way_to(place, side)
		if way.is_empty():
			return false
		trail = way.trail if not way.trail.is_empty() else trail + [{"view": view, "pin": str(pin().get("id", ""))}]
		_change(str(way.to), _door_at(str(way.to), str(way.arrive)), false)
	for i in pins.size():
		if part != "" and str(pins[i].part) == part:
			pick(i, true)
	return true


## Back one view, onto the door he used. False at the first one: Back is the
## world map there.
func back() -> bool:
	if trail.is_empty():
		return false
	var t: Dictionary = trail.pop_back()
	Sound.play("ui_tap")
	_change(str(t.view), str(t.pin), true)
	return true


## Where Back goes: the view under this one, or "" for the world map.
func back_name() -> String:
	return CityPoints.view_name(place, str(trail[-1].view)) if not trail.is_empty() else ""


## The pin of a view's door: its spot's, when it's at one.
func _door_at(to: String, door: String) -> String:
	for d in CityViews.of(to).get("doors", []):
		if str(d.id) == door:
			return str(d.get("point", d.id))
	return ""


## Shows view `to` with Sinoi at the door `land`. Coming back, the selection is
## on that door; going in, it's on what he came for.
func _change(to: String, land: String, on_door: bool) -> void:
	last = {}
	_show_view(to)
	refresh(_save)
	var i := _index(land)
	if i >= 0:
		_me = pins[i].stand
		_way = PackedVector2Array()
		if on_door:
			pick(i, true)
		elif at >= 0:
			_walk_to(pins[at].stand)
	_remember()
	if not AccessSettings.calm:
		_picture.self_modulate = Color(0.25, 0.25, 0.3)
		create_tween().tween_property(_picture, "self_modulate", Color.WHITE, 0.25)
	moved.emit()


func _remember() -> void:
	last = {"place": place, "view": view, "trail": trail.duplicate(true), "pin": str(pins[at].id) if at >= 0 and at < pins.size() else ""}


## The pins and the light again: a day passed, he paid for something, a shop
## closed over the town.
func refresh(save: Dictionary) -> void:
	_save = save
	var was := str(pins[at].id) if at >= 0 and at < pins.size() else (str(last.get("pin", "")) if str(last.get("place", "")) == place and str(last.get("view", view)) == view else "")
	pins = CityPoints.pins(save, place, view, trail.map(func(t): return str(t.view)))
	var i := _index(was)
	if i < 0:
		i = start()
	var night := TimeKeeper.is_night(save) and str(CityViews.of(view).get("seen", "")) != "cut"   # indoors is as it's drawn
	(_picture.material as ShaderMaterial).set_shader_parameter("night", 1.0 if night else 0.0)
	_life.show_view(place, view, night, Winga.leaving(save), TimeKeeper.index_at(TimeKeeper.minute(save)))
	_light.visible = night
	_light.queue_redraw()
	var first := at < 0
	at = -1
	pick(i, first)
	if first and i >= 0:
		_me = pins[i].stand
		_way = PackedVector2Array()


func _index(id: String) -> int:
	for i in pins.size():
		if str(pins[i].id) == id:
			return i
	return -1


## Where the selection starts: the water he can fish now, else the fishmonger,
## else a desk where something waits for him, else the first thing that's open. Never on a way out, unless that's all.
func start() -> int:
	for want in ["fish", "fishmonger", "market", "barter", "home", "inn"]:
		for i in pins.size():
			if CityPoints.offers(pins[i], want) and not (want == "fish" and bool(pins[i].done)):
				return i
	for i in pins.size():
		if str(pins[i].shut) == "" and not (pins[i].mark as Dictionary).is_empty():
			return i
	for i in pins.size():
		if str(pins[i].shut) == "" and not str(pins[i].service) in ["road", "closed"] and not (str(pins[i].service) == "door" and trail.any(func(t): return str(t.view) == str(pins[i].to)) or str(pins[i].to) == "back"):
			return i
	return 0 if not pins.is_empty() else -1


## The dock X goes to: the picked one, else the first he can fish from.
func dock() -> int:
	if at >= 0 and str(pins[at].service) == "fish":
		return at
	var i := start()
	return i if i >= 0 and str(pins[i].service) == "fish" else -1


func pin() -> Dictionary:
	return pins[at] if at >= 0 and at < pins.size() else {}


## Picks a pin: the card says what it is, and Sinoi sets off for it. `quiet`
## makes no sound; `still` leaves the picture where it is (a mouse pointing).
func pick(i: int, quiet := false, still := false) -> void:
	if i < 0 or i >= pins.size() or i == at:
		return
	at = i
	_remember()
	_follow = not still
	if not quiet:
		Sound.play("tick")
	_walk_to(pins[i].stand)
	_fill_card()
	_top.queue_redraw()
	picked.emit(pins[i])


func enter() -> void:
	var p := pin()
	if p.is_empty() or str(p.shut) != "":
		return
	Sound.play("ui_tap")
	if str(p.service) == "door":
		go_through(p)
	else:
		entered.emit(p)


# --- Sinoi ---------------------------------------------------------------------------

func _walk_to(to: Vector2) -> void:
	if AccessSettings.calm or _me == Vector2.ZERO:
		_me = to
		_way = PackedVector2Array()
		return
	_way = CityViews.path(view, _me, to)
	_gone = 0.0
	_long = 0.0
	for i in range(1, _way.size()):
		_long += _way[i - 1].distance_to(_way[i])


func _step(delta: float) -> void:
	if _way.is_empty():
		return
	_gone += maxf(WALK, _long / WALK_MOST) * delta
	var left := _gone
	for i in range(1, _way.size()):
		var leg := _way[i - 1].distance_to(_way[i])
		if left < leg:
			_me = _way[i - 1].lerp(_way[i], left / leg)
			_top.queue_redraw()
			return
		left -= leg
	_me = _way[_way.size() - 1]
	_way = PackedVector2Array()
	_top.queue_redraw()


# --- The picture ---------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_visible_in_tree() or pins.is_empty():
		return
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and str(pad.kind) != _kind:
		_kind = str(pad.kind)
		_fill_card()   # A on its button, or not
	_stick(delta)
	_step(delta)
	if _hold >= 0.0:
		_hold -= delta
		if _hold < 0.0:
			_held = true
			explain(hit(_press))
	if _follow and at >= 0:
		var want := _best()
		if _place_cam or AccessSettings.calm:
			_cam = want
			_place_cam = false
		else:
			_cam = _cam.lerp(want, minf(1.0, GLIDE * delta))
			if _cam.distance_to(want) < 0.6:
				_cam = want
	_put()
	if pins.any(func(p): return bool(p.glow)):
		_top.queue_redraw()


func _put() -> void:
	var to := -_cam.round()
	if _picture.position != to:
		for c in [_picture, _life, _light, _top]:
			c.position = to
	_life.seen = Rect2(-to, size)


## The part of the view no card covers.
func room() -> Rect2:
	var r := Rect2(Vector2.ZERO, size)
	if not wide():
		r.size.y = maxf(size.y - _card.size.y - 2.0, 40.0)
	return r


## A wide screen has the card in a corner; an upright one has it across the bottom.
func wide() -> bool:
	return size.x >= 280.0


## Where the picture's corner goes for the picked pin to be in the middle.
func _middle() -> Vector2:
	return (pins[at].at as Vector2) - room().get_center()


## Keeps the picture filling the view; smaller than the view, it's centred. The
## bottom edge stops at the card on an upright screen, so nothing hides under it.
## `by_hand`, the top edge comes down past the cards at the top (his quests, the
## warnings), so no pin stays under them.
func _clear(corner: Vector2, by_hand := false) -> Vector2:
	var all := _picture.size
	var r := room()
	var out := corner
	for axis in 2:
		var most := all[axis] - r.size[axis]
		var least := 0.0
		if by_hand and axis == 1:
			for card in over:
				if card.position.y < size.y / 3.0:
					least = minf(least, -card.end.y - 4.0)
		out[axis] = most / 2.0 if most < 0.0 else clampf(corner[axis], least, most)
	return out


## The picture's corner for the picked pin: in the middle, or as near as the
## picture's edges let it, and out from under the cards.
func _best() -> Vector2:
	var out := _clear(_middle())
	var half := Vector2(float(pins[at].wide) / 2.0 + 4.0, CityPoints.PIN / 2.0 + 6.0)
	for card in over:
		var spot := (pins[at].at as Vector2) - out
		if not Rect2(spot - half, half * 2.0).intersects(card):
			continue
		var side := card.end.x + half.x - spot.x if card.get_center().x < size.x / 2.0 else card.position.x - half.x - spot.x
		var down := card.end.y + half.y - spot.y if card.get_center().y < size.y / 2.0 else card.position.y - half.y - spot.y
		if absf(side) < absf(down):
			out.x -= side
		else:
			out.y -= down
	return out


## The right stick, and a drag.
func pan_by(d: Vector2) -> void:
	_follow = false
	_cam = _clear(_cam - d, true)
	_put()


## The picture's point at the top left corner, also before the first frame: a
## whole one, as _put() has it.
func corner() -> Vector2:
	return (_best() if _place_cam and at >= 0 else _cam).round()


## The picture as it shows (TownZoom brings it in from the world map).
func picture() -> TextureRect:
	return _picture


## A spot of the picture on this control.
func on_view(spot: Vector2) -> Vector2:
	return spot - _cam.round()


## Where the pin of `service` is on the screen (a menu opens around it), once
## the picture has moved to it; INF when this view has none.
func pin_spot(service: String) -> Vector2:
	var i := at if at >= 0 and str(pins[at].service) == service else pins.find_custom(func(p): return str(p.service) == service)
	if i < 0 or size.x <= 0.0:
		return Vector2.INF
	return global_position + (pins[i].at as Vector2) - (_best() if _follow and i == at else _cam)


## A menu is open around a pin: the card steps aside until it closes.
func hush(on: bool) -> void:
	_card.modulate.a = 0.0 if on else 1.0


# --- The card ------------------------------------------------------------------------

func _fill_card() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_go = null
	var p := pin()
	_card.visible = not p.is_empty()
	if p.is_empty():
		return
	_box.set_meta("column_width", _card_w() - 10.0)
	_box.add_child(UiParts.line(str(p.title), 9, GOLD))
	if str(p.tier) != "":
		var price := Money.text((str(p.sub) + "  " if str(p.sub) != "" else "") + "%s", [Inn.price(str(p.tier), place)], 7, Color("9fc3d6"), false)
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_box.add_child(price)
	elif str(p.sub) != "":
		_box.add_child(UiParts.line(str(p.sub), 7, Color("9fc3d6")))
	if str(p.shut) != "":
		_box.add_child(UiParts.paragraph(str(p.shut), 7, Color("f6757a")))
	elif str(p.line) != "":
		_box.add_child(UiParts.paragraph(str(p.line), 7, Color("d7e6ec")))
	_go = UiParts.button(str(p.go), enter)
	_go.disabled = str(p.shut) != ""
	_go.set_meta("no_pad_focus", true)   # A on the town is this button
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons() and not _go.disabled:
		_go.icon = ButtonGlyph.for_action("ui_accept")
	_box.add_child(_go)
	_fit_card.call_deferred()


func _card_w() -> float:
	return CARD_W if wide() else size.x - 4.0


func _fit_card() -> void:
	if not is_inside_tree():
		return
	var w := _card_w()
	_box.custom_minimum_size.x = w - 10.0
	_card.size = Vector2(w, 0)
	_card.reset_size()
	var h := _card.get_combined_minimum_size().y
	_card.size = Vector2(w, h)
	if wide() and at >= 0:
		# In the right corner; in the left one while the picked pin would be
		# under it, or what's at the top right reaches down to it.
		var spot := (pins[at].at as Vector2) - (_best() if _follow else _cam)
		var in_the_way := func(x: float) -> int:
			var there := Rect2(x, size.y - h - 2.0, w, h + 2.0)
			return (2 if there.grow(CityPoints.PIN).has_point(spot) else 0) + (1 if over.any(func(c): return c.intersects(there)) else 0)
		_side_left = in_the_way.call(2.0 + _left_room) < in_the_way.call(size.x - w - 2.0)
	_card.position = Vector2(2.0 + _left_room if _side_left and wide() else size.x - w - 2.0, size.y - h - 2.0).round()


## Room kept at the bottom left, for Itanema's handheld on a wide screen.
var _left_room := 0.0
## What PlayMap shows over the picture (his battery, his quests, Itanema's
## handheld, the loan cards): the picked pin never stays under one, a drag can
## pull the picture down past its top edge so no pin does (_clear), and the
## card on a wide screen takes the corner that's free.
var over: Array[Rect2] = []


func keep_clear(cards: Array[Rect2]) -> void:
	if cards != over:
		over = cards
		if wide():
			_fit_card()


func keep_left(px: float) -> void:
	if not is_equal_approx(px, _left_room):
		_left_room = px
		_fit_card()


func card_rect() -> Rect2:
	return Rect2(_card.position, _card.size) if _card.visible else Rect2()


func card_height() -> float:
	return _card.size.y if _card.visible else 0.0


# --- Drawing -------------------------------------------------------------------------

func _draw_lamps() -> void:
	# White, from Fost stone; fire where the streets have torches (#1173).
	var colour := CityViews.lamp_colour(place)
	for l in CityViews.of(view).get("lamps", []):
		var c := CityViews.vec(l)
		for ring in [[13.0, 0.05], [8.0, 0.08], [4.0, 0.14]]:
			_light.draw_circle(c, float(ring[0]), Color(colour, float(ring[1])))
		_light.draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), colour)


func _draw_top() -> void:
	var order := range(pins.size())
	order.sort_custom(func(a, b): return (pins[a].at as Vector2).y < (pins[b].at as Vector2).y)
	for i in order:
		if i != at:
			_draw_pin(pins[i], false)
	_draw_me()
	if at >= 0 and at < pins.size():
		_draw_pin(pins[at], true)


func _draw_me() -> void:
	var step := 0 if _way.is_empty() else int(_gone / 5.0) % 2
	if _sinoi.is_empty():
		_sinoi = [Art.tex(SINOI % 0), Art.tex(SINOI % 1)]   # kept: a picture let go after drawing is blank
	var tex: Texture2D = _sinoi[step]
	if tex == null:
		return
	var s := tex.get_size()
	_top.draw_set_transform(_me.round())
	_top.draw_circle(Vector2(0, 0), 4.0, Color(0, 0, 0, 0.25))
	_top.draw_texture(tex, Vector2(-floorf(s.x / 2.0), 1.0 - s.y))
	_top.draw_set_transform(Vector2.ZERO)


## A pin: a dark tile with a thick cream border and a dark outline round it, so
## it shows on sand, grass, water and by night (Deovandski: "make the borders
## around each option more contrasting from background"); gold when picked, grey
## when closed or done, and a small tail towards its spot.
func _draw_pin(p: Dictionary, on: bool) -> void:
	var half := Vector2(float(p.wide), CityPoints.PIN) / 2.0 + (Vector2.ONE if on else Vector2.ZERO)
	var c: Vector2 = p.at
	var dim := str(p.shut) != "" or bool(p.done)
	var edge := GREY if dim else CREAM
	if on:
		edge = GOLD if not _buttons() or has_focus() else Color("d8b45a")
	elif bool(p.glow):
		edge = GOLD
	if bool(p.glow):
		var k := 0.0 if AccessSettings.calm else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 200.0)
		_top.draw_rect(Rect2(c - half, half * 2.0).grow(3.0 + k), Color(GOLD, 0.9 - 0.5 * k), false, 2.0)
	var box := Rect2((c - half).round(), (half * 2.0).round())
	if str(p.service) != "road" and (p.spot as Vector2).y > box.end.y:
		var foot := Vector2(clampf(p.spot.x, box.position.x + 4.0, box.end.x - 4.0), box.end.y)
		_top.draw_colored_polygon(PackedVector2Array([foot + Vector2(-4, 0), foot + Vector2(4, 0), foot + Vector2(0, 5)]), INK)
		_top.draw_colored_polygon(PackedVector2Array([foot + Vector2(-2.5, 0), foot + Vector2(2.5, 0), foot + Vector2(0, 3.5)]), edge)
	_top.draw_rect(box.grow(1.0), INK)
	_top.draw_rect(box, edge)
	_top.draw_rect(box.grow(-2.0), FILL if not dim else FILL.darkened(0.35))
	if str(p.label) != "":
		var font := get_theme_default_font()
		_top.draw_string(font, Vector2(box.position.x + 4.0, c.y + font.get_ascent(7) / 2.0 - 0.5).round(), str(p.label), HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color("eef6fa"))
	elif p.icon != null:
		var icon: Texture2D = p.icon
		var s := icon.get_size()
		var most := CityPoints.PIN - 5.0
		var fit := minf(1.0, most / maxf(s.x, s.y))
		_top.draw_texture_rect(icon, Rect2((c - s * fit / 2.0).round(), s * fit), false, Color(1, 1, 1, 0.5) if dim else Color.WHITE)
	if bool(p.badge):
		var b := FishCatalog.art("hash_sanbi", 12)
		if b != null:
			_top.draw_texture(b, (Vector2(box.end.x - 6.0, box.position.y - 6.0)).round())
	if not (p.mark as Dictionary).is_empty():
		_draw_mark(p.mark, box)
	elif str(p.service) == "shops" and not bool(p.badge):
		_draw_mark({"text": str((p.shops as Array).size()), "color": CREAM}, box)   # how many are behind it


## What waits at a desk, on its pin's corner: "!", or how many.
func _draw_mark(mark: Dictionary, box: Rect2) -> void:
	var font := get_theme_default_font()
	var w := maxf(ceilf(font.get_string_size(str(mark.text), HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x) + 4.0, 9.0)
	var tag := Rect2(Vector2(box.end.x + 3.0 - w, box.position.y - 4.0).round(), Vector2(w, 9.0))
	_top.draw_rect(tag.grow(1.0), INK)
	_top.draw_rect(tag, mark.color)
	_top.draw_string(font, Vector2(tag.position.x, tag.get_center().y + font.get_ascent(7) / 2.0 - 0.5).round(), str(mark.text), HORIZONTAL_ALIGNMENT_CENTER, w, 7, INK)


func _buttons() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and pad.uses_buttons()


# --- Touch and the mouse ---------------------------------------------------------------

## The pin at a point of this control, or -1.
func hit(p: Vector2) -> int:
	var best := -1
	var best_d := INF
	for i in pins.size():
		var d := (on_view(pins[i].at) - p).abs()
		if d.x > maxf(REACH, float(pins[i].wide) / 2.0 + 3.0) or d.y > REACH:
			continue
		if d.length() < best_d:
			best_d = d.length()
			best = i
	return best


func _gui_input(event: InputEvent) -> void:
	if _pad_event(event):
		accept_event()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		explain(hit(event.position))
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
			_dragging = false
			_held = false
			_hold = HOLD if hit(_press) >= 0 else -1.0
		else:
			_hold = -1.0
			if _press.x >= 0.0 and not _dragging and not _held:
				_tap(event.position)
			_press = Vector2(-1, -1)
		accept_event()
	elif event is InputEventMouseMotion:
		if _press.x >= 0.0:
			if not _dragging and event.position.distance_to(_press) > SLOP:
				_dragging = true
				_hold = -1.0
			if _dragging:
				pan_by(event.relative)
			accept_event()
		elif _with_mouse():
			var i := hit(event.position)
			if i >= 0:
				pick(i, true, true)


func _with_mouse() -> bool:
	var pad := get_node_or_null("/root/PadInput")
	return pad != null and str(pad.kind) == "mouse"


func _tap(p: Vector2) -> void:
	var i := hit(p)
	if i < 0:
		return
	if i == at or _with_mouse():
		pick(i, true, true)
		enter()
	else:
		pick(i)


## What's this? for a pin: the same words its button always had.
func explain(i: int) -> void:
	if i < 0:
		return
	pick(i, true, true)
	var info := about(pins[i])
	Input.vibrate_handheld(25)
	ExplainDialog.show_for(self, info)


static func about(p: Dictionary) -> Dictionary:
	var info := {}
	match str(p.service):
		"fish":
			info = Explainers.go_fishing()
		"levels":
			info = Explainers.elevator()
		"road", "door", "closed", "shops":
			pass
		"embassy" when str(p.part) != "":
			pass
		"fishmonger", "fishing_store", "camping", "steen", "eguas", "toys", "gels", "goods":
			info = TownShops.about(str(p.service))
		_:
			info = Explainers.place(str(p.service))
	var out := {"title": str(p.title), "text": str(info.get("text", p.line if str(p.line) != "" else p.shut)), "icon": info.get("icon", p.icon)}
	if str(p.tier) != "":
		out.text = TranslationServer.translate(str(Inn.tier(str(p.tier)).get("about", ""))) + " " + out.text
	return out


# --- A controller and the keys -----------------------------------------------------------

const DIRS := {"ui_left": Vector2.LEFT, "ui_right": Vector2.RIGHT, "ui_up": Vector2.UP, "ui_down": Vector2.DOWN}


func _pad_event(event: InputEvent) -> bool:
	if not has_focus():
		return false
	if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		if not event.device in _sticks:
			_sticks.append(event.device)
		return true   # _stick() reads it: a push is dozens of these (issue #1061)
	if event.is_action_pressed("ui_accept") and not event.is_echo():
		enter()
		return true
	if event.is_action_pressed("ui_explain") and not event.is_echo():
		explain(at)
		return true
	for dir in DIRS:
		if event.is_action_pressed(dir, true):
			# A held stick repeats through PadInput as an action: _stick() has it.
			if not (event is InputEventAction and _stick_at().length() > StickSteps.REST):
				go(DIRS[dir], event.is_echo() or event is InputEventAction)
			return true
	return false


func _stick_at() -> Vector2:
	var out := Vector2.ZERO
	for device in Input.get_connected_joypads() + _sticks:
		var s := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if s.length() > out.length():
			out = s
	return out


func _stick(delta: float) -> void:
	if not has_focus() or TopPanel.covers(self):
		_steps.rest()
		return
	var dir := _steps.step(_stick_at(), delta)
	if dir != Vector2.ZERO:
		go(dir)


## To the pin that way; past the last one, out of the town to the buttons above
## or below it (`held`: a held direction stops at the last pin).
func go(dir: Vector2, held := false) -> void:
	var i := toward(at, dir)
	if i >= 0:
		pick(i)
		return
	if held:
		return
	var pad := get_node_or_null("/root/PadInput")
	if pad == null:
		return
	var side := SIDE_LEFT
	if absf(dir.y) > absf(dir.x):
		side = SIDE_BOTTOM if dir.y > 0.0 else SIDE_TOP
	elif dir.x > 0.0:
		side = SIDE_RIGHT
	pad.go_to(pad.neighbour(self, side))


## The next pin from pin `from` in direction `dir`: the nearest that way, where
## a step to the side counts twice. test_city_views.gd checks that it reaches
## every pin of every town.
func toward(from: int, dir: Vector2) -> int:
	if from < 0 or from >= pins.size():
		return 0 if not pins.is_empty() else -1
	var best := -1
	var best_score := INF
	for i in pins.size():
		var d: Vector2 = pins[i].at - pins[from].at
		var along := d.dot(dir)
		var side := (d - dir * along).length()
		if i == from or along <= 4.0 or side > along * 2.5:
			continue
		if along + side * 2.0 < best_score:
			best_score = along + side * 2.0
			best = i
	return best


func prompts() -> Array:
	var p := pin()
	var out := [["move", tr("Move")]]
	if not p.is_empty() and str(p.shut) == "":
		out.append(["ui_accept", str(p.go)])
	if dock() >= 0 and not (not p.is_empty() and str(p.service) == "fish"):
		out.append(["ui_fish", tr("Go fishing")])
	out.append(["ui_explain", tr("What's this?")])
	out.append(["tabs", tr("Map") + " · " + tr("Sinoi")])
	out.append(["ui_cancel", back_name() if not trail.is_empty() else tr("Map")])
	return out
