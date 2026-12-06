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
var _letter: Label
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
	elif ResourceLoader.exists(ART + "letter_threat.png"):
		_sketch = load(ART + "letter_threat.png")
	Sound.stop_music()
	_skip = UiParts.small_button(tr("Skip"), skip)
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# Grows to the left to fit the word in every language (issue #28: German "Überspringen").
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.offset_left = -34
	_skip.offset_right = -2
	_skip.offset_top = 2
	_skip.offset_bottom = 15
	add_child(_skip)
	_go = Button.new()
	_go.text = tr("Go on")
	_go.add_theme_font_size_override("font_size", 10)
	_go.custom_minimum_size = Vector2(100, 24)
	_go.visible = false
	_go.pressed.connect(finish)
	# Words are Labels (they wrap in every language); _process places and fades them.
	# Under the drawing: what Sinoi makes of it (the game's words, so they translate).
	_letter = _label(tr("Sinoi can't read, but the drawing is plain: they know where Itanema sleeps."), 7, Color("eef6fa"))
	_letter.custom_minimum_size = Vector2(150, 0)
	_letter.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_letter)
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
	var origin := ((size - PAGE) / 2.0).floor()
	var t := now()
	var mid := origin + PAGE / 2.0
	_letter.position = (mid + Vector2(-75, 60)).round()
	_letter.modulate.a = 0.0 if _ending else clampf((t - LETTER - 0.4) / 0.3, 0.0, 1.0) * (1.0 - clampf((t - _warning_at()) / FADE, 0.0, 1.0))
	_letter.visible = _letter.modulate.a > 0.0
	_warning.position = origin + Vector2(2, 206)
	_warning.reset_size()
	_go.position = Vector2(roundf(size.x / 2.0 - _go.size.x / 2.0), minf(_warning.position.y + _warning.size.y + 6.0, size.y - _go.size.y - 4.0))
	_warning.modulate.a = 0.0 if _ending else clampf((t - _warning_at()) / FADE, 0.0, 1.0)
	_warning.visible = _warning.modulate.a > 0.0
	if _ending:
		_go.position.y = size.y - _go.size.y - 8.0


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
	var origin := ((size - PAGE) / 2.0).floor()
	var t := now()
	if not _ending:
		_draw_mail(origin, t, 1.0)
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
func _draw_mail(origin: Vector2, t: float, alpha: float) -> void:
	var mid := origin + PAGE / 2.0
	_word(tr("Winga mail for Sinoi"), Vector2(mid.x, origin.y + 40), 10, Color("8fd3ff", alpha * clampf(t / 0.5, 0.0, 1.0)), Color("181425", alpha), true)
	# The envelope: in the Winga's claws, then dropped to the middle, growing.
	var env_size := Vector2(12, 8)
	var env_at := Vector2.ZERO
	var winga := Sheet.open(ART + "winga_mail")
	var bird := Vector2.ZERO
	if t < FLY_IN:
		var k := ease(t / FLY_IN, -2.0)
		bird = Vector2(lerpf(size.x + 20.0, mid.x - 20.0, k), mid.y - 40.0 + sin(t * 9.0) * 2.0)
	elif t < DROP + 1.0:
		var k := (t - FLY_IN) / 1.0
		bird = Vector2(mid.x - 20.0 - k * 120.0, mid.y - 40.0 - k * 90.0 + sin(t * 9.0) * 2.0)
	if t < FLY_IN:
		env_at = bird + Vector2(11, 20)
	else:
		var k := clampf((t - FLY_IN) / (DROP - FLY_IN), 0.0, 1.0)
		env_size = env_size.lerp(Vector2(64, 42), ease(k, -1.6))
		env_at = (Vector2(mid.x - 20.0 + 11.0, mid.y - 20.0)).lerp(mid - env_size / 2.0, ease(k, -1.6))
	if winga != null and bird != Vector2.ZERO and (t < FLY_IN or t < DROP + 1.0):
		var frame := winga.frame_at("fly", t)
		if t < FLY_IN:
			draw_texture_rect_region(winga.texture, Rect2(bird, winga.size), winga.frames[frame], Color(1, 1, 1, alpha))
		else:
			# Letter dropped: the bird without it (its letter is the one below).
			draw_texture_rect_region(winga.texture, Rect2(bird, Vector2(winga.size.x, 19)), Rect2(winga.frames[frame].position, Vector2(winga.size.x, 19)), Color(1, 1, 1, alpha))
	if t < LETTER:
		_envelope(Rect2(env_at, env_size).abs(), clampf((t - OPEN) / (LETTER - OPEN), 0.0, 1.0), alpha)
	else:
		# The letter, unfolded.
		var k := clampf((t - LETTER) / 0.4, 0.0, 1.0)
		var paper := Rect2(mid - Vector2(76, 56) * (0.5 + 0.5 * k), Vector2(152, 112) * (0.5 + 0.5 * k))
		draw_rect(paper, Color(0.92, 0.83, 0.67, alpha))
		draw_rect(paper, Color("733e39", alpha), false, 1.0)
		if k >= 1.0:
			_drawing(paper, alpha)
			draw_circle(paper.end - Vector2(9, 9), 4, Color("181425", alpha))   # their mark


## The letter is the sharks' drawing: the loan shark standing over Itanema's
## bed while she sleeps, in charcoal (issue #274; it was the taking, #276,
## which is now the game over screen's). Sinoi can't read.
## Art: taken/letter_threat (tools/mock_art.py).
func _drawing(paper: Rect2, alpha: float) -> void:
	var tex := _sketch
	if tex == null:
		return
	var at := (paper.position + (paper.size - tex.get_size()) / 2.0 - Vector2(0, 2)).round()
	draw_texture(tex, at, Color(1, 1, 1, alpha))


## A blue Winga mail with its black Forway seal; `open` 0..1 lifts the flap
## and slides the letter out.
func _envelope(r: Rect2, open: float, alpha: float) -> void:
	r = Rect2(r.position.round(), r.size.round())
	if open > 0.0:
		var paper_h := r.size.y * 0.9 * open
		draw_rect(Rect2(r.position.x + 3, r.position.y - paper_h + 4, r.size.x - 6, paper_h), Color(0.92, 0.83, 0.67, alpha))
	draw_rect(r, Color("0099db", alpha))
	draw_rect(r, Color("124e89", alpha), false, 1.0)
	var a := r.position
	var b := r.position + Vector2(r.size.x, 0)
	var tip := r.position + Vector2(r.size.x / 2.0, r.size.y * (0.55 - 1.1 * open))
	draw_colored_polygon(PackedVector2Array([a, b, tip]), Color("124e89", alpha))
	if open < 0.3:
		draw_circle(r.position + Vector2(r.size.x / 2.0, r.size.y * 0.55), maxf(r.size.y * 0.12, 1.0), Color("181425", alpha))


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
