class_name FightMode
extends RefCounted
## One fight-box mode. The host (scripts/fight/fight_stage.gd) owns the box,
## the catch meter and the touches; a mode only judges input and draws.
##
## Coordinates are pad space: (0, 0) is the box's top-left corner and both
## axes run to `side`. The host converts touches into pad space (the point
## the mode's gap above the finger), so modes never see screen positions.
##
## Meter changes are fractions of the catch meter: it starts at 0.25, the
## fish is caught at 1.0 and gets away at 0. Tuning numbers come from
## data/fight_modes.json so they can be balanced without touching code.
##
## Every mode can be easy or hard. `difficulty` runs from 0 (easiest) to 1
## (hardest); a tuning value written as [easy, hard] is blended by it, so
## each fish can later pick its own difficulty per mode.

const GOLD := Color("ffd166")
const GREEN := Color("06d6a0")
const RED := Color("ef476f")
const BLUE := Color("118ab2")
const CYAN := Color("22d3ee")
const WHITE := Color("eef6fa")
const FAINT := Color(1, 0.82, 0.4, 0.45)
const POP_TIME := 0.6

var id := ""
var tuning := {}
var side := 120.0
## 0 = easiest, 1 = hardest (the touch test's slider shows 0-10). Tuning
## is read live, so a fish section can raise it while the fight goes on.
var difficulty := 0.5:
	set(value):
		difficulty = clampf(value, 0.0, 1.0)
		_difficulty_changed()
var time := 0.0
## Short live instruction shown under the meter ("Faster!", "Lift!").
var cue := ""
## Seconds of fishing a failed section costs on top of the time played
## (#596: Reef Slide boxed in). The trip spends them on the Time Keeper,
## through FightStage.take_lost_seconds().
var lost_seconds := 0.0
## True while the CPU plays the whole game (CpuPlayer, a demo): it has no
## lag, so Timing offset leaves it alone (#941).
var by_cpu := false
## Seconds left on a land game's clock (#746), told by LandGameRun every
## frame; -1 when there's none (a fish fight).
var clock_left := -1.0
## Which way the cue says to turn, drawn as a curved arrow right after its
## text (issue #413): 1 clockwise, -1 anticlockwise, 0 none.
var cue_turn := 0
## Sound names the host should play this frame ("tick", "tock", "hit", "miss").
var sounds: Array[String] = []
## A bar of a backing beat to start now: its sound's name, or "" for none; and
## how many seconds into it the game already is. The host plays it at the
## fight's speed and clears it (Tap Tempo's beats, #1063).
var groove := ""
var groove_at := 0.0
var rng := RandomNumberGenerator.new()

var _good := 0.0
var _judged := 0.0
var _pops: Array = []  # [position, text, color, time left]


func setup(p_id: String, p_tuning: Dictionary, p_side: float, p_difficulty := 0.5) -> void:
	id = p_id
	tuning = p_tuning
	side = p_side
	difficulty = p_difficulty
	if tuning.has("seed"):
		rng.seed = int(tuning.seed)
	else:
		rng.randomize()
	_start()


# --- What a mode overrides --------------------------------------------------

## Most fingers this mode reads (the host ignores the rest).
func max_fingers() -> int:
	return 1


## True if the mode reads the motion sensor (the host then calls motion()).
func uses_motion() -> bool:
	return false


func _start() -> void:
	pass


## Called whenever `difficulty` changes.
func _difficulty_changed() -> void:
	pass


## Per frame. `fingers` maps touch index -> pad position. Returns the meter change.
func _step(_delta: float, _fingers: Dictionary) -> float:
	return 0.0


## A finger went down or up inside the pad. Returns an instant meter change.
func touch(_index: int, _position: Vector2, _pressed: bool) -> float:
	return 0.0


## Motion sensor reading in m/s^2 (gravity included); `available` is false
## while no sensor has reported anything.
func motion(_acceleration: Vector3, _available: bool) -> void:
	pass


## A good player's input for this frame, for the tests and a demo (issue
## #168): {"fingers": {index: pad position}, "touches": [[index, position,
## pressed], ...]}. Empty = the mode has no autoplay.
func autoplay(_delta: float) -> Dictionary:
	return {}


## True if autoplay() plays this mode (the test screen's Demo).
func has_autoplay() -> bool:
	return false


