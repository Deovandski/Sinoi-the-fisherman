extends Control
## The loan sharks and Itanema (issues #85, #152, #274; Deovandski). Two ways
## in, by the World Lore's timeline (Sinoi fishes in 1015 A.G.; the sharks
## took Itanema closer to 1025; Neferteri paid them off around 1030):
##
## The threat (the morning after the sharks' roll went bad; option B of
## issue #274, Deovandski, 2026-12-04: "Love the B"):
## 1. A Winga flies in with a blue Winga mail (World Lore: Forway's courier
##    birds; blue envelope, black Forway seal) and drops it. It opens, and
##    the letter unfolds: a charcoal drawing of the loan shark standing over
##    Itanema's bed while she sleeps, since Sinoi can't read (World Lore,
##    Characters › Sinoi; #268).
## 2. The warning: pay every shark loan within 10 days, by when, or they'll
##    take her, and that a Forway embassy can lend what he's short. Then
##    "Go on" to the map.
##
## The ending (the days to pay ran out: game over): three panels, like the
## intro: the loan shark at Sinoi's door in Sanbi at night; Itanema in bed as
## his shadow fills the doorway; the shark walking off with her under his
## arm. Then the game over screen tells the rest as the lore does.
##
## Tap to hurry it along; Skip and back jump to the end of it. The words are
## drawn here, not in the art, so they translate. The art is in
## assets/placeholder/taken/ (tools/mock_art.py, build_taken()).

const NEXT_SCENE := "res://scenes/play_map.tscn"
const GAME_OVER := "res://scenes/game_over.tscn"
const ART := "res://assets/placeholder/taken/"
const PAGE := Vector2(180, 292)
const ENDING := 196.0          # the ending's panels, top to bottom
## The Winga mail: arrive, drop, fly off; the envelope opens; the letter.
const FLY_IN := 1.6
const DROP := 2.4
const OPEN := 3.2
const LETTER := 4.0
const PANELS := 6.0
## Panels come in after PANELS, at these offsets; the door opens in panel 1.
const TIMES := [0.0, 2.3, 4.4]
const DOOR_OPENS := 1.2
const WARNING := 6.8           # after the panels: the ending's "Go on"
const THREAT_WARNING := 2.2    # after the letter: the threat's warning
const FADE := 0.45

## [sheet, tag, top-left on the page]
var _panels := [
	["taken_1_door", "shut", Vector2(2, 2)],
	["taken_2_grab", "grab", Vector2(2, 102)],
	["taken_3_away", "away", Vector2(92, 102)],
]
var _time := 0.0
var _shift := 0.0
var _font: Font
var _go: Button
var _skip: Button
var _cued := {}
var _sketch: Texture2D   # the sharks' drawing (taken/letter_threat)
var _ending := false     # the days ran out: the taking, then game over (issue #274)
var _warning: PanelContainer


func _ready() -> void:
	theme = UiTheme.build()
	_font = get_theme_default_font()
	var manager := get_node_or_null("/root/SaveManager")
	_ending = manager != null and bool(manager.data.get("play", {}).get("game_over", false))
	if StoryPreview.active:   # Debug › Story (issue #322) picks which one plays
		_ending = StoryPreview.mode == "ending"
	if _ending:
		_shift = PANELS   # straight to the panels: no Winga mail
	elif Art.tex(ART + "letter_threat.png") != null:
		_sketch = Art.tex(ART + "letter_threat.png")
	Sound.music("trouble")   # Dies Irie (issue #434): every screen tied to Itanema
	_skip = UiParts.small_button(tr("Skip"), skip)
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# Grows to the left to fit the word in every language (issue #28: German "Überspringen").
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.offset_left = -34
	_skip.offset_right = -2
	_skip.offset_top = 2
	_skip.offset_bottom = 15
	_skip.set_meta("no_pad_focus", true)   # A goes on to the next beat, as a tap does; B skips
	add_child(_skip)
	_go = Button.new()
	_go.text = tr("Go on")
	_go.add_theme_font_size_override("font_size", 10)
	_go.custom_minimum_size = Vector2(100, 24)
	_go.visible = false
	_go.pressed.connect(finish)
	# Words are Labels (they wrap in every language); _process places and fades them.
	# The drawing has no caption: it speaks for itself (Deo, issue #329).
	_warning = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.1, 0.04, 0.06, 0.95)
	style.border_color = Color("e43b44")
	style.set_border_width_all(1)
	style.set_content_margin_all(5)
	_warning.add_theme_stylebox_override("panel", style)
	_warning.custom_minimum_size = Vector2(176, 0)
	_warning.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_warning)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 3)
	_warning.add_child(column)
	var save := get_node_or_null("/root/SaveManager")
	var data: Dictionary = save.data if save != null else {}
	var days := Loans.threat_days()
	var due := Loans.threat_due(data) if not data.is_empty() and Loans.threatened(data) else int(data.get("play", {}).get("day", 1)) + days
	column.add_child(_label(tr("The loan sharks threatened Itanema."), 9, Color("e43b44")))
	column.add_child(_label(tr_n("Pay them everything you owe within %d day, by %s, or they'll take her.", "Pay them everything you owe within %d days, by %s, or they'll take her.", days) % [days, VrakiDate.text(due)], 7, Color("eef6fa")))
	if not data.is_empty() and bool(Loans.loans(data).get("threat_by_hand", false)):
		column.add_child(_label(tr("A Forway official brought it by hand, and told the sharks that Sinoi has it."), 7, Color("c0cbdc")))
	column.add_child(_label(tr("Short of pearls? A Forway embassy can lend you the rest."), 7, Color("c0cbdc")))
	add_child(_go)   # over the warning
	_place_words()


