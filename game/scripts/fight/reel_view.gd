class_name ReelView
## The new fishing fight's reel on the screen (Deovandski, 2027-01-02: "actually
## draw a reel, and that's going to go forward or backward or stay still"; white
## paper chapter 18): a brass reel that turns as the spool does, with round
## arrows the way it should go. No arrow points up or down: a playtester took
## the old strip's for the way to move in the fight box.
##
## Beside the box on a wide screen, under it on an upright one. plan() says
## where its parts go, draw() draws them; the fight (modes/line_fight.gd) says
## what the reel is doing.

## The reel's sizes, as tools/mock_art.py draws them: FRAMES turned a little
## each, the spool on the first row and the handle on the second, then the line
## wound on it, from little to much.
const SIZES := [22, 16, 11]
const FRAMES := 24
const WOUND := 5
## The ring its arrows need round it.
const RING := 8.0
const PLATE := 14.0
## Less height than this under the plate (a lesson's small picture) holds no hint.
const ROOM := 16.0

const DARK := Color("181425")
const WOOD := Color("8d5338")
const WOOD_LIT := Color("b97a4c")
const WOOD_EDGE := Color("33191a")
const CREAM := Color("ffefc2")
const BLUE := Color("6fa3c0")
## The line, as it strains: fine, half gone, nearly gone.
const LINE := Color("f4f7fb")
const YELLOW := Color("ffd23f")
const RED := Color("ff3b4e")
const PALE := Color("ffb3b8")


## How the reel's hand works it now: one of AccessSettings.REEL_WAYS. Hold to
## play spares the thumb its circles: two buttons, held.
static func way_now() -> String:
	AccessSettings.ensure()
	var pad := LessonHands._pad()
	if AccessSettings.reel_way == "circles" and pad != null and pad.hold_to_play:
		return "buttons"
	return AccessSettings.reel_way


## Where everything goes in `r`: "reel" (its middle), "radius", "plate" (what
## it asks for), "hint" (what turns it: a rect), and for a thumb "thumb" (where
## it may go), "out" and "in" (two buttons) or "track" (to slide on). `hand` is
## true when the hand that turns it is on the left.
static func plan(r: Rect2, under: bool, hand: bool, touch: bool, _way := "circles") -> Dictionary:
	var out := {"radius": SIZES[-1]}
	var rest: Rect2
	if under:
		for s: int in SIZES:
			if s * 2.0 + RING * 2.0 + PLATE <= r.size.y:
				out.radius = s
				break
		var wide := clampf(out.radius * 2.0 + RING * 2.0 + 6.0, 62.0, r.size.x * 0.45)
		# A thumb covers what it's on, so the reel is on the other side of it. For
		# a stick, a wheel and keys it's on the hand's own.
		var at_left := hand != touch
		var mine := Rect2(r.position.x if at_left else r.end.x - wide, r.position.y, wide, r.size.y)
		out.reel = Vector2(mine.get_center().x, mine.position.y + (mine.size.y - PLATE) / 2.0).round()
		out.plate = Rect2(mine.position.x, r.end.y - PLATE, wide, PLATE)
		rest = Rect2(mine.end.x + 4.0 if at_left else r.position.x, r.position.y, r.size.x - wide - 4.0, r.size.y)
		var hint := Vector2(minf(rest.size.x, 74.0), 30.0)
		out.hint = Rect2(Vector2(rest.position.x if at_left else rest.end.x - hint.x, out.reel.y - 13.0), hint)
	else:
		for s: int in SIZES:
			if s * 2.0 + RING * 2.0 <= r.size.x and s * 2.0 + RING * 2.0 + PLATE * 3.0 <= r.size.y:
				out.radius = s
				break
		var half := float(out.radius) + RING
		var from := r.position.y + (1.0 if touch else maxf(r.size.y * 0.4 - half, 1.0))
		out.reel = Vector2(r.get_center().x, from + half).round()
		out.plate = Rect2(r.position.x, out.reel.y + half + 1.0, r.size.x, PLATE)
		var foot: float = out.plate.end.y + 2.0
		rest = Rect2(r.position.x, foot, r.size.x, maxf(r.end.y - foot, 0.0))
		out.hint = Rect2(rest.position, Vector2(rest.size.x, minf(rest.size.y, 30.0)))
	out.thumb = rest
	var half_w := floorf((rest.size.x - 2.0) / 2.0)
	out["out"] = Rect2(rest.position, Vector2(half_w, rest.size.y))
	out["in"] = Rect2(Vector2(rest.end.x - half_w, rest.position.y), Vector2(half_w, rest.size.y))
	var track := minf(30.0, rest.size.x)
	out.track = Rect2(rest.position.x if hand else rest.end.x - track, rest.position.y, track, rest.size.y)
	if not under:
		out.track.position.x = roundf(rest.get_center().x - track / 2.0)
	return out