## The touch standard (issue #333, white paper chapter 14). A mode's kind
## comes from data/fight_modes.json; these two say where fingers belong, so
## the fight box shows it the same way in every mode: red with an arrow
## when a finger is off, green with a tick when it's on (Follow), a red
## ring under the finger when it's off (Slide), four corner arrows round
## each spot to tap (Tap).
##
## Where fingers belong right now, in pad space: [{"at": Vector2,
## "radius": float}]. Follow and Slide modes: one circle per finger they
## want, left to right. Tap modes: every spot to tap now, the most urgent
## first. Empty: nothing to point at. A tap target may add "zone" (a circle,
## ring or rect, TouchHelper.zone_light()): the fight box then lights that
## area up instead of drawing corner arrows round it (issue #411).
func targets() -> Array:
	return []


## Whether a finger at `at` is where it should be, and where it should go:
## {"ok": bool, "to": Vector2}, or {} when the mode has nothing to say.
## `order` is the finger's place left to right among `count` fingers. By
## default: its own target when there's one per finger, else the nearest.
## A mode whose targets aren't circles (a wake, a disc, a slider) overrides it.
func finger_aim(at: Vector2, order := 0, count := 1) -> Dictionary:
	return aim_circles(at, targets(), order, count)


static func aim_circles(at: Vector2, circles: Array, order := 0, count := 1) -> Dictionary:
	if circles.is_empty():
		return {}
	var pick: Dictionary = circles[order] if count == circles.size() and order < circles.size() else {}
	if pick.is_empty():
		for c in circles:
			if pick.is_empty() or at.distance_to(c.at) < at.distance_to(pick.at):
				pick = c
	return {"ok": at.distance_to(pick.at) <= float(pick.radius), "to": pick.at}


## Where a finger should go to land on a rectangle (a slider strip): ok when
## it's on it (with a little slack), else the nearest point of it.
static func aim_rect(at: Vector2, rect: Rect2, slack := 4.0) -> Dictionary:
	var to := Vector2(clampf(at.x, rect.position.x, rect.end.x), clampf(at.y, rect.position.y, rect.end.y))
	return {"ok": rect.grow(slack).has_point(at), "to": to}


## Draw the mode in the box. `shadow` is always true now (the full
## picture): it's left from the two-box layout, where the box under the
## fingers only showed light outlines.
func _draw_pad(_canvas: CanvasItem, _shadow: bool) -> void:
	pass


# --- Shared plumbing ----------------------------------------------------------

func step(delta: float, fingers: Dictionary) -> float:
	time += delta
	for p in _pops:
		p[3] -= delta
	_pops = _pops.filter(func(p): return p[3] > 0.0)
	return _step(delta, fingers)


## The mode's picture. Its words (pops like "Miss", and the cue) aren't drawn
## here since issue #686: the stage shows them in the fight box's header,
## where nothing covers them (last_pop(), cue).
func draw_pad(canvas: CanvasItem, shadow: bool) -> void:
	_draw_pad(canvas, shadow)


## The newest pop still showing: [text, colour, share of its time left 0..1],
## or [] (issue #686: the header shows it).
func last_pop() -> Array:
	if _pops.is_empty():
		return []
	var p: Array = _pops[_pops.size() - 1]
	return [str(p[1]), p[2] as Color, clampf(float(p[3]) / POP_TIME, 0.0, 1.0)]


## Hands the judgement totals since the last call to the host and resets them.
func take_judgement() -> Vector2:
	var out := Vector2(_good, _judged)
	_good = 0.0
	_judged = 0.0
	return out


## Records one judgement: `score` 0..1, `weight` is 1 for an event or delta
## seconds for continuous checks.
func judge(score: float, weight := 1.0) -> void:
	_judged += weight
	_good += clampf(score, 0.0, 1.0) * weight


func pop(at: Vector2, label: String, color: Color) -> void:
	_pops.append([at, label, color, POP_TIME])


func sfx(sound: String) -> void:
	sounds.append(sound)


## How much earlier this game judges a tap (issue #941): the player's Timing
## offset in seconds where data/access.json › offset › games lists it, 0
## elsewhere and while the CPU plays. Shift only the judging, never the
## drawing, or the shift cancels itself out.
func late() -> float:
	return 0.0 if by_cpu else AccessSettings.late(id)


## A tuning number at the current difficulty: plain numbers as they are,
## [easy, hard] pairs blended by `difficulty`.
func num(key: String, fallback: float) -> float:
	var value: Variant = tuning.get(key, fallback)
	var n := lerpf(float(value[0]), float(value[1]), difficulty) if value is Array and value.size() == 2 else float(value)
	# Generous timing (#610): wider hit windows and targets where data/access.json says.
	return n * AccessSettings.widen(id, key)