func _process(delta: float) -> void:
	_time += delta
	if now() >= _warning_at() + FADE and not _go.visible:
		_go.visible = true
		_skip.visible = false
	_cue()
	_place_words()
	queue_redraw()


func _place_words() -> void:
	var t := now()
	_warning.reset_size()
	# Under the letter, or on a wide screen beside it (white paper chapter 16,
	# "Story"), with the way on under it.
	var tall := _warning.size.y + _go.size.y + 6.0
	_warning.position = Vector2(roundf((size.x - _warning.size.x) / 2.0), minf(_letter_at().y + 60.0, size.y - tall - 4.0))
	if ScreenFit.landscape(size):
		_warning.position = Vector2(roundf(size.x / 2.0 + (size.x / 2.0 - _warning.size.x) / 2.0), roundf((size.y - tall) / 2.0))
	_go.position = Vector2(roundf(_warning.position.x + (_warning.size.x - _go.size.x) / 2.0), _warning.position.y + _warning.size.y + 6.0)
	_warning.modulate.a = 0.0 if _ending else clampf((t - _warning_at()) / FADE, 0.0, 1.0)
	_warning.visible = _warning.modulate.a > 0.0
	if _ending:
		_go.position = Vector2(roundf((size.x - _go.size.x) / 2.0), size.y - _go.size.y - 4.0)


## The middle of the letter: on a wide screen it has the left half; upright,
## above the middle, so the warning and the way on fit under it.
func _letter_at() -> Vector2:
	if ScreenFit.landscape(size):
		return Vector2(size.x / 4.0 + 8.0, size.y / 2.0).floor()
	return Vector2(size.x / 2.0, minf(size.y / 2.0, size.y * 0.5 - 28.0)).floor()


## The cutscene's clock, taps included.
func now() -> float:
	return _time + _shift


func _warning_at() -> float:
	return PANELS + WARNING if _ending else LETTER + THREAT_WARNING


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


## A tap: on to the next beat (the letter, each panel, the warning).
func advance() -> void:
	var beats: Array = TIMES.map(func(t): return PANELS + t) + [_warning_at()] if _ending else [OPEN, LETTER, _warning_at()]
	for b in beats:
		if now() < b - 0.05:
			_shift += b - now()
			return


## The legend (issue #537).
func prompts() -> Array:
	return [["ui_accept", tr("Go on")]] if _go.visible else [["ui_accept", tr("Next")], ["ui_cancel", tr("Hold to skip")]]


## A controller's B (or Esc) has to be held to skip (PadInput).
func holds_back() -> bool:
	return not _go.visible


## Skip, or back: straight to the warning (the ending's "Go on"); once it's
## up, on to the map (or game over).
func skip() -> void:
	if now() < _warning_at():
		_shift += _warning_at() - now()
	else:
		finish()


func go_back() -> bool:
	skip()
	return true


func finish() -> void:
	if is_inside_tree() and StoryPreview.active and not _ending:
		StoryPreview.done(get_tree())   # Debug › Story's threat: back to Debug
		return
	if is_inside_tree():
		get_tree().change_scene_to_file(GAME_OVER if _ending else NEXT_SCENE)