static var _sheets := {}   # kept: a drawing holds no picture alive by itself


static func sheet(radius: int) -> Texture2D:
	if not _sheets.has(radius):
		_sheets[radius] = Art.tex("res://assets/placeholder/ui/fishing_reel_%d.png" % radius)
	return _sheets[radius]


# --- The reel ---------------------------------------------------------------------------

## `angle` how far it has turned, `wound` how much line is on it (0 to 1).
static func draw_reel(canvas: CanvasItem, at: Vector2, radius: int, angle: float, wound: float) -> void:
	var tex := sheet(radius)
	if tex == null:
		canvas.draw_circle(at, radius, WOOD)
		return
	var cell := Vector2(radius * 2 + 1, radius * 2 + 1)
	var to := Rect2(at - Vector2(radius, radius), cell)
	var turned := posmod(roundi(angle / TAU * FRAMES), FRAMES)
	var much := clampi(roundi(wound * (WOUND - 1)), 0, WOUND - 1)
	for part: Vector2i in [Vector2i(turned, 0), Vector2i(much, 2), Vector2i(turned, 1)]:
		canvas.draw_texture_rect_region(tex, to, Rect2(Vector2(part) * cell, cell))


## Round arrows the way to turn it: one for slowly, three for fast, two brakes
## on the rim to hold it still. They go round at that pace; `still` keeps them
## in place (Reduce flashing and motion).
static func draw_arrows(canvas: CanvasItem, at: Vector2, radius: int, ask: int, seconds: float, tint: Color, still: bool) -> void:
	if ask == LineReel.HOLD:
		for s: float in [-1.0, 1.0]:
			var brake := Rect2(at + Vector2(s * (radius + 4.0) - 2.0, -radius * 0.45).round(), Vector2(4.0, roundf(radius * 0.9)))
			canvas.draw_rect(brake.grow(1.0), DARK)
			canvas.draw_rect(brake, tint)
		return
	var fast := absi(ask) == 2
	var way := -1.0 if ask < 0 else 1.0
	var count := 3 if fast else 1
	var long := 1.35 if fast else 2.2
	var r := radius + 4.0
	var head := clampf(radius * 0.24, 3.0, 5.0)
	var turned := 0.0 if still else seconds * (5.0 if fast else 2.0) * way
	for i in count:
		var from := turned + i * TAU / count
		var to := from + way * long
		var tip := at + Vector2.from_angle(to + way * head / r) * r
		var back := at + Vector2.from_angle(to) * r
		var side := Vector2.from_angle(to) * head
		canvas.draw_arc(at, r, from, to, 14, DARK, 4.5)
		canvas.draw_colored_polygon(_grown([back - side, back + side, tip + (tip - back) * 0.5]), DARK)
		canvas.draw_arc(at, r, from, to, 14, tint, 2.5)
		canvas.draw_colored_polygon(PackedVector2Array([back - side, back + side, tip + (tip - back) * 0.5]), tint)


static func _grown(points: Array) -> PackedVector2Array:
	var mid: Vector2 = (points[0] + points[1] + points[2]) / 3.0
	var out := PackedVector2Array()
	for p: Vector2 in points:
		out.append(p + (p - mid).normalized() * 1.8)
	return out


# --- Wood and words ---------------------------------------------------------------------

static func draw_wood(canvas: CanvasItem, r: Rect2, lit := false, edge := WOOD_EDGE) -> void:
	canvas.draw_rect(r, WOOD_EDGE)
	canvas.draw_rect(r.grow(-1.0), WOOD_LIT if lit else WOOD)
	if edge != WOOD_EDGE:
		canvas.draw_rect(r.grow(-0.5), edge, false, 1.0)