func center() -> Vector2:
	return Vector2(side, side) / 2.0


func clamp_in_pad(p: Vector2, margin: float) -> Vector2:
	return Vector2(clampf(p.x, margin, side - margin), clampf(p.y, margin, side - margin))


## A game played on four arrow buttons in the band under the box (#588;
## Deovandski: "The user will only be able to interact with those buttons and
## not the fish itself"): the stage draws them through draw_dpad(), lets
## fingers play in the band, and a controller's stick or d-pad (or the arrow
## keys) holds down the arrow it points at. The game reads its fingers as
## usual: a finger is on an arrow when it's in dpad_rects().
func dpad() -> bool:
	return false


## A game a controller's stick plays straight, with no cursor (#588, #590):
## the arrow games, and Reel Spin's crank. pad_spot() says where.
func pad_direct() -> bool:
	return dpad()


## Where a stick pushed `stick` way holds the finger down, in pad space, or
## Vector2.INF for nowhere. The arrow games: the arrow it points at.
func pad_spot(stick: Vector2, band: float) -> Vector2:
	if not dpad():
		return Vector2.INF
	var dir := Vector2(signf(stick.x), 0.0) if absf(stick.x) >= absf(stick.y) else Vector2(0.0, signf(stick.y))
	return dpad_spot(dir, band)


## True while a controller or the keyboard plays (the stage sets it), so a
## game can draw for it (Beat Notes' face buttons, #590).
var on_buttons := false


## The fish on the line was caught or got away and the same game carries on
## for the next one (Debug › Fish games): a game that builds up as it's played
## starts fresh (#612: Wake Trail's wake).
func fish_ended() -> void:
	pass


## A land game decided by the score when its clock runs out (#746:
## Territory Snipping) says whether Sinoi won; any other loses on time.
func won_at_time_up() -> bool:
	return false


## Left-handed layout (#610): this game's own control strip sits on the other
## side (AccessSettings.mirrors(): Depth Lane's slider, Ice Jig's track, Wave
## Ride's boxes).
func left_handed() -> bool:
	return AccessSettings.mirrors(id)


## High contrast (#610; Deovandski: "the scale will shift to grayscale, and use
## the 'match color' as no color while everything else is black"): the colour
## that counts right now, drawn white while everything else goes grey and
## dark. GREEN (right, on target) unless a game says otherwise (Scale
## Colours: the lure's colour).
func contrast_match() -> Color:
	return GREEN


## A game a mouse plays with its buttons (#604; Deovandski, of Braid the
## Rope and Tap Tempo: "on mouse the user can use the left click for center
## click, and right click for outer click"): a spot in the box for
## MOUSE_BUTTON_LEFT and/or MOUSE_BUTTON_RIGHT. A click with that button
## lands there, wherever the pointer is. {}: a click lands where it is.
func mouse_spots() -> Dictionary:
	return {}


## Where a press-and-hold or tap-anywhere game's player is fixed (#600):
## a controller's A and a mouse's click play there, with a flashing button
## or ring on it, and there's no cursor to move. INF: the box's middle.
func fixed_spot() -> Vector2:
	return Vector2.INF


## True when the fixed spot is a button the game draws itself, with the
## controller's A on it (#614: Harpoon Swing's Launch harpoon), so the stage
## draws no flashing A of its own.
func draws_spot() -> bool:
	return false


## A game a controller plays on buttons of its own (issue #592): River Run
## changes lane on L1/R1 and jumps on A, Deep Drop steers its slider on
## L1/R1, Coral Spiral turns its rings on them. List the buttons; the stage
## calls pad_button() as each goes down and up, and pad_axis() every frame
## with the stick (the left one, or the right if it's pushed further; the
## d-pad and the arrow keys too). No cursor; touch plays as before.
func pad_buttons() -> Array:
	return []


## A two-finger game with a left side and a right side (issue #1059: Tap
## Tempo's drum): where each side is played, {1: left, 2: right} in pad space.
## On a controller L1 plays the left and R1 the right (Q and E on keys), or
## whatever finger 1 and finger 2 are set to in Settings, with no cursor to
## move; ButtonGlyph.for_side() draws them. {}: the game has no sides.
func pad_sides() -> Dictionary:
	return {}


