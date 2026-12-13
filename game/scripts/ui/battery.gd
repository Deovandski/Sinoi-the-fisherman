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
##   var battery := Battery.new()
##   battery.show_for(save)        # again whenever his energy changes
##   # in another node's _draw():
##   Battery.draw_battery(self, at, Battery.fraction_of(save), 2, time)

const GREEN := Color("63c74d")
const YELLOW := Color("fee761")
const RED := Color("e43b44")
const SHELL := Color("c0cbdc")   # the battery's outline
const EMPTY := Color("181425")   # inside, where it has run out
const FACE := 9                  # the face icon, 9 x 9 at 1x
const BODY := Vector2(15, 9)     # the battery's body at 1x, the nub after it
const GAP := 2

var fraction := 1.0
## The percentage beside it, as a phone shows its battery.
var show_percent := true:
	set(value):
		show_percent = value
		if _label != null:
			_label.visible = value
var _time := 0.0
var _icon := Control.new()
var _label: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override("separation", GAP)
	_icon.custom_minimum_size = size_at(1)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_icon.draw.connect(func() -> void: draw_battery(_icon, Vector2.ZERO, fraction, 1, _time))
	add_child(_icon)
	_label = UiParts.small_label(SHELL)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	tooltip_text = TranslationServer.translate("Energy")


func show_for(save: Dictionary) -> void:
	fraction = fraction_of(save)
	_label.text = "%d%%" % percent(fraction)
	_label.add_theme_color_override("font_color", RED if fraction < 0.2 else SHELL)
	tooltip_text = "%s %d%%" % [TranslationServer.translate("Energy"), percent(fraction)]
	set_process(flashing(fraction))
	_icon.queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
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


## The face and the battery, `px` screen pixels to a pixel of art.
static func size_at(px: int) -> Vector2:
	return Vector2(FACE + GAP + BODY.x + 1, BODY.y) * px


## Draws the face and the battery with their top left at `at`; returns the
## bottom right corner.
static func draw_battery(ci: CanvasItem, at: Vector2, f: float, px: int, time: float) -> Vector2:
	var p := float(px)
	var face := HudIcons.icon("face")
	if face != null:
		ci.draw_texture_rect(face, Rect2(at, Vector2(FACE, FACE) * p), false)
	var b := at + Vector2(FACE + GAP, 0) * p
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
	return at + size_at(px)