## Words in the middle of `r`, a size smaller at a time, then on two lines.
static func draw_words(canvas: CanvasItem, r: Rect2, words: String, ink: Color, size := 8) -> void:
	var fit := FightStage._fit_banner_line(words, size, r.size.x - 4.0)
	var lines: Array = fit[1]
	var step := float(fit[0]) * 0.95
	for i in lines.size():
		FightMode.text(canvas, r.get_center() + Vector2(0.0, (i - (lines.size() - 1) / 2.0) * step), str(lines[i]), ink, int(fit[0]))


# --- What turns it ----------------------------------------------------------------------

## Two things to press, out on the left and in on the right, each with its
## glyphs over its word; the one to press now is bright.
static func draw_pair(canvas: CanvasItem, r: Rect2, ask: int, tint: Color, out: Array, pull: Array) -> void:
	var half := Vector2(r.size.x / 2.0, r.size.y)
	for i in 2:
		var cell := Rect2(r.position + Vector2(half.x * i, 0.0), half)
		var now := ask != LineReel.HOLD and (ask > 0) == (i == 1)
		var wide := -1.0
		var list: Array = (pull if i == 1 else out).duplicate()
		list.reverse()   # Shift, then the key
		for t: Texture2D in list:
			wide += t.get_width() + 1.0
		var x := roundf(cell.get_center().x - wide / 2.0)
		var y := cell.position.y + 2.0
		for t: Texture2D in list:
			if now:
				canvas.draw_rect(Rect2(Vector2(x, y), t.get_size()).grow(1.0), tint)
			canvas.draw_texture(t, Vector2(x, y), Color.WHITE if now else Color(1, 1, 1, 0.5))
			x += t.get_width() + 1.0
		_shaded(canvas, Rect2(cell.position + Vector2(0.0, 12.0), Vector2(half.x, 10.0)), TranslationServer.translate("In", "reel line in") if i == 1 else TranslationServer.translate("Out", "let line out"), CREAM if now else Color(CREAM, 0.6))


## A mouse, its wheel rolling the way to turn it.
static func draw_wheel(canvas: CanvasItem, r: Rect2, ask: int, seconds: float) -> void:
	var way := 0.0 if ask == LineReel.HOLD else (-1.0 if ask < 0 else 1.0)
	LessonHands.mouse(canvas, Vector2(r.get_center().x, r.position.y + 11.0), false, false, 1.0, way * (2.0 if absi(ask) == 2 else 1.0), seconds)
	_shaded(canvas, Rect2(r.position + Vector2(0.0, 21.0), Vector2(r.size.x, 9.0)), TranslationServer.translate("Wheel"), CREAM)


## The stick on the reel's side, going round (or up and down) as it should.
static func draw_stick(canvas: CanvasItem, r: Rect2, ask: int, way: String, seconds: float, left: bool) -> void:
	var at := Vector2(r.get_center().x, r.position.y + 13.0).round()
	var turn := 0.0 if ask == LineReel.HOLD else (-1.0 if ask < 0 else 1.0)
	var fast := 2.1 if absi(ask) == 2 else 0.8
	var tilt := Vector2.ZERO
	if turn != 0.0:
		tilt = Vector2.from_angle(seconds * fast * TAU * turn) if way == "circles" else Vector2(0.0, turn * (1.0 if absi(ask) == 2 else 0.5))
	var pad := LessonHands._pad()
	LessonHands._draw_stick(canvas, at, 1 if left != (pad != null and bool(pad.swap_sticks)) else 2, tilt, 2.0)