func _cue() -> void:
	var beats: Array = [["snap", PANELS + DOOR_OPENS], ["escape", PANELS + TIMES[2]]] if _ending else [["travel", 0.1], ["coin", DROP], ["pack", OPEN]]
	for beat in beats:
		if now() >= float(beat[1]) and not _cued.has(beat[0]):
			_cued[beat[0]] = true
			Sound.play(str(beat[0]))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("181425"))
	# The three panels are ENDING tall, and the way on stands under them.
	var origin := Vector2((size.x - PAGE.x) / 2.0, maxf(0.0, minf((size.y - PAGE.y) / 2.0, (size.y - ENDING - 30.0) / 2.0))).floor()
	var t := now()
	if not _ending:
		_draw_mail(_letter_at(), t, 1.0)
		return
	if t >= PANELS:
		for i in _panels.size():
			var since: float = t - PANELS - TIMES[i]
			if since < 0.0:
				continue
			var fade := clampf(since / FADE, 0.0, 1.0)
			var sheet := Sheet.open(ART + str(_panels[i][0]))
			if sheet == null:
				continue
			var tag: String = _panels[i][1]
			if i == 0 and since >= DOOR_OPENS:
				tag = "open"
			var at: Vector2 = origin + _panels[i][2] + Vector2(0, roundf((1.0 - fade) * 6.0))
			var box := Rect2(at, sheet.size)
			draw_rect(box.grow(1), Color(0.95, 0.89, 0.7, fade))
			draw_texture_rect_region(sheet.texture, box, sheet.frames[sheet.frame_at(tag, since)], Color(1, 1, 1, fade))
			_draw_words(i, box, since, fade)


## The Winga flies in, drops the mail, and it opens into the letter.
func _draw_mail(mid: Vector2, t: float, alpha: float) -> void:
	_word(tr("Winga mail for Sinoi"), Vector2(mid.x, mid.y - 68), 10, Color("8fd3ff", alpha * clampf(t / 0.5, 0.0, 1.0)), Color("181425", alpha), true)
	# The envelope: in the Winga's claws, then dropped to the middle, growing.
	var env_size := Vector2(12, 8)
	var env_at := Vector2.ZERO
	var bird := Vector2.ZERO
	if t < FLY_IN:
		var k := ease(t / FLY_IN, -2.0)
		bird = Vector2(lerpf(size.x + 20.0, mid.x - 20.0, k), mid.y - 40.0 + sin(t * 9.0) * 2.0)
	elif t < DROP + 1.0:
		var k := (t - FLY_IN) / 1.0
		bird = Vector2(mid.x - 20.0 - k * 120.0, mid.y - 40.0 - k * 90.0 + sin(t * 9.0) * 2.0)
	if t < FLY_IN:
		env_at = bird + WingaMailArt.CLAWS
	else:
		var k := clampf((t - FLY_IN) / (DROP - FLY_IN), 0.0, 1.0)
		env_size = env_size.lerp(Vector2(64, 42), ease(k, -1.6))
		env_at = (Vector2(mid.x - 20.0 + 11.0, mid.y - 20.0)).lerp(mid - env_size / 2.0, ease(k, -1.6))
	if bird != Vector2.ZERO and t < DROP + 1.0:
		# Once the letter's dropped, the bird flies on without it.
		WingaMailArt.bird(self, bird, t, alpha, t < FLY_IN)
	if t < LETTER:
		WingaMailArt.envelope(self, Rect2(env_at, env_size).abs(), clampf((t - OPEN) / (LETTER - OPEN), 0.0, 1.0), alpha)
	else:
		# The letter, unfolded, the sharks' mark in its corner.
		WingaMailArt.paper(self, mid, (t - LETTER) / 0.4, _sketch, alpha)


## The panel's words: drawn by the game, so they translate.
func _draw_words(i: int, box: Rect2, since: float, fade: float) -> void:
	var ink := Color("181425", fade)
	match i:
		0:
			if since > DOOR_OPENS + 0.1 and since < DOOR_OPENS + 1.0:
				_word(tr("*crack*"), box.position + Vector2(40, 54), 8, Color("ffffff", fade), ink)
		1:
			if since > 0.6:
				_word(tr("Papa?"), box.position + Vector2(10, 30), 8, Color("8fd3ff", fade), ink)
		2:
			if since > 0.4:
				_word(tr("PAPA!"), box.position + Vector2(4, 34 + sin(since * 12.0)), 9, Color("ffffff", fade), ink)


func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _word(text: String, at: Vector2, font_size: int, color: Color, outline: Color, centred := false) -> void:
	if centred:
		at.x -= _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, outline)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
