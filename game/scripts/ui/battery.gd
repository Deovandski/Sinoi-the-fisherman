class_name Battery
extends HBoxContainer
## Sinoi's energy as a battery with his face by it (Deovandski, 2026-12-13,
## #798: "No more bars anywhere but rather a battery indicator with sinoi's
## face by it both on main world map and during travel mode. On the fight
## screen it will still be the same battery render but larger."). The one
## place the energy is drawn: the world map's top bar, travel mode's top row
## and, through `draw_battery()` at a bigger scale, the fight screen.
##
## The fill is the energy he has left, the bar in use counted by how much of
## it is left. Green from 40%, yellow from 20%, red under 20%, flashing red
## under 10% (steady red with Reduce flashing and motion, #610).
##
## Sinoi's own battery stands up and holds white fire (#836; Deovandski: "a
## liquid white flame that empties from top to bottom", from Vol 1's soul
## fire, "harmless white fire", a "flaming white ooze"; "add cyan glimmer on
## the edge of the flame for extra flare"): white ooze whose level sinks from
## top to bottom, flames licking off its surface (lower as he tires) and a
## cyan glimmer along the flame's edge. Its outline warns instead of the fill:
## silver, yellow from under 40%, red under 20%, flashing under 10%. The
## device's battery stays the plain one lying down, like a phone's.
##
## The world map shows it as a card at its top left (`card`, twice the size
## in a yellow frame, like the fight screen's), and its top bar shows the
## device's own battery (`show_device()`, no face; Deovandski, 2026-12-13:
## "the top right battery icon will now be the actual battery of the device
## the user has, so remove the sinoi icon from there").
##
##   var battery := Battery.new()
##   battery.show_for(save)        # again whenever his energy changes
##   battery.card = true           # the big framed one (map, fight screen)
##   var phone := Battery.new()
##   phone.show_device(DeviceBattery.read())   # hides itself when unknown
##   # in another node's _draw():
##   Battery.draw_battery(self, at, Battery.fraction_of(save), 2, time)

const GREEN := Color("63c74d")
const YELLOW := Color("fee761")
const RED := Color("e43b44")
const SHELL := Color("c0cbdc")   # the battery's outline
const EMPTY := Color("181425")   # inside, where it has run out
const FACE := 9                  # the face icon, 9 x 9 at 1x
const BODY := Vector2(15, 9)     # the device's battery's body at 1x, the nub after it
const UPRIGHT := Vector2(9, 15)  # Sinoi's battery's body at 1x, standing up, the nub on top (#836)
const WHITE := Color("ffffff")   # the fire-ooze
const OOZE := Color("d6e0ec")    # its shimmer and its tongues' tips
const GLIMMER := Color("2ce8f5") # the cyan along the flame's edge
const SMOKE := Color("6e7a96")   # burnt out
const LICKS := [0, 1, 2, 1, 0, 1, 3, 1, 0, 2, 1, 0, 1, 2]   # how high each column's flame licks
const FLICKER := 6.0             # the flames' steps a second
const GAP := 2
const FRAME := Color("ffd166")   # the card's yellow frame (#804: "Have an yellow border on it to standardize")
const CARD_BG := Color("22305a")   # a warning chip's (NoticeChips.Chip), so the column reads as one set (#808)
const CARD_PX := 2               # the fight screen's card: twice the size
const CARD_W := 31               # the map's card and the warning chips under it, 1x wide (#808)
const CHIP_H := 15               # a warning chip's height at 1x (the battery card's before #836)

var fraction := 1.0
## The percentage beside it, as a phone shows its battery.
var show_percent := true:
	set(value):
		show_percent = value
		if _label != null:
			_label.visible = value
## Sinoi's face by the battery; off for the device's battery.
var face := true:
	set(value):
		face = value
		_layout()
## In a yellow frame, without the percentage (the map's top left, at 1x the
## size of Sinoi's warning chips under it, #808; the fight screen draws the
## same twice the size with `draw_card()`).
var card := false:
	set(value):
		card = value
		_layout()
## Plugged in (the device's battery): a bolt over it.
var charging := false
var _time := 0.0
var _icon := Control.new()
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override("separation", GAP)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.draw.connect(_draw_icon)
	add_child(_icon)
	_label = UiParts.small_label(SHELL)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	tooltip_text = TranslationServer.translate("Energy")
	_layout()


func _layout() -> void:
	if _label == null:
		return
	_icon.custom_minimum_size = card_size(1) if card else size_at(1, face)
	_label.visible = show_percent and not card
	_icon.queue_redraw()