## Where a thumb may draw its circles: anywhere in `r`. A dot shows the way
## while it's up; its own trail while it's down.
static func draw_thumb_room(canvas: CanvasItem, r: Rect2, ask: int, seconds: float, trail: Array) -> void:
	canvas.draw_rect(r, Color(DARK, 0.35))
	var c := r.get_center()
	var far := clampf(minf(r.size.x, r.size.y) * 0.32, 5.0, 20.0)
	for i in 16:
		canvas.draw_rect(Rect2((c + Vector2.from_angle(i * TAU / 16.0) * far).round(), Vector2.ONE), Color(CREAM, 0.55))
	for i in trail.size():
		canvas.draw_circle(trail[i], 1.5, Color(CREAM, float(i + 1) / trail.size()))
	if trail.is_empty() and ask != LineReel.HOLD:
		var way := -1.0 if ask < 0 else 1.0
		var at := 0.0 if AccessSettings.calm else seconds * (2.1 if absi(ask) == 2 else 0.8) * TAU * way
		canvas.draw_circle(c + Vector2.from_angle(at) * far, 4.0, DARK)
		canvas.draw_circle(c + Vector2.from_angle(at) * far, 3.0, CREAM)
	canvas.draw_rect(r, Color(CREAM, 0.35), false, 1.0)


## One of the two buttons, edged while it's the one to hold; for fast, two
## dots: tap, then hold.
static func draw_button(canvas: CanvasItem, r: Rect2, words: String, ask: int, way: int, down: bool, tint: Color) -> void:
	var now := ask != LineReel.HOLD and signi(ask) == way
	draw_wood(canvas, r, down, tint if now else WOOD_EDGE)
	draw_words(canvas, r, words, CREAM if now or down else Color(CREAM, 0.6))
	if now and absi(ask) == 2:
		var foot := Vector2(r.get_center().x, r.end.y - 8.0).round()
		canvas.draw_rect(Rect2(foot + Vector2(-9.0, -1.0), Vector2(3.0, 3.0)), CREAM)
		canvas.draw_rect(Rect2(foot + Vector2(-3.0, -1.0), Vector2(12.0, 3.0)), CREAM)


## A track to slide on: down reels in. Its grooves turn with the spool.
static func draw_track(canvas: CanvasItem, r: Rect2, spool: float, tint: Color) -> void:
	canvas.draw_rect(r, Color.BLACK if AccessSettings.high_contrast else Color("14202e"))
	var y := fposmod(spool, 7.0)
	while y < r.size.y:
		canvas.draw_rect(Rect2(r.position.x + 1.0, floorf(r.position.y + y), r.size.x - 2.0, 1.0), Color(1, 1, 1, 0.1 + 0.25 * sin(PI * y / r.size.y)))
		y += 7.0
	canvas.draw_rect(r, tint, false, 1.0)


## Words on the scene, with a dark edge.
static func _shaded(canvas: CanvasItem, r: Rect2, words: String, ink: Color) -> void:
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		draw_words(canvas, Rect2(r.position + d, r.size), words, Color(DARK, ink.a), 7)
	draw_words(canvas, r, words, ink, 7)


# --- The line ---------------------------------------------------------------------------

## How a line strained `strain` (0 to 1) looks: white, yellow from half, then
## blinking red, fewer than three times a second ("the line flash yellow into
## red"). High contrast has no yellow or red: it turns from grey to the colour
## that counts (`in_box`, where the box's greys apply) or white, and then blinks.
static func line_tint(strain: float, seconds: float, in_box := false) -> Color:
	var red := strain >= float(LineRules.data().reel.red)
	var blink := red and not AccessSettings.calm and int(seconds * 5.0) % 2 != 0
	if AccessSettings.high_contrast:
		var bright := strain >= float(LineRules.data().reel.yellow) and not blink
		return (FightMode.GREEN if in_box else Color.WHITE) if bright else Color("9aa0a8")
	if strain < float(LineRules.data().reel.yellow):
		return LINE
	if not red:
		return YELLOW
	return PALE if blink else RED


## The line from `a` to `b`: thicker on a dark edge once it strains, and
## trembling at the end.
static func draw_line(canvas: CanvasItem, a: Vector2, b: Vector2, strain: float, seconds: float, in_box := false) -> void:
	var tint := line_tint(strain, seconds, in_box)
	if strain < float(LineRules.data().reel.yellow):
		canvas.draw_line(a, b, tint, 1.0)
		return
	canvas.draw_line(a, b, DARK, 4.0)
	canvas.draw_line(a, b, tint, 2.0)


static func tremble(strain: float, seconds: float) -> float:
	return roundf(sin(seconds * 40.0)) if strain >= float(LineRules.data().reel.red) and not AccessSettings.calm else 0.0
