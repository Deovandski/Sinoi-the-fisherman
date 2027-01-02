class_name FightStage
extends Control
## The fight box itself, shared by the fight-box test and the fish test:
## the box, the meter, the live cue, the intro card and banners, touch
## routing, the section transition, the motion sensor and placeholder sounds.
##
## One box with an offset cursor (Deovandski, 2026-12-02; the box settings
## are "box" in data/fight_modes.json):
## - A touch counts `gap` pixels above the finger (40), so the finger rests
##   under what it plays and never covers it. A band under the box, as tall
##   as the gap, shows where fingers go, and a thin line joins each finger to
##   the ring where it plays.
## - A mode can set its own gap: 0 for Reel Spin's disc and Beat Notes, where
##   the touch counts right under the finger. The box stays in the same place
##   for every mode, so it doesn't jump when a fish changes mode.
## - Every fight runs at the box's `speed` (80%) for leeway.
## - The meter (one segment per section) and the mode's live cue sit above
##   the box.
## - The touch standard (issue #333, white paper chapter 14): each mode's
##   kind (data/fight_modes.json) decides what the box shows. Follow: a
##   thick line from the finger to the cursor, red with an arrow when the
##   cursor is off its target, green with a tick when it's on. Slide: a ring
##   under the finger, bigger and red with an arrow when it's off. Tap: four
##   corner arrows pointing into each spot to tap, or a light behind the
##   area to touch when the mode gives a zone (issue #411). Swipe: a short trail.
##   The mode says where fingers belong (FightMode.targets() and finger_aim()).
## - When a fish's fight moves to its next section (switch_to), the box pulses
##   red for a moment while the next mode is named, then flashes yellow as
##   play starts: the warning Lost Ref used, kept when that mode was removed.
##
## The stage doesn't know about catches: it reports meter changes and the
## screen that owns it decides what they mean.

## A meter change from the mode (per frame or from a touch).
signal changed(amount: float)
## One frame of play went by, with the judgement totals for that frame.
signal ticked(delta: float, judgement: Vector2)

## How long the intro card waits before the fight starts by itself (issue
## #133; a touch on the box starts it sooner). A bar on the card fills meanwhile.
const INTRO_TIME := 7.0
## The first time a player meets a mini-game, its card holds this long
## whatever they touch, with a yellow border running down (Deovandski,
## 2026-12-06, issue #347: "to prevent mindless tapping away").
const FIRST_HOLD := 3.0
const HOLD_COLOR := Color("feae34")
const BANNER_TIME := 1.2
## Section transition: the warning pulse, then the yellow flash (seconds).
const WARN_TIME := 1.4
const FLASH_TIME := 0.5
const MIDDLE := 22.0
## A game's own strip under the box, on an upright screen: this part of the
## stage's height, within these.
const DECK_PART := 0.24
const DECK_LEAST := 62.0
const DECK_MOST := 80.0
## The header strip over the box (#686): the words read on it.
## The pause button, a finger's size (TapSize.LEAST).
const PAUSE_SIZE := 22.0
const HEADER := Color(0.04, 0.07, 0.11, 0.88)
## The touch standard's colours (issue #333): a finger with nothing to say,
## right, off, and the corner arrows of a spot to tap. The rings no longer
## tell the fingers apart (#242): the targets do that (Twin Drift's squares).
const FINGER := Color("eef6fa")
const RIGHT := Color("06d6a0")
const OFF := Color("ef476f")
const TAP := Color("ffd166")
const HELPER := Color("9b5de5")   # the mouse helper's fingers (#520)
## How long a swipe's trail lasts behind the finger (seconds).
const TRAIL_TIME := 0.25
## Above this difficulty (7 of 10) the touch guides go (issue #384): no
## corner arrows round the spots to tap, no arrow from a finger that's off
## to where it should be, no tick. The rings under the fingers (red off,
## green on) and the swipe trails stay. The intro card's demo keeps them.
const GUIDES_UNTIL := 0.7

var mode: FightMode
## Fill of each meter segment, 0..1. The screen that owns the stage sets it.
var meter: Array[float] = [0.25]
## Which segment is being played.
var meter_current := 0
## Marks where a segment starts filling (drawn as a faint tick).
var meter_start := 0.25
## The section's clock (issue #218), set by the screen that owns the stage:
## seconds left of `time_limit`. A negative time_left hides it.
var time_left := -1.0
var time_limit := 30.0
## Paused: nothing is judged and touches are ignored (the catch dialog is
## open). The screen that owns the stage sets it.
var held := false:
	set(value):
		held = value
		if held and mode != null:
			_release_pad_touches(false)
		if held and _groove != null:
			_groove.stop()   # the next bar starts it again

## Demo (issue #168): the mode plays itself with its autoplay, to watch
## how it's meant to be played. Touches are ignored meanwhile. It plays
## through the CPU player (issue #333) at `demo_skill` (0-10).
var demo := false:
	set(value):
		demo = value
		_cpu = null
		if mode != null:
			mode.by_cpu = demo   # a demo has no lag (#941)
		if demo:
			_intro_left = 0.0
			if mode != null:
				_release_pad_touches(false)