func _draw_icon() -> void:
	if card:
		draw_card(_icon, Vector2.ZERO, fraction, 1, _time)
		return
	draw_battery(_icon, Vector2.ZERO, fraction, 1, _time, face)
	if charging:
		var bolt := HudIcons.icon("energy")
		if bolt != null:
			var at := Vector2(FACE + GAP if face else 0, 0) + (BODY - Vector2(bolt.get_size())) / 2.0
			_icon.draw_texture(bolt, at.floor())


## The device's battery (DeviceBattery.read()): {"percent", "charging"}, or
## {} to hide it.
func show_device(info: Dictionary) -> void:
	visible = not info.is_empty()
	if info.is_empty():
		set_process(false)
		return
	face = false
	fraction = clampf(float(info.get("percent", 0)) / 100.0, 0.0, 1.0)
	charging = bool(info.get("charging", false))
	_label.text = "%d%%" % roundi(fraction * 100.0)
	_label.add_theme_color_override("font_color", RED if fraction < 0.2 and not charging else SHELL)
	tooltip_text = "%s %d%%" % [TranslationServer.translate("Battery"), roundi(fraction * 100.0)]
	set_process(flashing(fraction) and not charging)
	_icon.queue_redraw()


func show_for(save: Dictionary) -> void:
	fraction = fraction_of(save)
	_label.text = "%d%%" % percent(fraction)
	_label.add_theme_color_override("font_color", RED if fraction < 0.2 else SHELL)
	tooltip_text = "%s %d%%" % [TranslationServer.translate("Energy"), percent(fraction)]
	set_process(face and fraction > 0.0 and not AccessSettings.calm or flashing(fraction))
	_icon.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var step := int(_time * FLICKER)
	_time += delta
	# The flames flicker a few times a second: redraw only when they move.
	if int(_time * FLICKER) != step or flashing(fraction):
		_icon.queue_redraw()


## How full he is, 0..1: the full bars, plus what's left of the one in use.
static func fraction_of(save: Dictionary) -> float:
	var play: Dictionary = save.get("play", {})
	var energy := int(play.get("energy", 0))
	var most := maxi(Skills.max_energy(save), energy)
	if energy <= 0 or most <= 0:
		return 0.0
	return clampf((float(energy - 1) + TimeKeeper.bar_left(save)) / float(most), 0.0, 1.0)


## A number of energy bars (a dish, a bed, a craft) as a share of his full
## battery, in percent: the words say percent, never bars (#798). Without a
## save, the one being played.
static func share(bars: float, save: Dictionary = {}) -> int:
	if save.is_empty():
		var tree := Engine.get_main_loop() as SceneTree
		var keeper: Node = tree.root.get_node_or_null("/root/SaveManager") if tree != null else null
		if keeper != null:
			save = keeper.get("data")
	return roundi(bars / float(maxi(Skills.max_energy(save), 1)) * 100.0)


static func percent(f: float) -> int:
	# Never "0%" while some is left: he can still fish.
	return 1 if f > 0.0 and f < 0.01 else roundi(f * 100.0)


static func colour(f: float) -> Color:
	if f >= 0.4:
		return GREEN
	if f >= 0.2:
		return YELLOW
	return RED


static func flashing(f: float) -> bool:
	return f < 0.1 and not AccessSettings.calm


## The face and the battery, `px` screen pixels to a pixel of art: Sinoi's
## upright one with its nub on top, or the device's lying down.
static func size_at(px: int, with_face := true) -> Vector2:
	if with_face:
		return Vector2(FACE + GAP + UPRIGHT.x, UPRIGHT.y + 1) * px
	return Vector2(BODY.x + 1, BODY.y) * px


## The card: the face and the battery at `px`, in a yellow frame `px` wide,
## the warning chips' width (#808) and as tall as the upright battery needs
## (#836).
static func card_size(px: int) -> Vector2:
	return Vector2(CARD_W, size_at(1).y + 6) * px


## A warning chip in the map's column under the card (#808): the card's width,
## its old height, so a chip's small icon doesn't float in a tall box (#836).
static func chip_size(px: int) -> Vector2:
	return Vector2(CARD_W, CHIP_H) * px


## Draws the card with its top left at `at` (the map's top left, the fight
## screen over Sinoi's head).
static func draw_card(ci: CanvasItem, at: Vector2, f: float, px: int, time: float) -> void:
	var s := card_size(px)
	var w := float(px)
	ci.draw_rect(Rect2(at, s), CARD_BG)
	ci.draw_rect(Rect2(at, Vector2(s.x, w)), FRAME)
	ci.draw_rect(Rect2(at + Vector2(0, s.y - w), Vector2(s.x, w)), FRAME)
	ci.draw_rect(Rect2(at, Vector2(w, s.y)), FRAME)
	ci.draw_rect(Rect2(at + Vector2(s.x - w, 0), Vector2(w, s.y)), FRAME)
	var inside := size_at(1)
	draw_battery(ci, at + Vector2(floorf((CARD_W - inside.x) / 2.0), 3) * px, f, px, time)