## A controller button's glyph drawn inside the box (#590, #592). Xbox's
## coloured buttons turn to blobs under the box's looks (the LCD inks
## colours), so those take the Steam Deck's: the same letters, light on dark.
static func button_glyph(button: int) -> Texture2D:
	return ButtonGlyph.for_button(button, ButtonGlyph.box_style())


## Whether the stick plays a part beside pad_buttons(), so the intro card
## shows it with them (Slingshot Cast's pull).
func pad_shows_stick() -> bool:
	return false


func pad_button(_button: int, _pressed: bool) -> void:
	pass


func pad_axis(_stick: Vector2) -> void:
	pass


## A game a controller plays on the stick alone, no button (#600: Ice Jig):
## the stage hands it the stick through pad_axis() and no cursor.
func pad_stick_only() -> bool:
	return false


## A game whose notes are played on a controller's face buttons (Beat Notes,
## #590, like Project Diva): the stage reads A, B, X and Y and presses a
## finger on face_spot().
func face_buttons() -> bool:
	return false


## How a controller plays what `hands` are doing now, for the lesson (issue
## #1064): {"stick": Vector2, "dpad": Vector2, "lit": [buttons]}, or {} when
## the shared rules say it right (a cursor and its button, a fixed spot, the
## arrows, two sides, the face buttons). A game with buttons of its own
## (pad_buttons()) says which each press is. Each hand is {"at", "down",
## "start" and "goal" (where the press began and ends: a swipe's way), "tilt"
## (how a stick would lean to move it so), "lifted" (just let go on purpose)};
## the second hand, when there is one, is hands[1].
func pad_lesson(_hands: Array) -> Dictionary:
	return {}


## Of `spots` (one a button), the one nearest `at`: that button.
static func nearest_button(at: Vector2, spots: Array, buttons: Array) -> Array:
	var best := 0
	for i in spots.size():
		if at.distance_to(spots[i]) < at.distance_to(spots[best]):
			best = i
	return [buttons[best]] if best < buttons.size() else []


## Where face button `button` (JOY_BUTTON_A … Y) presses, in pad space, for
## the finger `index` it plays as; Vector2.INF when it has nothing to press.
func face_spot(_button: int, _index: int) -> Vector2:
	return Vector2.INF


## The four arrows in pad space, under the box (y past `side`), centred:
## left, the up and down halves of the middle, right. `band` is how tall the
## band under the box is.
func dpad_rects(band: float) -> Dictionary:
	var w := floorf(minf(38.0, side / 4.0))
	var h := floorf(band - 6.0)
	var x := floorf(side / 2.0 - w * 1.5)
	var y := side + 3.0
	var half := floorf((h - 2.0) / 2.0)
	return {
		Vector2.LEFT: Rect2(x, y, w - 2.0, h),
		Vector2.UP: Rect2(x + w, y, w - 2.0, half),
		Vector2.DOWN: Rect2(x + w, y + half + 2.0, w - 2.0, half),
		Vector2.RIGHT: Rect2(x + w * 2.0, y, w - 2.0, h),
	}


## The middle of the arrow for `dir` (a controller holds it there).
func dpad_spot(dir: Vector2, band: float) -> Vector2:
	return (dpad_rects(band)[dir] as Rect2).get_center()


## Which arrow `at` (pad space) is on, or Vector2.ZERO for none.
func dpad_at(at: Vector2, band: float) -> Vector2:
	var rects := dpad_rects(band)
	for dir in rects:
		if (rects[dir] as Rect2).grow(1.0).has_point(at):
			return dir
	return Vector2.ZERO


## Draws the arrows, the held one lit. `canvas` is moved to the box's corner.
func draw_dpad(canvas: CanvasItem, band: float) -> void:
	var rects := dpad_rects(band)
	for key in rects:
		var dir: Vector2 = key
		var r: Rect2 = rects[dir]
		var lit: bool = dir == held_arrow()
		canvas.draw_rect(r, Color("2a4d63") if lit else Color("16303f"))
		canvas.draw_rect(r, GOLD if lit else Color("5a8aa6"), false, 1.0)
		var c := r.get_center()
		var big := clampf(minf(r.size.x, r.size.y) * 0.32, 3.0, 7.0)
		var tip := c + dir * big
		var across := Vector2(dir.y, dir.x) * big
		canvas.draw_colored_polygon(PackedVector2Array([tip, c - dir * big * 0.6 + across, c - dir * big * 0.6 - across]), GOLD if lit else WHITE)


## The arrow held now (lit on the pad), or Vector2.ZERO.
func held_arrow() -> Vector2:
	return Vector2.ZERO