var _intro := {}
var _intro_left := 0.0
var _intro_time := INTRO_TIME   # how long the whole wait is (longer when a first lesson is, #1064)
var _hold := 0.0        # how long this card holds (FIRST_HOLD the first time)
var _hold_left := 0.0
var _card_ready := false   # a controller's buttons were let go since the card came up
var demo_skill := 10.0
var _cpu: CpuPlayer = null   # plays the Demo
var _demo_hands := DemoHands.new()   # and what its fingers look like (#1064)
var _warn_left := 0.0
var _flash_left := 0.0
var _banner := ""
var _banner_left := 0.0
var _wrong_spot_at := -10000   # when the last "finger goes here" nudge showed (ms)
var _gap := 0.0           # the current mode's gap
var _touches := {}        # touch index -> position in this control
var _pad_touches := {}    # touch indexes counted by the mode (in order)
var _sensor := MotionSensor.new()
var _sounds := {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
## How loud each plays: the sounds made in code (Blip), a beat's own drums
## (#1063: nothing else plays then, so they carry the game), and its groove
## under them.
const BLIP_DB := -8.0
const BEAT_DB := 6.0
const GROOVE_DB := 1.0
var _groove: AudioStreamPlayer   # a mode's backing beat, a bar at a time (#1063)
var _side := 120.0
var _strip := 0.0         # the game's own strip, as a part of the box's side (0: none)
var _strip_left := false
var _deck := 0.0          # how tall it is under the box (0: it's beside it)
var _strip_fingers := {}  # the fingers that went down on it: index -> true
var _view: Control
## The season the box is coloured for (issue #173): "spring", "summer",
## "fall" or "winter" (Seasons.now(save)); "" is the plain look.
var season := "":
	set(value):
		season = value
		_apply_look()
## The mini-games' look (issue #576, data/styles.json kind "minigames"): ""
## follows the player's (Styles.look()); a test or a screen can pick one.
var look := "":
	set(value):
		look = value
		_apply_look()
var _overlay: Control
var _preview: ModePreview
var _pause: Button
var _banner_kind := ""    # the section banner's touch helper (issue #333)
var _trails := {}         # touch index -> [[pad position, msec], ...] (Swipe modes)
var _clock := FightClock.new()   # the fight's own clock: a frozen frame can't jump it (issue #449)
## A controller's two virtual fingers (issue #520): stick n (1 left, 2 right)
## moves cursor n over the pad, its button or trigger puts it down. They play
## through _press() and _drag() like real fingers, with these touch indexes.
const PAD_FINGER := 100
## Seconds a stick held all the way takes to cross the pad.
const CURSOR_TIME := 0.6
## The mouse helper's touch indexes, and how well it plays (0-10): with a
## mouse, the CPU plays the second finger of a two-finger game (Deovandski,
## 2026-12-11: "For the two finger games have one of them auto play if it is
## a mouse").
const HELPER_FINGER := 200
const HELPER_SKILL := 8.0
var _cursor := {}         # n -> pad position of virtual finger n
var _cursor_down := {}    # n -> true while its button is held
var _helper: CpuPlayer = null
## Hold to play (issue #541): where each held finger plays, when the setting
## moves it (index -> pad position), and its own last real position.
var _assisted := {}
var _assist_real := {}
var _assist_time := 0.0
const ASSIST := Color("9b5de5")   # drawn like the mouse helper's fingers
var _hold_banner_due := false
## Set by a landscape screen (issue #552): the stage sits beside the scene,
## not under it, so the box takes the stage's whole height.
var beside := false:
	set(value):
		if beside != value:
			beside = value
			_layout()
			queue_redraw()     # say so once the intro card is gone
var _mouse_at := Vector2(-1.0, -1.0)   # the mouse on the pad: the CPU takes the second finger farther from it


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("fight_stage")
	add_to_group(Styles.WEARS)
	_sounds = Blip.build_all()
	for i in 4:
		var player := AudioStreamPlayer.new()
		player.volume_db = BLIP_DB
		player.bus = Sound.bus(Sound.SFX_BUS)
		add_child(player)
		_players.append(player)
	_groove = AudioStreamPlayer.new()
	_groove.volume_db = GROOVE_DB
	_groove.bus = Sound.bus(Sound.SFX_BUS)
	add_child(_groove)
	_view = Control.new()
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.draw.connect(_draw_box)
	add_child(_view)
	_apply_look()
	_overlay = Control.new()
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	# The intro card's preview: the mode played by the CPU (issue #333).
	_preview = ModePreview.new()
	_preview.visible = false
	add_child(_preview)
	# Pausing a fight by touch or with the mouse (#1064): a controller and the
	# keyboard have Menu and P. Settings opens, with How to play on it.
	_pause = Button.new()
	_pause.flat = true
	_pause.focus_mode = Control.FOCUS_NONE
	_pause.set_meta("no_pad_focus", true)
	_pause.tooltip_text = tr("Pause")
	_pause.accessibility_name = tr("Pause")
	_pause.size = Vector2(PAUSE_SIZE, PAUSE_SIZE)
	_pause.visible = false
	_pause.pressed.connect(func() -> void: if _pad() != null: _pad().open_settings())
	_pause.draw.connect(_draw_pause)
	add_child(_pause)
	resized.connect(_layout)
	_layout()


## Starts `new_mode`. With an intro ({"title", "body", "footer"}) the card
## shows first; play starts at the first touch on the box (or press, on a
## controller: _pad_card()), or by itself after
## INTRO_TIME (a yellow border runs down round the card to show when). With
## "hold" (seconds; FIRST_HOLD the first time, see first_time_hold()), touches
## don't start it until the hold is over, and it doesn't start by itself
## before the lesson on it has played through once (#1064). Without an intro,
## play continues straight away.
func play(new_mode: FightMode, intro := {}) -> void:
	_cpu = null
	_set_mode(new_mode)
	_warn_left = 0.0
	_flash_left = 0.0
	_intro = intro
	_intro_left = INTRO_TIME if not intro.is_empty() else 0.0
	_hold = clampf(float(intro.get("hold", 0.0)), 0.0, INTRO_TIME)
	_hold_left = _hold
	_intro_time = INTRO_TIME
	_card_ready = false
	# No help text on the card (issue #333): the preview shows the mode (one
	# moving thing, #368); the hint stays as the card's description for screen
	# readers.
	accessibility_name = str(intro.get("title", ""))
	accessibility_description = str(intro.get("body", ""))
	if not intro.is_empty():
		_layout()
		_preview.show_mode(new_mode, _side)
	if not intro.is_empty():
		_banner_left = 0.0


## No fish on the line (issue #467: Sinoi waits for a bite, and the Time
## Keeper runs): the box stays empty until play().
func clear() -> void:
	if mode != null:
		_release_pad_touches(false)
	_groove.stop()
	mode = null
	_cpu = null
	_intro = {}
	_intro_left = 0.0
	_hold_left = 0.0
	_warn_left = 0.0
	_flash_left = 0.0
	meter = []
	time_left = -1.0
	if _preview != null:
		_preview.visible = false
	queue_redraw()
	if _view != null:
		_view.queue_redraw()
	if _overlay != null:
		_overlay.queue_redraw()


## Sinoi's hands shake while he craves Steen (issue #435; Deovandski,
## 2026-12-12: "Go for it. Seems interesting."): `shake` pixels, in bursts
## (Steen.tremor()). Only the picture jumps; touches are read against where the
## box really is, so it plays like a shaky hand. Off with Reduce flashing and
## motion. Set by the trip and the road (Steen.shake()).
var shake := 0:
	set(value):
		shake = maxi(value, 0)
		_tremor_wait = -1.0
var _tremor_wait := -1.0    # seconds to the next burst (-1: roll it)
var _tremor_left := 0.0     # seconds left in this burst
var _tremor_step := 0.0     # seconds to the next jump
var _tremor_at := Vector2.ZERO


## The picture's jump right now (Vector2.ZERO when steady).
func tremor_offset() -> Vector2:
	return _shown_shake


## The box's shake as drawn: the craving's (above) and a fish's Tremor (#741).
var _shown_shake := Vector2.ZERO


## Fog over the box (#741): the Gufajira's Sea Steam can't be caught, so its
## fog goes on foggy weather (Deovandski, 2026-12-18): the edges dim in any
## fight while the weather is Fog. Set by the trip. Off with Generous timing.
var fog := false


func _tremor(delta: float) -> void:
	if shake <= 0 or AccessSettings.calm or mode == null or demo:
		_tremor_at = Vector2.ZERO
	else:
		var t := Steen.tremor()
		var every: Array = t.get("every", [3.0, 6.0])
		if _tremor_wait < 0.0:
			_tremor_wait = randf_range(float(every[0]), float(every[1]))
		if _tremor_left > 0.0:
			_tremor_left -= delta
			_tremor_step -= delta
			if _tremor_left <= 0.0:
				_tremor_at = Vector2.ZERO
				_tremor_wait = randf_range(float(every[0]), float(every[1]))
			elif _tremor_step <= 0.0:
				_tremor_step = float(t.get("step", 0.06))
				_tremor_at = Vector2(randi_range(-shake, shake), randi_range(-shake, shake))
		else:
			_tremor_wait -= delta
			if _tremor_wait <= 0.0:
				_tremor_left = float(t.get("lasts", 0.6))
				_tremor_step = 0.0
	var total := _tremor_at
	if mode != null and mode.fish_skill != null and not demo:
		total += mode.fish_skill.offset()
	if total != _shown_shake and _view != null:
		_shown_shake = total
		_view.position = box_rect().position + total


## The box's own view (issue #674): what's added here is clipped to the box
## and drawn through its look (with `use_parent_material`), like the
## BiteWatch while Sinoi waits for a bite.
func box_view() -> Control:
	return _view


## A fish's fight moves on to its next section: the box pulses while `title`
## (the next mode's name, and anything else worth saying) shows, then flashes
## yellow as `new_mode` starts. Nothing is judged during the pulse.
func switch_to(new_mode: FightMode, title: String) -> void:
	_set_mode(new_mode)
	_intro = {}
	_intro_left = 0.0
	_warn_left = WARN_TIME
	_flash_left = 0.0
	# Show the player how this section is played, at every section (issue
	# #255: players kept playing under the box in Beat Notes, which has no
	# gap): the touch helper for its kind, not words (issue #333).
	_banner = title
	_banner_kind = FightCatalog.kind(new_mode.id)
	_banner_left = WARN_TIME


## True while a section transition holds play.
func switching() -> bool:
	return _warn_left > 0.0


## True while the mode's intro card waits for the first touch.
func intro_showing() -> bool:
	return _intro_left > 0.0


## True while a first-time card holds (touches don't start the fight).
func holding() -> bool:
	return _intro_left > 0.0 and _hold_left > 0.0


## The first time, the fight doesn't start by itself before the lesson has
## played through once (issue #1064; Deovandski, 2026-12-24: "never start by
## itself before the lesson has played once"). Once the lesson knows how long
## it takes, the wait grows to that; a slow phone gets the rest here.
func _wait_for_lesson() -> void:
	if _hold <= 0.0 or _preview.taught():
		return
	if _preview.lesson != null and _preview.lesson.ready():
		var want := _intro_time - _intro_left + _preview.lesson.left() / maxf(AccessSettings.game_speed, 0.1)
		if want > _intro_time + 0.05:
			_intro_left += want - _intro_time
			_intro_time = want
	_intro_left = maxf(_intro_left, 0.05)


## How long the card for `key` (a mode id, or "land:<id>") should hold: the
## first time, FIRST_HOLD, and the save remembers it was seen ("seen_modes";
## a game over keeps it); after that, 0.
static func first_time_hold(save: Dictionary, key: String) -> float:
	var seen: Array = save.get("seen_modes", [])
	if seen.has(key):
		return 0.0
	seen.append(key)
	save["seen_modes"] = seen
	return FIRST_HOLD


## How far the intro card's wait has gone, 0..1 (1: the fight starts).
func intro_progress() -> float:
	return clampf(1.0 - _intro_left / _intro_time, 0.0, 1.0)


## The top of the meter, in this control's coordinates: the scene above the
## box (scripts/scene/fishing_scene.gd) ends just above it.
func meter_top() -> float:
	return box_rect().position.y - MIDDLE + 3.0


## Where the fishing line enters the box (the middle of its top edge).
func line_target() -> Vector2:
	var box := box_rect()
	if beside:   # the box beside the scene (issue #552): in at its near side
		return Vector2(box.position.x, box.get_center().y)
	return Vector2(box.get_center().x, box.position.y)


const SEASON_SHADER := "res://shaders/season_box.gdshader"
const STYLE_SHADER := "res://shaders/box_style.gdshader"
## The season shader (and since #576 the look's) are the game's only custom shaders. Under one, each kind of
## drawing (rectangles, lines, circles, polygons, text, pictures) is compiled
## the first time it's used, and mid-fight that froze a frame and the notes
## jumped (issue #447). So the first time a mini-game shows in a session, one
## of each kind is drawn outside the box (its clipping hides them) for
## WARM_UP_MS, while the card is up: long enough for the compiled versions to
## take over before play.
const WARM_UP_MS := 1500
static var _warm_since := -1   # when the warm-up started (msec), -1 not yet
## The box's water (behind every mode); the season shader recolours it.
const BOX_WATER := Color("16324a")


## How far a look's screen leans to a land engine's ground (#733).
const LAND_LEAN := 0.55


## The box's colour behind the mode: the water, or a land engine's own
## ground (#733: land games stop looking like fishing).
func box_colour() -> Color:
	var ground := FightCatalog.ground(mode.id) if mode != null else Color(0, 0, 0, 0)
	return ground if ground.a > 0.0 else BOX_WATER


## A land game's wide frame (#733, Dev Mode › Games › Wide frame): a patch of
## ground round the meter and the box, past the box on both sides, instead of
## the tailor's frame. Set by LandGameRun.
var land_frame := false:
	set(value):
		land_frame = value
		queue_redraw()
		if _overlay != null:
			_overlay.queue_redraw()


## Where the wide frame goes: from above the meter to just under the box,
## up to 24 px past the box on each side (less where the screen ends).
func land_frame_rect() -> Rect2:
	var box := box_rect()
	var side := clampf(box.position.x - 3.0, 0.0, 24.0)
	var top := box.position.y - MIDDLE - 2.0
	return Rect2(Vector2(box.position.x - side, top), Vector2(box.size.x + side * 2.0, box.end.y + 6.0 - top))


## The look in use: this stage's own, else the player's.
func look_id() -> String:
	return look if look != "" else Styles.look()


## A look or a frame picked in the Wardrobe, seen at once.
func restyle() -> void:
	_apply_look()
	if _overlay != null:
		_overlay.queue_redraw()


## Dresses the box in its look (issue #576): the look's shader, or for the
## full-colour look ("Old as Gabiro") the season's colours (#173). A mode that
## draws a look itself (River Run's LCD) gets none. The intro card's preview
## gets the same.
func _apply_look() -> void:
	if _view == null:
		return
	var id := look_id()
	if AccessSettings.high_contrast:
		# High contrast (#610) over any look: the games draw plainly, and the
		# box turns grey with the colour that counts in white.
		if mode != null:
			mode.look = ""
			mode.screen_tint = Color(0, 0, 0, 0)
		_view.material = _contrast_material()
		if _preview != null:
			_preview.set_look(_view.material, "")
		return
	if mode != null:
		mode.look = id
		mode.screen_tint = Color(_season_tint(), _season_tint().a * float(Styles.look_settings(id).get("season_tint", 0.0)))
	var m: Material = null
	if mode != null and mode.own_look(id):
		m = null
	elif Styles.look_settings(id).is_empty():
		m = _season_material()
	else:
		m = _style_material(Styles.look_settings(id))
	_view.material = m
	if _preview != null:
		_preview.set_look(m, id)


## High contrast (#610): a glowing screen in greys, dark behind; the colour
## that counts now (FightMode.contrast_match()) white, the other signal
## colours mid grey, white text light grey.
func _contrast_material() -> ShaderMaterial:
	var m := _style_material({"screen": "glow", "backdrop": "0b0b0b", "ink": "8a8a8a"})
	_contrast_match = Color(0, 0, 0, 0)
	_update_contrast(m)
	return m


var _contrast_match := Color(0, 0, 0, 0)


func _update_contrast(m: ShaderMaterial) -> void:
	var match_col: Color = mode.contrast_match() if mode != null else FightMode.GREEN
	if match_col == _contrast_match:
		return
	_contrast_match = match_col
	var inks := []
	for c in SIGNALS:
		if c == match_col:
			inks.append(Color.WHITE)
		elif c == FightMode.WHITE:
			inks.append(Color("b4b4b4"))
		else:
			inks.append(Color("5c5c5c"))
	m.set_shader_parameter("keep_to", PackedColorArray(inks))


## The signal colours, in the order a look's "signals" lists their inks.
const SIGNALS := [FightMode.GOLD, FightMode.GREEN, FightMode.RED, FightMode.CYAN, FightMode.WHITE]


func _style_material(settings: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(STYLE_SHADER)
	m.set_shader_parameter("glow", str(settings.get("screen", "lcd")) == "glow")
	var tint := _season_tint()
	var backdrop := Color(str(settings.get("backdrop", "a3b49b")))
	backdrop = backdrop.lerp(Color(tint, 1.0), tint.a * float(settings.get("season_tint", 0.0)))
	# A land engine's screen leans to its ground (#733): its pale "ground_lcd"
	# on an LCD, the ground itself on a glowing screen. Not in high contrast.
	var ground := FightCatalog.ground(mode.id) if mode != null else Color(0, 0, 0, 0)
	if ground.a > 0.0 and not AccessSettings.high_contrast:
		var pale := FightCatalog.ground_lcd(mode.id)
		backdrop = backdrop.lerp(pale if backdrop.get_luminance() > 0.4 and pale.a > 0.0 else ground, LAND_LEAN)
	m.set_shader_parameter("backdrop", backdrop)
	m.set_shader_parameter("ink", Color(str(settings.get("ink", "232b23"))))
	m.set_shader_parameter("water", box_colour())   # the screen: the water, or a land engine's ground
	var to: Array = settings.get("signals", [])
	var inks := []
	for i in SIGNALS.size():
		inks.append(Color(str(to[i])) if i < to.size() else Color(str(settings.get("ink", "232b23"))))
	m.set_shader_parameter("keep", PackedColorArray(SIGNALS))
	m.set_shader_parameter("keep_to", PackedColorArray(inks))
	m.set_shader_parameter("keep_count", SIGNALS.size())
	m.set_shader_parameter("grid", float(settings.get("grid", 0.0)))
	m.set_shader_parameter("scanlines", float(settings.get("scanlines", 0.0)))
	m.set_shader_parameter("px", _screen_scale())
	return m


## How many window pixels one game pixel takes, for the look's dot matrix.
func _screen_scale() -> float:
	if not is_inside_tree():
		return 1.0
	return maxf(1.0, roundf(get_viewport().get_screen_transform().get_scale().x))


## The season's tint (its colour, with alpha 1), or clear with no season: the
## LCD leans its screen to it (Deovandski, #576: "yes" to the LCD taking a
## season tint).
func _season_tint() -> Color:
	var look := FightCatalog.season_look(season)
	return Color(str(look.tint)) if look.has("tint") else Color(0, 0, 0, 0)


## The season's colours on the box, or none.
func _season_material() -> ShaderMaterial:
	var look := FightCatalog.season_look(season)
	if look.is_empty():
		return null
	var m := ShaderMaterial.new()
	m.shader = load(SEASON_SHADER)
	m.set_shader_parameter("water_from", box_colour())
	# A land engine's ground stays the ground in every season (#733).
	var water := box_colour() if box_colour() != BOX_WATER else Color(str(look.get("water", BOX_WATER.to_html(false))))
	m.set_shader_parameter("water_to", water)
	m.set_shader_parameter("green_to", Color(str(look.get("green_to", "63c74d"))))
	m.set_shader_parameter("green_amount", float(look.get("green_amount", 0.0)))
	m.set_shader_parameter("saturation", float(look.get("saturation", 1.0)))
	m.set_shader_parameter("tint", Color(str(look.get("tint", "ffffff"))))
	m.set_shader_parameter("tint_amount", float(look.get("tint_amount", 0.0)))
	# The signal colours stay the same all year.
	var keep := [FightMode.GOLD, FightMode.GREEN, FightMode.RED, FightMode.CYAN, FightMode.WHITE]
	m.set_shader_parameter("keep", PackedColorArray(keep))
	m.set_shader_parameter("keep_count", keep.size())
	return m


## A touch that missed the place where the finger goes (issue #255): under
## the box in a mode played right on it (Beat Notes, Reel Spin), says so,
## at most every few seconds.
func _nudge_wrong_spot(at: Vector2) -> void:
	if _gap > 0.0 or _intro_left > 0.0 or Time.get_ticks_msec() - _wrong_spot_at < 3000:
		return
	var box := box_rect()
	var band := Rect2(Vector2(box.position.x, box.end.y), Vector2(box.size.x, FightCatalog.box_gap() + 8.0))
	if band.has_point(at):
		_wrong_spot_at = Time.get_ticks_msec()
		# The touch helper alone: the finger goes right on the box (issue #333).
		show_banner("", FightCatalog.kind(mode.id))


func pad_side() -> float:
	return _side


## Shows `text` over the box for a moment; with a `kind`, its touch helper
## beside it (or alone, with no text).
func show_banner(text: String, kind := "") -> void:
	_banner = text
	_banner_kind = kind
	_banner_left = BANNER_TIME


func play_sound(sound: String) -> void:
	var access := get_node_or_null("/root/Access")
	if access != null and not demo:
		access.caption(sound)   # Sound cues on screen (#610)
	if not Sound.sounds_on() or _sound(sound) == null:
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = _sound(sound)
	player.volume_db = BEAT_DB if player.stream is AudioStreamOggVorbis else BLIP_DB
	player.play()


## A sound by name: made in code (Blip), else a sound effect's file.
func _sound(sound: String) -> AudioStream:
	if not _sounds.has(sound):
		_sounds[sound] = Sound.effect(sound)
	return _sounds[sound]


## A bar of the mode's backing beat (#1063), from `at` fight seconds in, at the
## speed the fight runs, so the beat and the circles stay together.
func _play_groove(sound: String, at: float) -> void:
	var stream := _sound(sound)
	if stream == null or not Sound.sounds_on():
		return
	_groove.stream = stream
	_groove.pitch_scale = speed() / FightCatalog.speed()
	_groove.play(at / FightCatalog.speed())


func sensor_available() -> bool:
	return _sensor.available()


## How far above the finger a touch counts for the current mode, in pixels.
func gap() -> float:
	return _gap


## Seconds a failed section cost (#596), taken once: the trip spends them.
func take_lost_seconds() -> float:
	if mode == null:
		return 0.0
	var out := mode.lost_seconds
	mode.lost_seconds = 0.0
	return out


## The finger gap is for fingers only (#592; Deovandski: "The finger gap
## mechanic is only needed on touch"): a mouse points and a controller's
## cursor sits right where they play, so the gap is 0 for them and the band
## under the box isn't drawn. Changed only while nothing is pressed, so a
## finger never jumps.
func on_touch() -> bool:
	var pad := _pad()
	return pad == null or pad.kind == "touch"


func _refresh_gap() -> void:
	var want := FightCatalog.gap(mode.id) if on_touch() else 0.0
	if want != _gap and _touches.is_empty():
		_gap = want
		_overlay.queue_redraw()


## How fast the fight runs (1.0 normal).
## The box's speed: the fight box's own, times the player's Game speed
## (#610, Settings › Accessibility).
func speed() -> float:
	return FightCatalog.speed() * (1.0 if demo else AccessSettings.game_speed)


func _set_mode(new_mode: FightMode) -> void:
	if mode != null:
		_release_pad_touches(false)
	mode = new_mode
	_strip_fingers.clear()
	if mode.strip_part() != _strip or mode.strip_part() > 0.0:
		_layout()
	_groove.stop()
	_eased = -1.0
	_buttons_held.clear()
	mode.side = _side
	_apply_look()
	_gap = FightCatalog.gap(mode.id) if on_touch() else 0.0
	_helper = null
	_cursor.clear()
	_assisted.clear()
	_assist_real.clear()
	_hold_banner_due = not demo and HoldToPlay.kind_for(mode.id) != ""


# --- Layout ---------------------------------------------------------------------

func _layout() -> void:
	# The box keeps the size the two-box layout had, so the modes' tuning in
	# pixels still feels the same. Beside the scene (a landscape screen, #552)
	# it takes the stage's whole height instead of half of it.
	# A game with a strip of its own leaves it room: beside the box there, and
	# a deck under it on an upright screen, which takes the finger band's place.
	var wide := size.x - 16.0
	_strip = mode.strip_part() if mode != null else 0.0
	_strip_left = _strip > 0.0 and mode.strip_left()
	_deck = clampf(roundf(size.y * DECK_PART), DECK_LEAST, DECK_MOST) if _strip > 0.0 and not beside else 0.0
	if beside:
		_side = floorf(minf(mode.strip_fit(wide) if _strip > 0.0 else wide, size.y - MIDDLE - FightCatalog.box_gap() - 8.0))
	else:
		_side = floorf(minf(wide, (size.y - MIDDLE - 2.0 - maxf(_deck - FightCatalog.box_gap() - 6.0, 0.0)) / 2.0))
	if mode != null:
		mode.side = _side
		mode.strip_deck = Rect2(6.0 - box_rect().position.x, _side + FightMode.STRIP_GAP, size.x - 12.0, _deck) if _deck > 0.0 else Rect2()
	_view.position = box_rect().position + _shown_shake
	_view.size = box_rect().size
	if _view.material is ShaderMaterial and (_view.material as ShaderMaterial).shader != null and (_view.material as ShaderMaterial).shader.resource_path == STYLE_SHADER:
		(_view.material as ShaderMaterial).set_shader_parameter("px", _screen_scale())   # the look's dot matrix (#576)
	if _pause != null:
		var box := box_rect()
		_pause.position = Vector2(box.end.x - PAUSE_SIZE + 3.0 if is_layout_rtl() else box.position.x - 3.0, box.position.y - PAUSE_SIZE)
	if _preview != null:
		var spot: Rect2 = _card_layout().preview
		_preview.position = spot.position
		_preview.size = spot.size


## The box: low on the screen (closer to the thumb), with the meter above it
## and the finger band under it.
func box_rect() -> Rect2:
	var y := maxf(MIDDLE, size.y - _side - (_deck + FightMode.STRIP_GAP + 2.0 if _deck > 0.0 else FightCatalog.box_gap() + 6.0))
	var strip := FightMode.STRIP_GAP + mode.strip_wide(_side) if _strip > 0.0 and _deck <= 0.0 else 0.0
	return Rect2(Vector2(floorf((size.x - _side - strip) / 2.0 + (strip if _strip_left else 0.0)), floorf(y)), Vector2(_side, _side))


## The game's strip (FightMode.strip_part()), on this control: beside the box,
## with the band under it too for a thumb, or the deck under it.
func strip_rect() -> Rect2:
	if mode == null or _strip <= 0.0:
		return Rect2()
	mode.strip_more = FightCatalog.box_gap() if on_touch() else 0.0
	return Rect2(box_rect().position + mode.strip_rect().position, mode.strip_rect().size)


## The room a box of `side` needs beside it for the game's strip, if it has one.
func strip_room(side: float) -> float:
	return FightMode.STRIP_GAP + mode.strip_wide(side) if mode != null and mode.strip_part() > 0.0 else 0.0


## Whether a finger going down at `at` (this control's space) is the strip's.
func _strip_takes(at: Vector2) -> bool:
	return _strip > 0.0 and mode.strip_takes(at - box_rect().position, _pad_touches.size() - _strip_fingers.size())


## Whether a finger at `at` may play: on the box (or its band), or on the strip,
## which a thumb may miss a little on its outer side.
func _plays_at(at: Vector2, slack := 0.0) -> bool:
	return _touch_zone().grow(slack).has_point(at) or _strip > 0.0 and strip_rect().grow_individual(0.0, slack, 8.0, slack).has_point(at) \
		or _strip_left and strip_rect().grow_individual(8.0, slack, 0.0, slack).has_point(at)


## Where a finger has to be to play: the box moved down by the gap. A game
## played on arrow buttons (FightMode.dpad(), #588) takes the band under the
## box too, where its buttons are.
func _touch_zone() -> Rect2:
	var box := box_rect()
	var below := FightCatalog.box_gap() if mode != null and mode.uses_band() else _gap
	return Rect2(box.position, box.size + Vector2(0.0, below))


# --- Play -----------------------------------------------------------------------

func _process(delta: float) -> void:
	if mode == null:
		# Waiting for a bite (issue #467): an empty box, a banner still fading.
		if _banner_left > 0.0:
			_banner_left -= delta
			queue_redraw()
			_overlay.queue_redraw()
		return
	_refresh_gap()
	if _strip > 0.0 and mode.strip_left() != _strip_left:
		_layout()   # another hand on it, or a setting changed in the paused menu
	if _strip > 0.0 and not demo and _pad() != null:   # behind the card too it shows what turns it
		mode.on_buttons = _pad().uses_buttons()
		mode.on_mouse = _pad().uses_mouse()
	_tremor(delta)
	if AccessSettings.high_contrast and _view.material is ShaderMaterial:
		_update_contrast(_view.material)   # the colour that counts can change (#610)
	# Every frame, so the clock keeps learning the phone's normal frame.
	var game_delta := _clock.step(delta) * speed()
	_preview.visible = _intro_left > 0.0
	if held:
		_banner_left -= delta
		queue_redraw()
		_view.queue_redraw()
		_overlay.queue_redraw()
		return
	if mode.uses_motion():
		# Hold to play's rub stands in for shaking while a finger is down.
		if hold_kind() == "rub" and not _pad_touches.is_empty():
			mode.motion(Vector3.ZERO, false)
		else:
			mode.motion(_sensor.read(), _sensor.available())
	if _intro_left > 0.0:
		_intro_left -= delta
		_wait_for_lesson()
		_hold_left = maxf(_hold_left - delta, 0.0)
		_pad_card()
	elif _warn_left > 0.0:
		_warn_left -= delta
		if _warn_left <= 0.0:
			_flash_left = FLASH_TIME
			play_sound("tock")
	else:
		_flash_left -= delta
		if _hold_banner_due:
			_hold_banner_due = false
			show_banner(tr("Hold to play: keep a finger down"))
		if not demo:
			_pad_fingers(delta)
		var fingers := {}
		for i in _pad_touches:
			if _touches.has(i):
				fingers[i] = _finger_at(i)
		if demo:
			fingers = _demo_input(game_delta)
		elif helper_on():
			fingers.merge(_helper_input(game_delta))
		if not demo:
			fingers = _hold_to_play(fingers, game_delta)
		_keep_trails(fingers)
		var playing := mode
		# The fight's own clock runs at the box's speed and never jumps more
		# than FightClock lets one frame move it; the session's times (ticked)
		# stay in real seconds, so a freeze never gives extra time.
		var frozen := not demo and playing.fish_skill != null and playing.fish_skill.freezes()   # a Ptaina's stun
		var amount := 0.0 if frozen else playing.step(game_delta, fingers)
		amount += _step_skill(playing, game_delta, fingers)
		ticked.emit(delta, playing.take_judgement())
		_report(amount)
		for sound in playing.sounds:
			play_sound(sound)
		playing.sounds.clear()
		if playing.groove != "":
			_play_groove(playing.groove, playing.groove_at)
			playing.groove = ""
	_banner_left -= delta
	queue_redraw()
	_view.queue_redraw()
	_overlay.queue_redraw()


## A fish's lore skill over the game (#741): stepped with it, its first
## burst names it in a banner; returns the meter change (Heat Bloom's boil).
func _step_skill(playing: FightMode, delta: float, fingers: Dictionary) -> float:
	var skill := playing.fish_skill
	if skill == null or demo:
		return 0.0
	var change := skill.step(delta, playing.difficulty, fingers, playing.side)
	if not skill.announced and skill.burst > 0.0:
		skill.announced = true
		show_banner(tr(skill.title()))
	return change


## One frame of the Demo: the CPU player's touches go to the mode, and the
## fingers it holds are returned for step(). A new mode (a fish's next
## section) or a new skill gets a fresh player.
func _demo_input(delta: float) -> Dictionary:
	if _cpu == null or _cpu.mode != mode or _cpu.skill != demo_skill:
		_cpu = CpuPlayer.new(mode, demo_skill, Time.get_ticks_msec())
		_demo_hands = DemoHands.new()
	_report(_cpu.play(delta))
	_demo_hands.tick(delta, _cpu)
	return _cpu.fingers


## The Demo's picture is the one the player in front of it would see, a
## controller's buttons and all, though the CPU plays with fingers: the mode
## is told so only while it's drawn (`on`), as in ModePreview.
func _show_as_player(on: bool) -> void:
	if not demo or mode == null:
		return
	var dev := LessonHands.device()
	mode.on_buttons = on and LessonHands.on_buttons(dev)
	mode.on_mouse = on and dev == "mouse"


## A banner line at `size`, made smaller one size at a time (never below 6)
## until it fits `room`, then split between words: [size, [lines]].
static func _fit_banner_line(line: String, size: int, room: float) -> Array:
	var font := ThemeDB.fallback_font
	while size > 6 and font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	if font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= room or not line.contains(" "):
		return [size, [line]]
	var out: Array = []
	var now := ""
	for word in line.split(" "):
		var next := word if now == "" else now + " " + word
		if now != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
			out.append(now)
			now = word
		else:
			now = next
	out.append(now)
	return [size, out]


## True while a fight is on screen and the player (not the Demo) plays it:
## the sticks and buttons are its fingers then, not the menus' (#520). A game
## that's over but still in the box (`held`) isn't being played: the buttons
## are the card's or the backpack's over it (issue #1056).
func playing_now() -> bool:
	return mode != null and not held and not demo and is_visible_in_tree()


# --- Controllers and the mouse (issue #520) ----------------------------------------

func _pad() -> Node:
	return get_node_or_null("/root/PadInput")


## A controller (or the keys) starts the fight from its card, as a touch does:
## A, a finger's button or one of the game's own, pressed afresh. One still
## held from the screen before (the A that hooked the fish), or pressed while
## a first-time card holds, has to be let go first. The sticks don't count: a
## resting thumb would start it.
func _pad_card() -> void:
	var pad := _pad()
	if pad == null or not pad.uses_buttons() or pad.in_menu():
		_card_ready = false
		return
	var down: bool = pad.finger_down(1) or pad.finger_down(2) or Input.is_action_pressed("ui_accept")
	for b: int in PadInput.FACE if mode.face_buttons() else mode.pad_buttons():
		down = down or pad.button_down(b)
	if not down:
		_card_ready = true
	elif holding():
		_card_ready = false
	elif _card_ready:
		_intro_left = 0.0


## The strip's second stick, or its keys. A mouse has only the keys.
func _pad_second(pad: Node) -> void:
	if mode.strip_part() <= 0.0:
		return
	var keys: Vector2 = pad.second_keys()
	var by_stick: Vector2 = pad.stick(pad.reel_stick(), false) if pad.uses_buttons() else Vector2.ZERO
	mode.pad_triggers(pad.triggers() if pad.uses_buttons() else Vector2.ZERO)
	mode.pad_second(keys if keys != Vector2.ZERO else by_stick, keys != Vector2.ZERO, pad.finger_down(2))


## One frame of the controller's virtual fingers: move each cursor by its
## stick, and press, drag or lift it with its button. A one-finger game
## takes either stick and any finger button.
func _pad_fingers(delta: float) -> void:
	var pad := _pad()
	if pad == null:
		return
	var count := mini(mode.max_fingers(), 2)
	mode.on_buttons = pad.uses_buttons()
	mode.on_mouse = pad.uses_mouse()
	_pad_easier(pad.uses_buttons())
	if not pad.uses_buttons() or pad.in_menu():
		# Back to touch or the mouse, or the screen's menus open over the fight
		# (#558): lift whatever the pad held, hide the cursors.
		for n in _cursor_down.keys():
			_press(PAD_FINGER + n - 1, _cursor_stage(n), false)
		_cursor_down.clear()
		_cursor.clear()
		_release_buttons()
		if mode.on_mouse and not pad.in_menu():
			_pad_second(pad)   # W and S work beside the mouse or the trackpad too
		return
	_pad_second(pad)
	if not mode.pad_buttons().is_empty() or mode.pad_stick_only():
		_pad_buttons(pad)
		return
	if fixed_spot_game():
		_pad_fixed(pad)
		return
	if not mode.pad_sides().is_empty():
		_pad_sides(pad)
		return
	if mode.face_buttons():
		_pad_face(pad)
		return
	if mode.pad_direct():
		_pad_dpad(pad)
		return
	var no_hold := PadPlay.no_hold(mode.id) and _intro_left <= 0.0 and not switching()
	for n in range(1, count + 1):
		var move: Vector2 = pad.stick(n)
		var down: bool = pad.finger_down(n)
		if count == 1:
			var other: Vector2 = pad.stick(2)
			if other.length() > move.length():
				move = other
			down = down or pad.finger_down(2)
		if not _cursor.has(n):
			_cursor[n] = _cursor_home(n, count)
		var at: Vector2 = _cursor[n] + move * (_side / CURSOR_TIME) * PadPlay.cursor_speed(mode.id) * delta
		_cursor[n] = Vector2(clampf(at.x, 1.0, _side - 1.0), clampf(at.y, 1.0, _side - 1.0))
		down = down or no_hold
		if pad.aim_assist:
			_cursor[n] = PadPlay.assist(mode, _cursor[n], n - 1, count, _side, delta, move)
		var index := PAD_FINGER + n - 1
		if down and not _cursor_down.has(n):
			_cursor_down[n] = true
			_press(index, _cursor_stage(n), true)
		elif down:
			_drag(index, _cursor_stage(n))
		elif _cursor_down.has(n):
			_cursor_down.erase(n)
			_press(index, _cursor_stage(n), false)


## A game a stick plays straight (#588, #590): the controller's stick or
## d-pad (the arrow keys too) holds a finger where the game says it points
## (FightMode.pad_spot(): an arrow, a spot on Reel Spin's crank); let go and
## the finger lifts. No cursor.
func _pad_dpad(pad: Node) -> void:
	var move: Vector2 = pad.stick(1)
	var other: Vector2 = pad.stick(2)
	if other.length() > move.length():
		move = other
	var index := PAD_FINGER
	var spot := Vector2.INF
	if move.length() > 0.3:
		var at := mode.pad_spot(move, FightCatalog.box_gap())
		if at != Vector2.INF:
			spot = box_rect().position + at
	if spot != Vector2.INF and not _cursor_down.has(1):
		_cursor_down[1] = true
		_press(index, spot, true)
	elif spot != Vector2.INF:
		_drag(index, spot)
	elif _cursor_down.has(1):
		_cursor_down.erase(1)
		_press(index, _touches.get(index, box_rect().get_center()), false)


## Notes on the face buttons (Beat Notes, #590, like Project Diva): pressing
## a face button (A, B, X, Y; K, L, J, I on keys) presses a finger on the
## note the game gives that button (FightMode.face_spot()); held, the finger
## rides wherever the game says (a drag note's ball); let go and it lifts.
func _pad_face(pad: Node) -> void:
	for b: int in PadInput.FACE:
		var index := PAD_FINGER + 10 + b
		var down: bool = pad.face_down(b)
		var key := 10 + b
		if down:
			var at := mode.face_spot(b, index)
			var spot := box_rect().position + at if at != Vector2.INF else Vector2.INF
			if not _cursor_down.has(key):
				_cursor_down[key] = true
				if spot != Vector2.INF:
					_press(index, spot, true)
			elif spot != Vector2.INF and _touches.has(index):
				_drag(index, spot)
		elif _cursor_down.has(key):
			_cursor_down.erase(key)
			if _touches.has(index):
				_press(index, _touches[index], false)


## A game played at one spot (#600; Deovandski, of Scale Colours, Spinning
## Snag, Harpoon Swing and Cast Length: "Disable the ability to move the input
## around since the player is fixed to a spot on mouse and controller"): every
## Timing game (tap or hold anywhere) that has no buttons of its own. On a
## controller A (or any finger button) presses at FightMode.fixed_spot(), the
## box's middle if it gives none, and there's no cursor; a mouse's click lands
## there too, wherever the pointer is.
func fixed_spot_game() -> bool:
	return mode != null and FightCatalog.kind(mode.id) == "timing" and mode.pad_buttons().is_empty() and not mode.pad_stick_only()


## The fixed spot in the box.
func fixed_spot_in_box() -> Vector2:
	var at := mode.fixed_spot()
	return at if at != Vector2.INF else Vector2(_side, _side) / 2.0


## The fixed spot, on the stage (where a finger would press it).
func fixed_spot() -> Vector2:
	return box_rect().position + fixed_spot_in_box() + Vector2(0.0, _gap)


func _pad_fixed(pad: Node) -> void:
	_cursor.clear()
	var down: bool = pad.finger_down(1) or pad.finger_down(2)
	var index := PAD_FINGER
	if down and not _cursor_down.has(1):
		_cursor_down[1] = true
		_press(index, fixed_spot(), true)
	elif down:
		_drag(index, fixed_spot())
	elif _cursor_down.has(1):
		_cursor_down.erase(1)
		_press(index, fixed_spot(), false)


## A game with a left and a right side (FightMode.pad_sides(), #1059): each
## finger's button presses its side, and there's no cursor to move off it.
func _pad_sides(pad: Node) -> void:
	_cursor.clear()
	var sides := mode.pad_sides()
	for n: int in sides:
		var index := PAD_FINGER + n - 1
		var spot: Vector2 = box_rect().position + (sides[n] as Vector2) + Vector2(0.0, _gap)
		var down: bool = pad.side_down(n)
		if down and not _cursor_down.has(n):
			_cursor_down[n] = true
			_press(index, spot, true)
		elif not down and _cursor_down.has(n):
			_cursor_down.erase(n)
			_press(index, spot, false)


## The right mouse button's finger (#604), apart from the touches and the pad's.
const MOUSE_RIGHT := 90


## A mouse click in a fixed-spot game lands on the spot (#600), and a left
## click in a game with mouse spots on its spot (#604).
func _fixed_mouse(index: int, at: Vector2) -> Vector2:
	if index >= PAD_FINGER or index == MOUSE_RIGHT:
		return at
	var pad := _pad()
	if pad == null or not pad.uses_mouse():
		return at
	var spots := mode.mouse_spots() if mode != null else {}
	if spots.has(MOUSE_BUTTON_LEFT):
		return box_rect().position + (spots[MOUSE_BUTTON_LEFT] as Vector2) + Vector2(0.0, _gap)
	if not fixed_spot_game():
		return at
	return fixed_spot()


## A game's own buttons (#592): each listed button tells the game as it goes
## down and up, and the stick goes to it every frame.
var _buttons_held := {}   # button -> true


func _pad_buttons(pad: Node) -> void:
	var move: Vector2 = pad.stick(1)
	var other: Vector2 = pad.stick(2)
	if mode.strip_part() > 0.0:   # the other one has the strip
		move = pad.stick(3 - int(pad.reel_stick()))
	elif other.length() > move.length():
		move = other
	mode.pad_arrows = pad.arrows() if playing_now() else Vector2.ZERO
	mode.pad_axis(move if playing_now() else Vector2.ZERO)
	for b: int in mode.pad_buttons():
		var down: bool = pad.button_down(b)
		if down != _buttons_held.has(b):
			if down:
				_buttons_held[b] = true
			else:
				_buttons_held.erase(b)
			if playing_now():
				mode.pad_button(b, down)


func _release_buttons() -> void:
	if mode != null:
		mode.pad_arrows = Vector2.ZERO
		mode.pad_axis(Vector2.ZERO)
		mode.pad_second(Vector2.ZERO)
		mode.pad_triggers(Vector2.ZERO)
	for b in _buttons_held.keys():
		mode.pad_button(b, false)
	_buttons_held.clear()


## A point easier on a controller where pad_play.json says so (#590);
## back to the fish's own difficulty on touch or the mouse.
var _eased := -1.0   # the difficulty before easing, or -1


func _pad_easier(on: bool) -> void:
	var less := PadPlay.easier(mode.id)
	if on and less > 0.0 and _eased < 0.0:
		_eased = mode.difficulty
		mode.difficulty = maxf(0.0, mode.difficulty - less)
	elif not on and _eased >= 0.0:
		mode.difficulty = _eased
		_eased = -1.0


## Where a cursor starts: the middle, or a third of the way in from each side.
func _cursor_home(n: int, count: int) -> Vector2:
	if count < 2:
		return Vector2(_side / 2.0, _side / 2.0)
	return Vector2(_side * (1.0 if n == 1 else 2.0) / 3.0, _side / 2.0)


## Cursor n's place in this control: below its pad point by the gap, as a
## finger would be, so _to_pad() gives back the pad point.
func _cursor_stage(n: int) -> Vector2:
	return box_rect().position + (_cursor.get(n, Vector2.ZERO) as Vector2) + Vector2(0.0, _gap)


## The virtual fingers' pad positions, for drawing (resting ones too).
func cursors() -> Dictionary:
	return _cursor.duplicate()


# --- Hold to play (issue #541) -------------------------------------------------------

## What Hold to play does in this fight: "", "rub" or "follow".
func hold_kind() -> String:
	return "" if mode == null or demo else HoldToPlay.kind_for(mode.id)


## The fingers the game gets, with Hold to play applied: a held finger rubs by
## itself ("rub"), or glides towards where the game wants it ("follow").
func _hold_to_play(fingers: Dictionary, delta: float) -> Dictionary:
	var kind := hold_kind()
	if fingers.keys().any(func(i): return _strip_fingers.has(i)):
		# The thumb on the strip is the player's own.
		var box := {}
		var strip := {}
		for i in fingers:
			(strip if _strip_fingers.has(i) else box)[i] = fingers[i]
		return _hold_to_play(box, delta).merged(strip)
	if kind == "" or fingers.is_empty():
		_assisted.clear()
		_assist_real.clear()
		return fingers
	_assist_time += delta
	var out := fingers.duplicate()
	if kind == "rub":
		var first: Variant = fingers.keys()[0]
		out[first] = HoldToPlay.rub(fingers[first], _assist_time, _side)
		_assisted = {first: out[first]}
		return out
	var order := fingers.keys()
	order.sort_custom(func(a, b): return (fingers[a] as Vector2).x < (fingers[b] as Vector2).x)
	for i in order.size():
		var index: Variant = order[i]
		var real: Vector2 = fingers[index]
		var at: Vector2 = _assisted.get(index, real)
		at += real - (_assist_real.get(index, real) as Vector2)   # the player still steers
		var aim: Dictionary = mode.finger_aim(at, i, order.size())
		if aim.has("to"):
			at = at.move_toward(aim.to, HoldToPlay.pull() * _side * delta)
		at = Vector2(clampf(at.x, 0.0, _side), clampf(at.y, 0.0, _side))
		_assisted[index] = at
		_assist_real[index] = real
		out[index] = at
	for index in _assisted.keys():
		if not fingers.has(index):
			_assisted.erase(index)
			_assist_real.erase(index)
	return out


## True while the mouse helper plays: a mouse in a two-finger game.
func helper_on() -> bool:
	var pad := _pad()
	if pad == null or mode == null or mode.max_fingers() < 2 or not mode.has_autoplay() or PadPlay.no_helper(mode.id):
		return false
	# One-hand play on touch (#610): the same helper plays the second finger.
	return pad.uses_mouse() or (AccessSettings.one_hand and pad.kind == "touch")


## One frame of the mouse helper: whenever the game needs two fingers at
## once, the CPU player plays the one farther from the mouse; every other
## touch is the player's. Its touches go to the mode, and the fingers it
## holds are returned for step().
func _helper_input(delta: float) -> Dictionary:
	if _helper == null or _helper.mode != mode:
		_helper = CpuPlayer.new(mode, HELPER_SKILL, Time.get_ticks_msec())
		_helper.share = "second"
		_helper.index_offset = HELPER_FINGER
		_helper.person_at = func() -> Vector2: return _mouse_at
		mode.by_cpu = false   # the player plays the first finger, with his lag (#941)
		show_banner(tr("The CPU plays your other finger"))
	_report(_helper.play(delta))
	return _helper.fingers


func _report(amount: float) -> void:
	if amount != 0.0:
		changed.emit(amount)


func _input(event: InputEvent) -> void:
	if mode == null or not is_visible_in_tree() or demo:
		return
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		# Where the mouse is, for the mouse helper (#520).
		_mouse_at = _to_pad((make_input_local(event) as InputEventMouseMotion).position)
		mode.hover_at = _mouse_at   # for a game that follows the mouse (#614)
		return
	if mode.strip_part() > 0.0 and _wheel(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		# A game a mouse plays with both buttons (#604): the right click.
		var spots := mode.mouse_spots()
		if spots.has(MOUSE_BUTTON_RIGHT):
			_press(MOUSE_RIGHT, box_rect().position + (spots[MOUSE_BUTTON_RIGHT] as Vector2) + Vector2(0.0, _gap), event.pressed)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		var at: Vector2 = (make_input_local(event) as InputEventScreenTouch).position
		if event.device == InputEvent.DEVICE_ID_EMULATION or AccessSettings.one_hand:
			_mouse_at = _to_pad(at)
		_press(event.index, at, event.pressed)
	elif event is InputEventScreenDrag:
		var to: Vector2 = (make_input_local(event) as InputEventScreenDrag).position
		if event.device == InputEvent.DEVICE_ID_EMULATION or AccessSettings.one_hand:
			_mouse_at = _to_pad(to)
		_drag(event.index, to)


## The mouse's wheel, or two fingers on a laptop's touchpad, for a game with a
## strip: true when the event was one.
func _wheel(event: InputEvent) -> bool:
	if not (event is InputEventPanGesture or event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]):
		return false
	var notches := PointerGuess.notches(event, OS.has_feature("web"))
	if notches != 0.0 and not held and _intro_left <= 0.0 and not switching():
		mode.wheel(notches)
	return true


## A finger goes down or lifts at `at` (this control's space). Real touches
## and the controller's virtual fingers (#520) both come through here, so they
## follow the same rules.
func _press(index: int, at: Vector2, pressed: bool) -> void:
	at = _fixed_mouse(index, at)
	if held:
		# Keep track of lifted fingers, judge nothing.
		if not pressed:
			_touches.erase(index)
		return
	if pressed:
		_touches[index] = at
		if holding():
			# The first time, the card holds: the touch waits (issue #347).
			return
		if not switching() and _plays_at(at, 4.0) and _pad_touches.size() < mode.max_fingers():
			_claim(index, at)
			_intro_left = 0.0
			_report(mode.touch(index, _finger_at(index), true))
		elif not switching():
			_nudge_wrong_spot(at)
	else:
		_touches[index] = at
		if _pad_touches.has(index):
			var to := _finger_at(index)
			_pad_touches.erase(index)
			_strip_fingers.erase(index)
			_report(mode.touch(index, to, false))
		_touches.erase(index)


## A finger that's down moves to `to`.
func _drag(index: int, to: Vector2) -> void:
	to = _fixed_mouse(index, to)
	if held:
		return
	_touches[index] = to
	# A finger already down when a fish's next section starts counts as
	# soon as it moves, without having to lift first.
	if not _pad_touches.has(index) and _intro_left <= 0.0 and not switching() \
			and _plays_at(to) and _pad_touches.size() < mode.max_fingers():
		_claim(index, to)
		_report(mode.touch(index, _finger_at(index), true))


## A finger starts playing: in the box, or on the game's strip.
func _claim(index: int, at: Vector2) -> void:
	if not _pad_touches.has(index) and _strip_takes(at):
		_strip_fingers[index] = true
	_pad_touches[index] = true


## Where finger `index` plays, in pad space. On the strip that's right under it.
func _finger_at(index: int) -> Vector2:
	return (_touches[index] as Vector2) - box_rect().position if _strip_fingers.has(index) else _to_pad(_touches[index])


## Stage position -> pad space: the point `gap` pixels above the finger.
func _to_pad(at: Vector2) -> Vector2:
	return at - box_rect().position - Vector2(0.0, _gap)


## When a new mode starts, fingers stop counting until they move or press
## again. `report` is false when the old mode is being replaced (its last
## judgement shouldn't hit the new one).
func _release_pad_touches(report := true) -> void:
	var old := mode
	var keys := _pad_touches.keys()
	_pad_touches.clear()
	var strip := _strip_fingers.duplicate()
	_strip_fingers.clear()
	for index in keys:
		if _touches.has(index):
			var amount := old.touch(index, (_touches[index] as Vector2) - box_rect().position if strip.has(index) else _to_pad(_touches[index]), false)
			if report and old == mode:
				_report(amount)


# --- Drawing ----------------------------------------------------------------------

func _draw() -> void:
	var box := box_rect()
	if land_frame:
		BoxFrame.draw_land(self, land_frame_rect())
	var bar := Rect2(Vector2(box.position.x, box.position.y - MIDDLE + 3.0), Vector2(_side, 5.0))
	var count := maxi(meter.size(), 1)
	var space := 2.0 if count > 1 else 0.0
	var width := (bar.size.x - space * (count - 1)) / count
	for i in count:
		var seg := Rect2(Vector2(roundf(bar.position.x + i * (width + space)), bar.position.y), Vector2(roundf(width), bar.size.y))
		var fill := clampf(meter[i] if i < meter.size() else 0.0, 0.0, 1.0)
		draw_rect(seg, Color("23415a"))
		draw_rect(Rect2(seg.position, Vector2(seg.size.x * fill, seg.size.y)), Color("06d6a0") if i <= meter_current else Color("3d6680"))
		if i == meter_current and meter_start > 0.0:
			draw_rect(Rect2(seg.position + Vector2(roundf(seg.size.x * meter_start), 0), Vector2(1, seg.size.y)), Color(1, 1, 1, 0.3))
		draw_rect(seg, Color("ffd166") if count > 1 and i == meter_current else Color("6fa3c0"), false, 1.0)
	_pause.visible = can_pause() and _intro_left <= 0.0 and not switching()
	if mode != null and _intro_left <= 0.0 and not switching():
		_draw_header(box, bar)
	_draw_clock(bar)   # after the header: its seconds sit on the header's end


## Whether the pause button shows: a fight played by touch or with the mouse.
func can_pause() -> bool:
	var pad := _pad()
	return pad != null and not pad.uses_buttons() and mode != null and not demo and not held


## Two bars in the header strip. The button is a finger's size, but all of it
## is above the box, so a press in the game never lands on it.
func _draw_pause() -> void:
	var at := Vector2(PAUSE_SIZE - 11.0 if is_layout_rtl() else 6.0, PAUSE_SIZE - 9.0)
	for x: float in [0.0, 3.0]:
		_pause.draw_rect(Rect2(at + Vector2(x, 0.0), Vector2(2.0, 7.0)), Color("ffd166") if _pause.is_hovered() or _pause.button_pressed else Color("f3e3b3"))


## What How to play says about the game on now (HowToPlayPanel): its name and
## its rules. A land game gives its own ("name", "hint" in play()'s intro);
## it runs on a fish game's code.
func how_to_play() -> Dictionary:
	if mode == null:
		return {}
	var e := FightCatalog.entry(mode.id)
	return {"name": str(_intro.get("name", tr(str(e.get("name", ""))))), "hint": str(_intro.get("hint", tr(str(e.get("hint", "")))))}


## The box's look, for a lesson shown somewhere else.
func dress(preview: ModePreview) -> void:
	preview.set_look(_view.material, mode.look if mode != null else "")


## The fight box's header (issue #686; Deovandski: "standardize the text that
## appears on minigames to be on a "header" of the fight box so that nothing
## blocks it, and it is easily reable"): a dark strip right on top of the box,
## as wide as it, with the mode's cue in the middle and its newest pop
## ("Miss", "Perfect", "Snag!") at the start side. The clock's seconds, when a
## section has a clock, keep the end side.
func _draw_header(box: Rect2, bar: Rect2) -> void:
	var top := bar.end.y + (4.0 if time_left >= 0.0 and time_limit > 0.0 else 2.0)
	var strip := Rect2(box.position.x, top, box.size.x, box.position.y - top)
	if strip.size.y < 6.0:
		return
	draw_rect(strip, HEADER)
	var font := ThemeDB.fallback_font
	var mid_y := strip.get_center().y
	var rtl := is_layout_rtl()
	var start_x := strip.position.x + 3.0
	var end_x := strip.end.x - 3.0
	if _pause.visible:   # its icon is at the start of the strip (#1064)
		if rtl:
			end_x -= 11.0
		else:
			start_x += 11.0
	if time_left >= 0.0 and time_limit > 0.0:   # room for the seconds at the end
		var tw := font.get_string_size("0:00", HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x + 3.0
		if rtl:
			start_x += tw
		else:
			end_x -= tw
	var pop := mode.last_pop()
	if not pop.is_empty():
		var size_px := 8
		var pw := font.get_string_size(str(pop[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
		var px := end_x - pw if rtl else start_x
		var colour: Color = pop[1]
		colour.a = clampf(float(pop[2]) * 2.0, 0.0, 1.0)
		draw_string(font, Vector2(roundf(px), roundf(mid_y + size_px / 2.0 - 1.0)), str(pop[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, colour)
		if rtl:
			end_x = px - 4.0
		else:
			start_x = px + pw + 4.0
	if mode.cue == "":
		return
	# The cue, centred in what's left, a size smaller at a time until it fits.
	var arrow := 9.0 if mode.cue_turn != 0 else 0.0
	var room := end_x - start_x - arrow
	var fs := 8
	while fs > 6 and font.get_string_size(mode.cue, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 1
	var cw := font.get_string_size(mode.cue, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var cx := clampf(strip.get_center().x - (cw + arrow) / 2.0, start_x, maxf(start_x, end_x - cw - arrow))
	draw_string(font, Vector2(roundf(cx), roundf(mid_y + fs / 2.0 - 1.0)), mode.cue, HORIZONTAL_ALIGNMENT_LEFT, room + arrow, fs, Color("f3e3b3"))
	if mode.cue_turn != 0:   # a turning arrow right of the words (issue #413)
		FightMode.turn_arrow(self, Vector2(roundf(cx + cw) + 6.5, mid_y), mode.cue_turn, Color("f3e3b3"))


## The section's clock (issue #218): a thin line under the meter that runs
## out, and the seconds left past the meter's end; red for the last 10,
## blinking for the last 5.
func _draw_clock(bar: Rect2) -> void:
	if time_left < 0.0 or time_limit <= 0.0 or mode == null:
		return
	var part := clampf(time_left / time_limit, 0.0, 1.0)
	var late := time_left <= 10.0
	var color := Color("e43b44") if late else Color("c0cbdc")
	if time_left <= 5.0 and int(Time.get_ticks_msec() / 250) % 2 == 0:
		color = Color("ffd166")
	var line := Rect2(bar.position.x, bar.end.y + 1.0, bar.size.x, 2.0)
	draw_rect(line, Color(0.14, 0.25, 0.35, 0.8))
	var w := roundf(line.size.x * part)
	if is_layout_rtl():
		draw_rect(Rect2(line.end.x - w, line.position.y, w, line.size.y), color)
	else:
		draw_rect(Rect2(line.position, Vector2(w, line.size.y)), color)
	# The seconds, at the meter's end edge on the cue's row ("0:23"; a long
	# land game's minutes too, "2:30", #742).
	var secs := ceili(time_left)
	var label := "%d:%02d" % [secs / 60, secs % 60]
	var font := ThemeDB.fallback_font
	var tw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
	var x := bar.position.x if is_layout_rtl() else bar.end.x - tw
	draw_string(font, Vector2(roundf(x), roundf(bar.end.y + 7.0 + 2.5)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 7, color)


## The box: the mode's picture, a ring where each finger plays, and the
## section transition (a red pulse, then a yellow flash).
func _draw_box() -> void:
	var rect := Rect2(Vector2.ZERO, _view.size)
	if mode == null or not mode.draws_water():
		_view.draw_rect(rect, box_colour())
	if mode != null:
		mode.line_in = line_target() - box_rect().position
		_show_as_player(true)
		mode.draw_pad(_view, true)
		_show_as_player(false)
		# A fish's lore skill, and fog on foggy weather (#741), over the game.
		if mode.fish_skill != null and not demo:
			mode.fish_skill.draw(_view, mode.side, box_colour())
		if fog and not AccessSettings.generous:
			FishSkill.draw_fog(_view, mode.side, box_colour())
	if mode != null:
		_draw_touch_standard()
		# The mouse helper's fingers (#520), in its own colour so the player
		# tells them from their own.
		if helper_on() and _helper != null:
			for index in _helper.fingers:
				FightMode.ring(_view, _helper.fingers[index], 5.0 if _gap > 0.0 else 9.0, HELPER, 2.0)
		# A controller's resting cursors (#520): a dim ring where each would
		# touch down. A pressed one shows as a finger, like any other.
		# Its button sits beside the ring, dim (#540), so the player sees which
		# button puts that finger down.
		var count := mini(mode.max_fingers(), 2)
		_draw_fixed_spot()
		for n in _cursor:
			if not _cursor_down.has(n):
				FightMode.ring(_view, _cursor[n], 4.0, Color(FINGER, 0.55), 1.0)
				_view.draw_circle(_cursor[n], 1.0, Color(FINGER, 0.55))
				var button := ButtonGlyph.for_action("finger_%d" % (n if count > 1 else 1), "", ButtonGlyph.box_style())
				if button != null:
					var spot: Vector2 = _cursor[n] + Vector2(6.0, -4.0 - button.get_height())
					spot.x = minf(spot.x, _view.size.x - button.get_width() - 1.0)
					spot.y = maxf(spot.y, 1.0)
					_view.draw_texture(button, spot.round(), Color(1, 1, 1, 0.6))
	var border := Color("6fa3c0")
	var line := 1.0
	# Reduce flashing and motion (#610): a steady border, no strobe.
	var calm := AccessSettings.calm
	if switching():
		var pulse := 0.5 if calm else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 3.0)
		border = Color("3d6680").lerp(Color("ef476f"), pulse)
		line = 2.0 if calm else 1.0 + roundf(pulse * 2.0)
		_view.draw_rect(rect, Color(1, 1, 1, 0.08 * pulse))
	elif _flash_left > 0.0:
		var blink := calm or int(Time.get_ticks_msec() / 150) % 2 == 0
		border = Color("ffd166")
		_view.draw_rect(rect, Color(1, 0.82, 0.4, 0.15 if calm else (0.3 if blink else 0.1)))
	_view.draw_rect(rect.grow(-(line - 1.0) / 2.0), border, false, line)
	if mode != null and _view.material != null:
		_warm_up()


## One of each kind of drawing the modes use, fully opaque and half see-through
## (sharp subpixel text needs full alpha, so the two are drawn differently),
## outside the box where it's never seen, for the session's first WARM_UP_MS
## with a mini-game on (issue #447).
func _warm_up() -> void:
	var now := Time.get_ticks_msec()
	if _warm_since < 0:
		_warm_since = now
	if now - _warm_since > WARM_UP_MS:
		return
	var at := Vector2(-200, -200)
	for ink: Color in [FightMode.GREEN, Color(FightMode.GOLD, 0.5)]:
		_view.draw_rect(Rect2(at, Vector2(4, 4)), ink)
		_view.draw_rect(Rect2(at, Vector2(6, 6)), ink, false, 1.0)
		_view.draw_line(at, at + Vector2(6, 0), ink, 1.0)
		_view.draw_line(at, at + Vector2(6, 4), ink, 3.0)
		_view.draw_polyline(PackedVector2Array([at, at + Vector2(4, 2), at + Vector2(6, 6)]), ink, 1.0)
		_view.draw_polyline(PackedVector2Array([at, at + Vector2(4, 2), at + Vector2(6, 6)]), ink, 3.0)
		_view.draw_circle(at, 4.0, ink)
		FightMode.ring(_view, at, 6.0, ink, 1.0)
		FightMode.ring(_view, at, 6.0, ink, 2.0)
		_view.draw_colored_polygon(PackedVector2Array([at, at + Vector2(6, 0), at + Vector2(2, 6)]), ink)
		_view.draw_texture(HudIcons.icon("hook"), at, ink)
		_view.draw_texture_rect(HudIcons.icon("hook"), Rect2(at, Vector2(18, 18)), false, ink)
		FightMode.text(_view, at, tr("Perfect"), ink)


## The fingers on the pad, left to right, whichever touched first (issue
## #242): a two-finger mode aims the left one at its left target.
func fingers_left_to_right() -> Array:
	var out := _pad_touches.keys().filter(func(index): return _touches.has(index))
	out.sort_custom(func(a, b): return (_touches[a] as Vector2).x < (_touches[b] as Vector2).x)
	return out


## The band under the box where fingers rest (dimmer while the mode has no
## gap), and a thin line from each finger up to the point it plays.
func _draw_finger_band() -> void:
	var box := box_rect()
	var band := FightCatalog.box_gap()
	if mode != null and mode.dpad():
		# The game's arrow buttons fill the band (#588).
		_overlay.draw_set_transform(box.position, 0.0, Vector2.ONE)
		mode.draw_dpad(_overlay, band)
		_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if mode != null and not mode.band_buttons(band).is_empty():
		# The game's own buttons fill the band (#614: Depth Lane's Hold).
		_overlay.draw_set_transform(box.position, 0.0, Vector2.ONE)
		mode.draw_band_buttons(_overlay, band)
		_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if not on_touch():
		return   # no finger band for a mouse or a controller (#592)
	if band > 0.0 and _deck <= 0.0:
		var strip := Rect2(Vector2(box.position.x, box.end.y), Vector2(box.size.x, band))
		_overlay.draw_rect(strip, Color(1, 1, 1, 0.04 if _gap > 0.0 else 0.015))
		_overlay.draw_rect(strip, Color("3d6680") if _gap > 0.0 else Color(0.24, 0.4, 0.5, 0.4), false, 1.0)
	if _gap <= 0.0:
		return
	# The line from each finger up to its cursor: thick, and red or green in a
	# Follow mode (issue #333).
	for mark in finger_marks():
		var finger: Vector2 = mark.finger
		var cursor := finger - Vector2(0.0, _gap)
		_overlay.draw_line(cursor + Vector2(0, 6), finger, Color(mark.color, 0.9), 3.0)


# --- The touch standard (issue #333) -----------------------------------------------

## Each finger on the pad, left to right: {"index", "finger" (stage
## position), "at" (pad position), "state" ("" nothing to say, "ok", "off"),
## "to" (where it should go), "color"}. Only Follow and Slide modes judge
## where a finger is; the rest leave it plain.
func finger_marks() -> Array:
	var out := []
	if mode == null:
		return out
	var kind := FightCatalog.kind(mode.id)
	var order := fingers_left_to_right()
	for i in order.size():
		var index: int = order[i]
		if _strip_fingers.has(index):
			continue   # the strip shows its own
		# With Hold to play the game plays the glided spot, so that's what's judged (#541).
		var at: Vector2 = _assisted.get(index, _to_pad(_touches[index]))
		var aim: Dictionary = mode.finger_aim(at, i, order.size()) if kind in ["follow", "slide"] else {}
		var state := "" if aim.is_empty() else ("ok" if aim.ok else "off")
		var color := FINGER
		if state == "off":
			color = OFF
		elif state == "ok" and kind == "follow":
			color = RIGHT
		out.append({"index": index, "finger": _touches[index], "at": at, "state": state, "to": aim.get("to", at), "color": color})
	return out


## True while the touch guides show: up to difficulty 7 (issue #384).
func guides_on() -> bool:
	return mode == null or mode.difficulty <= GUIDES_UNTIL + 0.0001


func _draw_touch_standard() -> void:
	var kind := FightCatalog.kind(mode.id)
	var guides := guides_on()
	if kind == "tap" and guides and _intro_left <= 0.0 and not switching():
		for t in mode.targets():
			if t.has("zone"):   # a light behind the area to touch (issue #411)
				TouchHelper.zone_light(_view, t.zone, mode.time)
			else:
				TouchHelper.corner_arrows(_view, t.at, float(t.radius), TAP)
	if kind == "swipe":
		_draw_trails()
	for mark in finger_marks():
		var at: Vector2 = mark.at
		var to: Vector2 = mark.to
		match [kind, mark.state]:
			["follow", "off"]:
				FightMode.ring(_view, at, 7.0, OFF, 2.0)
				if guides:
					TouchHelper.pointer(_view, at, to - at, 5.0, OFF, true)
			["follow", "ok"]:
				FightMode.ring(_view, at, 5.0, RIGHT, 2.0)
				if guides:
					TouchHelper.tick(_view, at, RIGHT)
			["slide", "off"]:
				FightMode.ring(_view, at, 13.0, OFF, 2.0)
				if guides:
					TouchHelper.pointer(_view, at, to - at, 13.0, OFF, false)
			_:
				# Right under the finger (no gap), a wider ring shows round the
				# fingertip, so the player sees where the touch counts (issue #255).
				FightMode.ring(_view, at, 5.0 if _gap > 0.0 else 9.0, FINGER, 2.0)
				_view.draw_circle(at, 1.5, FINGER)


## A fixed-spot game's button (#594, #600; Deovandski: "Show the (A) button
## in and flashing instead of this generic blob"): on a controller, finger 1's
## button twice its size, flashing beside the spot until it's pressed; for a
## mouse, a flashing ring on the spot. Beside, not on top, so the lure or the
## aim under it stays in sight.
func _draw_fixed_spot() -> void:
	if not fixed_spot_game() or _intro_left > 0.0 or mode.draws_spot():
		return
	var pad := _pad()
	if pad == null or on_touch() or _cursor_down.has(1) or not _pad_touches.is_empty():
		return
	var at := fixed_spot_in_box()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * 1.5)
	var alpha := 0.35 + 0.65 * pulse
	if pad.uses_mouse():
		if not PadPlay.no_mouse_ring(mode.id):
			FightMode.ring(_view, at, 7.0, Color(FINGER, alpha), 2.0)
		return
	var big := ButtonGlyph.for_action("finger_1", "", ButtonGlyph.box_style())
	if big == null:
		return
	var size := big.get_size() * 2.0
	var spot := at + Vector2(8.0, -8.0 - size.y)
	spot.x = clampf(spot.x, 1.0, _side - size.x - 1.0)
	spot.y = clampf(spot.y, 1.0, _side - size.y - 1.0)
	_view.draw_texture_rect(big, Rect2(spot.round(), size), false, Color(1, 1, 1, alpha))


## Remembers where each finger of a Swipe mode has just been.
func _keep_trails(fingers: Dictionary) -> void:
	if mode == null or FightCatalog.kind(mode.id) != "swipe":
		_trails.clear()
		return
	var now := Time.get_ticks_msec()
	for index in fingers:
		if not _trails.has(index):
			_trails[index] = []
		(_trails[index] as Array).append([fingers[index], now])
	for index in _trails.keys():
		var kept: Array = (_trails[index] as Array).filter(func(p): return now - int(p[1]) <= TRAIL_TIME * 1000.0)
		if kept.is_empty():
			_trails.erase(index)
		else:
			_trails[index] = kept


func _draw_trails() -> void:
	var now := Time.get_ticks_msec()
	for index in _trails:
		var points: Array = _trails[index]
		for k in range(1, points.size()):
			var fade := 1.0 - clampf((now - int(points[k][1])) / (TRAIL_TIME * 1000.0), 0.0, 1.0)
			_view.draw_line(points[k - 1][0], points[k][0], Color(TAP, 0.7 * fade), 1.0 + 3.0 * fade)


## Where the intro card's parts go (issues #333, #368, #1064): the title along
## the top, the lesson's square in the middle, as big as the card allows, with
## the hands that play it under it, and a caller's footer (energy left, a
## difficulty) at the foot. The lesson is the card's one moving thing.
func _card_layout() -> Dictionary:
	var card := box_rect().grow(-6.0)
	var has_footer := str(_intro.get("footer", "")) != ""
	var top := card.position.y + 18.0
	var bottom := card.end.y - (15.0 if has_footer else 4.0)
	var side := 8.0 if mode == null else ModePreview.fits(mode, card.size.x - 12.0, bottom - top, box_rect().size.x)
	var strip := ModePreview.beside(mode, side)
	var preview := Rect2(Vector2(floorf(card.get_center().x - (side + strip.x + strip.y) / 2.0 + strip.x), top), Vector2(side, side))
	return {"card": card, "top": top, "bottom": bottom, "preview": preview, "footer_y": card.end.y - 9.0}


# --- A controller's fingers, drawn (issue #540) ---------------------------------------

## True while a controller or the keyboard plays this fight (not the Demo):
## the intro card's lesson shows its sticks and buttons (#1064), and resting
## cursors carry their button.
func pad_glyphs_shown() -> bool:
	var pad := _pad()
	return pad != null and pad.uses_buttons() and not demo and mode != null


## Finger n's glyphs: its stick, then its button (as remapped). A one-finger
## game takes either stick and any finger button, so it shows finger 1's.
func finger_glyphs(n: int) -> Array:
	var out := []
	if mode != null and mode.pad_stick_only():
		# The stick alone (#600).
		if n == 1:
			out.append_array(ButtonGlyph.named("lstick") if mode.strip_part() <= 0.0 else ButtonGlyph.hook())
		elif mode.strip_part() > 0.0:
			out.append_array(ButtonGlyph.reel(LineReel.PULL))
		return out
	if mode != null and not mode.pad_buttons().is_empty():
		# A game on its own buttons (#592): those buttons, in one group.
		if n == 1:
			if mode.pad_shows_stick():
				out.append_array(ButtonGlyph.named("lstick"))
			for b in mode.pad_buttons():
				out.append(ButtonGlyph.for_button(b))
		return out
	if mode != null and not mode.pad_sides().is_empty():
		# The left side's button and the right side's (#1059), no stick.
		var side_button := ButtonGlyph.for_side(n)
		return [side_button] if side_button != null else []
	out.append_array(ButtonGlyph.named("stick%d" % n))
	var button := ButtonGlyph.for_action("finger_%d" % n)
	if button != null:
		out.append(button)
	return out


## The countdown (#347, #1064; Deovandski, 2026-12-24: "Maybe officially make
## it a border that counts down, yellow color?"): a thick yellow line round
## `rect`, `left` (0..1) of it still there, shrinking clockwise from the top
## middle over a dark track.
func _draw_hold_border(rect: Rect2, left: float) -> void:
	_overlay.draw_rect(rect, Color("3e2731"), false, 4.0)
	var corners := [Vector2(rect.get_center().x, rect.position.y), Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position, Vector2(rect.get_center().x, rect.position.y)]
	var total := rect.size.x * 2.0 + rect.size.y * 2.0
	var want := total * clampf(left, 0.0, 1.0)
	var points := PackedVector2Array([corners[0]])
	for i in range(1, corners.size()):
		var a: Vector2 = corners[i - 1]
		var b: Vector2 = corners[i]
		var length := a.distance_to(b)
		if want <= length:
			points.append(a.lerp(b, want / maxf(length, 0.001)))
			break
		points.append(b)
		want -= length
	if points.size() > 1:
		_overlay.draw_polyline(points, HOLD_COLOR, 4.0)


## What starts the fight now, at the card's end corner, once it can start: the
## button on a controller, else a small arrow that a touch or a click takes.
func _draw_start(card: Rect2) -> void:
	var at := Vector2(card.position.x + 11.0 if is_layout_rtl() else card.end.x - 11.0, card.end.y - 11.0)
	var pad := _pad()
	if pad != null and pad.uses_buttons():
		var go := ButtonGlyph.for_action("ui_accept")
		if go != null:
			_overlay.draw_texture(go, (at - go.get_size() / 2.0).round())
		return
	var way := -1.0 if is_layout_rtl() else 1.0
	_overlay.draw_colored_polygon(PackedVector2Array([at + Vector2(4.0 * way, 0.0), at + Vector2(-3.0 * way, -5.0), at + Vector2(-3.0 * way, 5.0)]), HOLD_COLOR)


func _draw_overlay() -> void:
	if mode == null:
		return
	# The tailor's frame round the box (#632), outside the box's look.
	if not land_frame:
		BoxFrame.draw(_overlay, box_rect(), str(Styles.skin("frame").get("frame", "")))
	_show_as_player(true)
	_draw_finger_band()
	if _strip > 0.0:
		_overlay.draw_set_transform(box_rect().position, 0.0, Vector2.ONE)
		strip_rect()   # as tall as this hand needs it
		mode.draw_strip(_overlay)
		_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# The Demo's hands: a finger, a mouse, a controller or the keyboard,
	# whichever is in use (issues #333, #1064).
	if demo and _cpu != null:
		var box := box_rect()
		var dev := LessonHands.device()
		_overlay.draw_set_transform(box.position, 0.0, Vector2.ONE)
		LessonHands.draw(_overlay, mode, LessonHands.set_out(mode, _demo_hands.hands(mode.center()), dev), dev, Rect2(0.0, box.size.y + (_deck if dev == "touch" else 0.0), box.size.x, FightCatalog.box_gap()), _gap, mode.time)
		_overlay.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_show_as_player(false)
	# Hold to play's fingers (#541): a ring where each one plays, in the
	# helper's purple, so the player sees what the setting does.
	for index in _assisted:
		FightMode.ring(_overlay, box_rect().position + (_assisted[index] as Vector2), 5.0, ASSIST, 2.0)
	var card := box_rect().grow(-6.0)
	var now := Time.get_ticks_msec() / 1000.0
	if _intro_left > 0.0:
		var lay := _card_layout()
		if _preview.size != lay.preview.size or _preview.position != lay.preview.position:   # another device in hand: a gap to show, or none (#1064)
			_preview.position = lay.preview.position
			_preview.size = lay.preview.size
		_overlay.draw_rect(card, Color(0.04, 0.09, 0.14, 0.95))
		FightMode.text(_overlay, Vector2(card.get_center().x, card.position.y + 10.0), str(_intro.get("title", "")), Color("ffd166"), 10)
		# No help text (issue #333) and one thing moving (issue #368): the
		# lesson, a child drawn over this.
		var footer := str(_intro.get("footer", ""))
		if footer != "":
			FightMode.text(_overlay, Vector2(card.get_center().x, lay.footer_y), footer, Color("9fc3d6"))
		# The wait runs down round the card; at its end the fight starts by itself.
		_draw_hold_border(card.grow(1.0), 1.0 - intro_progress())
		if not holding():
			_draw_start(card)
	elif _banner_left > 0.0:
		# The banner: a large first line, any further lines (after "\n")
		# smaller, and at a section change the touch helper beside it.
		var helper := 34.0 if _banner_kind != "" else 0.0
		# Each line fits the card (the "Text fits" rule, #346): a size smaller
		# at a time, never below 6, then onto more lines (#520's longer banner).
		var lines: Array = []   # [text, size, colour]
		var room := card.size.x - helper - 6.0
		var parts := _banner.split("\n")
		for i in parts.size():
			var fit := _fit_banner_line(parts[i], 10 if i == 0 else 7, room)
			for l in fit[1]:
				lines.append([l, fit[0], Color("ffd166") if i == 0 else Color("c9dbe4")])
		var height := maxf(18.0 + 11.0 * (lines.size() - 1), 44.0 if helper > 0.0 else 0.0)
		var strip := Rect2(card.position.x, card.get_center().y - height / 2.0, card.size.x, height)
		if helper > 0.0 and _banner == "":
			strip = Rect2(card.get_center().x - helper / 2.0 - 4.0, strip.position.y, helper + 8.0, strip.size.y)
			_overlay.draw_rect(strip, Color(0.04, 0.09, 0.14, 0.85))
			LessonHands.banner(_overlay, strip.grow(-2.0), mode, _banner_kind, now)
			return
		_overlay.draw_rect(strip, Color(0.04, 0.09, 0.14, 0.85))
		var text_x := strip.get_center().x
		if helper > 0.0:
			var rtl := is_layout_rtl()
			var spot := Rect2(strip.end.x - helper - 2.0 if rtl else strip.position.x + 2.0, strip.position.y + 2.0, helper, strip.size.y - 4.0)
			LessonHands.banner(_overlay, spot, mode, _banner_kind, now)
			text_x += -helper / 2.0 if rtl else helper / 2.0
		var y0 := strip.get_center().y - 11.0 * (lines.size() - 1) / 2.0
		for i in lines.size():
			FightMode.text(_overlay, Vector2(text_x, y0 + 11.0 * i), lines[i][0], lines[i][2], lines[i][1])