## Draws the face and the battery with their top left at `at`; returns the
## bottom right corner.
static func draw_battery(ci: CanvasItem, at: Vector2, f: float, px: int, time: float, with_face := true) -> Vector2:
	var p := float(px)
	if with_face:
		return _draw_upright(ci, at, f, px, time)
	var b := at
	var lit := not flashing(f) or int(time * 4.0) % 2 == 0
	var shell := RED if flashing(f) and lit else SHELL
	# The body's outline, the nub on its right, the empty inside.
	ci.draw_rect(Rect2(b, BODY * p), shell)
	ci.draw_rect(Rect2(b + Vector2(BODY.x, 3) * p, Vector2(1, 3) * p), shell)
	ci.draw_rect(Rect2(b + Vector2(1, 1) * p, (BODY - Vector2(2, 2)) * p), EMPTY)
	# The charge: 11 x 5 inside a pixel of margin, at least a sliver while
	# any is left.
	var inner := Vector2(BODY.x - 4, BODY.y - 4)
	var w := ceilf(inner.x * f) if f > 0.0 else 0.0
	if w > 0.0 and lit:
		var c := colour(f)
		var at_fill := b + Vector2(2, 2) * p
		ci.draw_rect(Rect2(at_fill, Vector2(w, inner.y) * p), c)
		ci.draw_rect(Rect2(at_fill, Vector2(w, 1) * p), c.lightened(0.35))
	return at + size_at(px, with_face)


## Sinoi's battery (#836): his face, then the upright battery of white fire.
static func _draw_upright(ci: CanvasItem, at: Vector2, f: float, px: int, time: float) -> Vector2:
	var p := float(px)
	var full := size_at(1)
	var pic := HudIcons.icon("face")
	if pic != null:
		ci.draw_texture_rect(pic, Rect2(at + Vector2(0, floorf((full.y - FACE) / 2.0)) * p, Vector2(FACE, FACE) * p), false)
	var b := at + Vector2(FACE + GAP, 1) * p
	var lit := not flashing(f) or int(time * 4.0) % 2 == 0
	var shell := SHELL if f >= 0.4 else (YELLOW if f >= 0.2 else RED)
	if not lit:
		shell = RED.darkened(0.6)
	ci.draw_rect(Rect2(b, UPRIGHT * p), shell)
	ci.draw_rect(Rect2(b + Vector2(3, -1) * p, Vector2(3, 1) * p), shell)
	ci.draw_rect(Rect2(b + Vector2(1, 1) * p, (UPRIGHT - Vector2(2, 2)) * p), EMPTY)
	if lit:
		_draw_fire(ci, b + Vector2(1, 1) * p, Vector2i(UPRIGHT) - Vector2i(2, 2), f, p, time)
	return at + full * p


## The white fire-ooze in a `room`-sized space at `at`: its level sinks from
## the top as `f` drains, flames lick off its surface, a cyan glimmer runs
## along its edge. Burnt out, a wisp of smoke.
static func _draw_fire(ci: CanvasItem, at: Vector2, room: Vector2i, f: float, p: float, time: float) -> void:
	var w := room.x
	var h := room.y
	if f <= 0.0:
		for d in [Vector2i(w / 2, h - 1), Vector2i(w / 2 - 1, h - 2), Vector2i(w / 2, h - 3), Vector2i(w / 2 + 1, h - 4)]:
			ci.draw_rect(Rect2(at + Vector2(d) * p, Vector2(p, p)), SMOKE)
		return
	var still := AccessSettings.calm   # Reduce flashing and motion: the flames stand still
	var step := 0 if still else int(time * FLICKER)
	var surface := h - maxi(1, roundi(f * h))   # the ooze's top row
	var tall := 1 if f < 0.25 else (2 if f < 0.6 else 3)
	# Which cells burn: the ooze, and each column's lick above it.
	var fire := {}
	for x in w:
		var lick := mini(int(LICKS[(x + step) % LICKS.size()]), tall)
		for y in range(maxi(surface - lick, 0), h):
			fire[Vector2i(x, y)] = true
	for cell in fire:
		var c := WHITE
		var x: int = cell.x
		var y: int = cell.y
		var edge := false
		for n in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0)]:
			var o: Vector2i = cell + n
			if o.x >= 0 and o.x < w and o.y >= 0 and not fire.has(o):
				edge = true
		if edge:
			# The edge: mostly pale, with cyan glimmering along it.
			c = GLIMMER if (x * 5 + y * 3 + step) % 3 == 0 else OOZE
		elif y > surface and (x * 3 + y * 5 + step) % 11 == 0:
			c = OOZE   # the ooze shimmers
		ci.draw_rect(Rect2(at + Vector2(x, y) * p, Vector2(p, p)), c)