## Buttons of the game's own in the band under the box, like the arrows
## (#614: Depth Lane's Hold, for a second finger while the first steers):
## name -> Rect2 in pad space (y past `side`). The stage lets fingers play
## there and draws them with draw_band_buttons(); `band` is the band's height.
func band_buttons(_band: float) -> Dictionary:
	return {}


## Whether the game plays in the band under the box (arrows or buttons).
func uses_band() -> bool:
	return dpad() or not band_buttons(FightCatalog.box_gap()).is_empty()


## The words on band button `name` (translated by the game).
func band_label(name: String) -> String:
	return name


## Whether the band button `name` is down now (lit).
func band_lit(_name: String) -> bool:
	return false


## Draws the band buttons, each with its name, the held ones lit.
func draw_band_buttons(canvas: CanvasItem, band: float) -> void:
	var rects := band_buttons(band)
	for key in rects:
		var r: Rect2 = rects[key]
		var lit := band_lit(str(key))
		canvas.draw_rect(r, Color("2a4d63") if lit else Color("16303f"))
		canvas.draw_rect(r, GOLD if lit else Color("5a8aa6"), false, 1.0)
		text(canvas, r.get_center(), band_label(str(key)), GOLD if lit else WHITE, 8)


## Where the mouse is over the box (pad space), as it moves (#614: Depth
## Lane's slider follows it); only while a mouse plays (on_mouse).
var hover_at := Vector2(-1.0, -1.0)
var on_mouse := false


## A strip of the game's own for the other hand (the new fishing fight's reel,
## Deovandski, 2027-01-02): its width as a part of the box's side, 0 for none.
## On a wide screen it's beside the box, which gets that much narrower; on an
## upright one it's a deck under the box (strip_deck). The stage lets a finger
## play on it, and hands over the mouse's wheel (wheel()), the second stick,
## its keys (pad_second()) and the triggers. strip_left() says whose hand.
func strip_part() -> float:
	return 0.0


## The narrowest it can be, in pixels, for a small box.
func strip_least() -> float:
	return 0.0


## How wide it is beside a box of `box_side`.
func strip_wide(box_side := side) -> float:
	return maxf(roundf(box_side * strip_part()), strip_least()) if strip_part() > 0.0 else 0.0


## The side of the widest box that leaves it room beside it in `wide`.
func strip_fit(wide: float) -> float:
	if strip_part() <= 0.0:
		return wide
	return minf((wide - STRIP_GAP) / (1.0 + strip_part()), wide - STRIP_GAP - strip_least())


## Where it is when it's under the box (pad space), set by the stage; empty
## while it's beside it.
var strip_deck := Rect2()
## How much taller than the box it is beside it: the band a thumb may use too.
var strip_more := 0.0


const STRIP_GAP := 4.0


## The side of the hand that turns it (PadInput.reel_left()): right for a thumb
## and a controller, left for W and S.
func strip_left() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var pad := tree.root.get_node_or_null("PadInput") if tree != null else null
	return pad.reel_left() if pad != null else left_handed()


## The strip in pad space: under the box, or past its side (x under 0 on the left).
func strip_rect() -> Rect2:
	if strip_deck.has_area():
		return strip_deck
	var wide := strip_wide()
	return Rect2(-STRIP_GAP - wide if strip_left() else side + STRIP_GAP, 0.0, wide, side + strip_more)


## Whether `at` (pad space) is on the strip's side of the box's edge.
func on_strip(at: Vector2) -> bool:
	if strip_part() <= 0.0:
		return false
	if strip_deck.has_area():
		return at.y > side + STRIP_GAP / 2.0
	return at.x < -STRIP_GAP / 2.0 if strip_left() else at.x > side + STRIP_GAP / 2.0


## Whether a finger that goes down at `at` is the strip's, with `others` down
## in the box. It stays what it was until it lifts.
func strip_takes(at: Vector2, _others: int) -> bool:
	return on_strip(at)


## Draws the strip. `canvas` is moved to the box's corner.
func draw_strip(_canvas: CanvasItem) -> void:
	pass


## The mouse's wheel, in notches, down +.
func wheel(_notches: float) -> void:
	pass


## The second stick, or the keys that stand in for it, which a mouse has too (`keys`; `fast` is the
## second finger's key held too).
func pad_second(_stick: Vector2, _keys := false, _fast := false) -> void:
	pass


## A game whose hand follows the mouse with no button pressed: the lesson
## shows none.
func hovers() -> bool:
	return false


