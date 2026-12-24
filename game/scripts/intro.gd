extends Control
## Play's webcomic intro (issue #57): the morning Sinoi goes fishing, in four
## panels that appear one after another. 1 (top): asleep, snoring. 2 (left):
## waking up. 3 (right of 2): the Steen stick goes in. 4 (bottom): he grabs
## his rod. Then the world map.
##
## Tap to bring the next panel in sooner (or to go on once all four are in);
## Skip goes straight on. The words are drawn here, not in the art, so they
## translate. The panels are Aseprite sheets in assets/placeholder/intro/.

const NEXT_SCENE := "res://scenes/play_map.tscn"
const ART := "res://assets/placeholder/intro/"
const PAGE := Vector2(180, 292)
## When each panel comes in (seconds), and how long the last one stays.
const TIMES := [0.3, 2.4, 4.3, 6.4]
const HOLD := 2.6
const FADE := 0.45

## [sheet, tag, top-left on the page]
var _panels := [
	["intro_1_sleep", "sleep", Vector2(2, 2)],
	["intro_2_wake", "wake", Vector2(2, 102)],
	["intro_3_steen", "steen", Vector2(92, 102)],
	["intro_4_rod", "rod", Vector2(2, 196)],
]
## A wide window is too short for the page: two rows of two, read the same way.
const WIDE_PAGE := Vector2(270, 200)
const WIDE_AT := [Vector2(2, 2), Vector2(182, 5), Vector2(2, 105), Vector2(92, 102)]
var _time := 0.0
var _shift := 0.0          # taps pull the timeline forward
var _leaving := false
var _font: Font
var _cued := 0             # panels whose sound has played


func _ready() -> void:
	theme = UiTheme.build()
	_font = get_theme_default_font()
	var skip := UiParts.small_button(tr("Skip"), finish)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	# Grows to the left to fit the word in every language (issue #28: German "Überspringen").
	skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	skip.offset_left = -34
	skip.offset_right = -2
	skip.offset_top = 2
	skip.offset_bottom = 15
	skip.set_meta("no_pad_focus", true)   # A turns the page, as a tap does; B skips
	add_child(skip)


func _process(delta: float) -> void:
	_time += delta
	if now() >= TIMES[-1] + HOLD:
		finish()
	queue_redraw()


## The intro's clock, taps included.
func now() -> float:
	return _time + _shift


## How many panels are in (fully or fading in).
func shown() -> int:
	var n := 0
	for t in TIMES:
		if now() >= t:
			n += 1
	return n


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


## A tap: the next panel now, or on to the map once all four are in.
func advance() -> void:
	var n := shown()
	if n < TIMES.size():
		_shift = TIMES[n] - _time
	elif now() >= TIMES[-1] + FADE:
		finish()


## The legend (issue #537).
func prompts() -> Array:
	return [["ui_accept", tr("Next")], ["ui_cancel", tr("Hold to skip")]]


## A controller's B (or Esc) has to be held to skip (PadInput).
func holds_back() -> bool:
	return true


## Back skips the intro, like Skip (BackNav, issue #108).
func go_back() -> bool:
	finish()
	return true


func finish() -> void:
	if _leaving:
		return
	_leaving = true
	# Debug › Story (issue #322): back to Debug, and the save stays as it was.
	if StoryPreview.active:
		StoryPreview.done(get_tree())
		return
	# Looked up by path so the script loads in the headless tests too.
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		# A game that never pressed Play (Debug › Intro) starts here as a new
		# one: 25 pearls, day 1 (issue #135). Play has already done this when
		# it opened the intro, so nothing changes then.
		if not bool(save.data.get("play", {}).get("intro_seen", false)):
			Trip.begin_game(save.data)
		save.data.play.intro_seen = true
		save.save_local()
	if is_inside_tree():
		get_tree().change_scene_to_file(NEXT_SCENE)


## Where panel `i` goes on a screen of `view`: the page in its middle.
func panel_at(i: int, view: Vector2) -> Vector2:
	if ScreenFit.landscape(view):
		return ((view - WIDE_PAGE) / 2.0).floor() + WIDE_AT[i]
	return ((view - PAGE) / 2.0).floor() + _panels[i][2]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("181425"))
	for i in _panels.size():
		var since: float = now() - TIMES[i]
		if since < 0.0:
			continue
		var fade := clampf(since / FADE, 0.0, 1.0)
		var sheet := Sheet.open(ART + str(_panels[i][0]))
		if sheet == null:
			continue
		var at: Vector2 = panel_at(i, size) + Vector2(0, roundf((1.0 - fade) * 6.0))
		var box := Rect2(at, sheet.size)
		draw_rect(box.grow(1), Color(0.95, 0.89, 0.7, fade))
		draw_texture_rect_region(sheet.texture, box, sheet.frames[sheet.frame_at(str(_panels[i][1]), since)], Color(1, 1, 1, fade))
		_draw_words(i, box, since, fade)
		if _cued < i + 1:
			_cued = i + 1
			Sound.play(["snore", "yawn", "pack", "reel"][i])


## The panel's words: drawn by the game, so they translate.
func _draw_words(i: int, box: Rect2, since: float, fade: float) -> void:
	var ink := Color("181425", fade)
	match i:
		0:
			# Snores drift up from his mouth.
			for k in 3:
				var t := fposmod(since * 0.6 + k / 3.0, 1.0)
				var at := box.position + Vector2(40 + t * 18 + k * 6, 44 - t * 26)
				_word(tr("z") if k < 2 else tr("Z"), at, 7 + k, Color(1, 1, 1, fade * (1.0 - t)), ink)
		1:
			if since > 0.35 and since < 1.6:
				_word(tr("*yawn*"), box.position + Vector2(52, 14), 7, Color("fee761", fade), ink)
		2:
			if since > 1.0:
				_word(tr("*chew*"), box.position + Vector2(48, 82), 7, Color("ffffff", fade), ink)
		3:
			if since > 0.7:
				_word(tr("Time to fish."), box.position + Vector2(8, 12), 8, Color("ffffff", fade), ink)


func _word(text: String, at: Vector2, font_size: int, color: Color, outline: Color) -> void:
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, outline)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