## The d-pad and the arrow keys on their own, apart from the stick, for a game
## where the stick says where the hand is and the arrows move it (the new
## fishing fight). Set by the stage while a controller or the keyboard plays.
var pad_arrows := Vector2.ZERO


## The controller's triggers, out (left) and in (right), 0 to 1.
func pad_triggers(_pulled: Vector2) -> void:
	pass


## Whether the game draws the fishing line all the way (the new fishing fight,
## from its reel): the scene then draws none from his rod.
func own_line() -> bool:
	return false


## Where Sinoi's fishing line comes into the box, in pad space (INF: nobody
## says), for a game that draws the line on to its hook.
var line_in := Vector2.INF


## Whether the game draws the box's background itself, see-through where it
## likes: the scene behind the box then shows (the new fishing fight).
func draws_water() -> bool:
	return false


## The fight box's look (issue #576, data/styles.json kind "minigames"),
## set by FightStage. Most modes never look at it: the box's shader does the
## work.
var look := ""
## The colour the look's screen leans to (its alpha: how far), for a mode
## that draws its look itself: the season's tint on the LCD (#576).
var screen_tint := Color(0, 0, 0, 0)
## The hooked fish's own 16 px art (FishFight sets it), for a mode that draws
## the fish itself (River Run, #576). Null in a land game or a test.
var fish_art: Texture2D = null
## The fish's lore skill on this section (#741), drawn and stepped by
## FightStage over the game; null for none. The game itself never reads it.
var fish_skill: FishSkill = null


## True when this mode draws `look_id` itself, so the box puts no shader over
## it (River Run's LCD, #576).
func own_look(_look_id: String) -> bool:
	return false


## What a land game draws where its fish game draws the fish (issue #262):
## Sinoi, his boat, or a beast. Null in a fish game.
var hero: Texture2D = null
## What a land game's thieves are after, drawn where its fish game draws the
## hooked fish (Shoo the Soreno's grain sack, #752). Null in a fish game.
var prize: Texture2D = null


## Draws `hero` centred on `at` (flipped to face left when `left`), if this
## run has one: true when it did, so the mode skips its own fish.
## `blink` draws it faint (the mode's hurt flash).
func draw_hero(canvas: CanvasItem, at: Vector2, left := false, blink := false, scale_by := 1.0) -> bool:
	if hero == null:
		return false
	var s := hero.get_size() * scale_by
	var rect := Rect2((at - s / 2.0).round(), s)
	if left:
		rect = Rect2(rect.position + Vector2(rect.size.x, 0), Vector2(-rect.size.x, rect.size.y))
	canvas.draw_texture_rect(hero, rect, false, Color(1, 1, 1, 0.45 if blink else 1.0))
	return true


static func text(canvas: CanvasItem, at: Vector2, label: String, color: Color, size := 7) -> void:
	size = AccessSettings.text_size(size)   # Larger text (#610)
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	canvas.draw_string(font, Vector2(roundf(at.x - width / 2.0), roundf(at.y + size / 2.0 - 1.0)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## A small curved arrow turning one way (issue #413): `turn` 1 clockwise,
## -1 anticlockwise, round `at`.
static func turn_arrow(canvas: CanvasItem, at: Vector2, turn: int, color: Color, radius := 3.5) -> void:
	var sweep := TAU * 0.72 * signf(turn)
	var start := -PI * 0.5 - sweep * 0.5
	var end := start + sweep
	canvas.draw_arc(at, radius, start, end, 14, color, 1.0)
	var tip := at + Vector2(cos(end), sin(end)) * radius
	var along := Vector2(-sin(end), cos(end)) * signf(turn)
	var side_v := along.orthogonal() * 2.2
	canvas.draw_colored_polygon(PackedVector2Array([tip + along * 2.5, tip + side_v, tip - side_v]), color)


static func ring(canvas: CanvasItem, at: Vector2, radius: float, color: Color, width := 1.0) -> void:
	canvas.draw_arc(at, radius, 0.0, TAU, maxi(16, int(radius * 2.0)), color, width)


## Arc that fills clockwise from 12 o'clock, for hold and timer rings.
static func progress_arc(canvas: CanvasItem, at: Vector2, radius: float, amount: float, color: Color, width := 2.0) -> void:
	if amount <= 0.0:
		return
	canvas.draw_arc(at, radius, -PI / 2.0, -PI / 2.0 + TAU * clampf(amount, 0.0, 1.0), maxi(8, int(radius * 2.0)), color, width)
