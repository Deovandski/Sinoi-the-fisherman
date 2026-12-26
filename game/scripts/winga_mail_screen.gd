class_name WingaMailScreen
extends Control
## Winga mail between Sinoi and a loan shark (issue #399; Deovandski,
## 2026-12-06). Two ways in:
##
## "send" (from the loan sharks' screen, at a Forway embassy): Sinoi
## scribbles on a sheet of paper at a crate; the paper fills the screen: a
## rough sketch of Sinoi crying, his hands clasped in front of him, since he
## can't write; it slides into the blue envelope, the flap shuts, and a
## Winga swoops in, takes it in its claws and flies off with it. The
## sharks' Winga mail (itanema.gd) run backwards. Then: an answer in about
## so many days.
##
## "reply" (the next time Sinoi's on the map after the answer has come back,
## play_map.gd): the Winga flies in and drops the mail, it opens, and the
## letter is a thumbs up or a thumbs down. Then what it means: more days and
## a bigger debt, or no.
##
## Tap to hurry it along; Skip and back jump to the end. The words are drawn
## by the game, not the art, so they translate. Debug › Story plays all
## three without touching the save (StoryPreview modes "send", "yes", "no").
##
##   WingaMailScreen.start(self, "send", "freeish")   # from a screen
##   WingaMailScreen.start(self, "reply", "freeish")

const SCENE := "res://scenes/winga_mail.tscn"
const MAP := "res://scenes/play_map.tscn"

## Send: scribbling, the paper, the drawing, into the envelope, the Winga.
const SCRIBBLE := 2.2
const PAPER_UP := 2.6
const SKETCH := 4.6
const SEALED := 5.6
const FLOWN := 7.4
## Reply: the Winga flies in, drops it, it opens, the letter.
const FLY_IN := 1.6
const DROP := 2.4
const OPEN := 3.2
const LETTER := 4.0
const WORDS_AFTER := 1.2   # the words, after the letter or the Winga
const FADE := 0.45

static var next_mode := "send"
static var next_region := ""

var mode := "send"
var region := ""
var _time := 0.0
var _shift := 0.0
var _font: Font
var _go: Button
var _skip: Button
var _words: PanelContainer
var _words_box: VBoxContainer
var _drawing: Texture2D
var _ok := false
var _cued := {}
var _sent := {}      # the plea, once sent (send)
var _answer := {}    # the shark's answer, once opened (reply)


## Opens the Winga mail screen from `from` for a region's shark.
static func start(from: Node, p_mode: String, p_region: String) -> void:
	next_mode = p_mode
	next_region = p_region
	from.get_tree().change_scene_to_file(SCENE)


func _ready() -> void:
	theme = UiTheme.build()
	_font = get_theme_default_font()
	mode = next_mode
	region = next_region
	var save: Dictionary = SaveManager.data
	if StoryPreview.active:   # Debug › Story (issue #322): nothing is saved
		mode = "send" if StoryPreview.mode == "send" else "reply"
		_ok = StoryPreview.mode == "yes"
		region = "freeish"
	elif mode == "send":
		_sent = Loans.send_plea(save, region, str(save.get("location", "")))
		SaveManager.save_local()
	else:
		_answer = Loans.open_reply(save, region)
		_ok = bool(_answer.get("ok", false))
		SaveManager.save_local()
	_drawing = WingaMailArt.drawing("letter_plea" if mode == "send" else ("letter_yes" if _ok else "letter_no"))
	Sound.stop_music()
	_skip = UiParts.small_button(tr("Skip"), skip)
	_skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_skip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_skip.offset_left = -34
	_skip.offset_right = -2
	_skip.offset_top = 2
	_skip.offset_bottom = 15
	_skip.set_meta("no_pad_focus", true)   # A goes on to the next beat, as a tap does; B skips
	add_child(_skip)
	_words = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.1, 0.16, 0.95)
	style.border_color = Color("8fd3ff")
	style.set_border_width_all(1)
	style.set_content_margin_all(5)
	_words.add_theme_stylebox_override("panel", style)
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	_words_box = VBoxContainer.new()
	_words_box.add_theme_constant_override("separation", 3)
	_words.add_child(_words_box)
	_fill_words(save)
	_go = UiParts.button(tr("Go on"), finish)
	_go.custom_minimum_size.x = 100
	_go.visible = false
	add_child(_go)
	_place_words()


## What the mail did, in words, under the picture.
func _fill_words(save: Dictionary) -> void:
	var shark := tr("%s's loan shark") % Loans.region_name(region)
	if mode == "send":
		var days := int(_sent.get("arrives", 0)) - int(_sent.get("sent", 0)) if not _sent.is_empty() else Loans.reply_days(str(save.get("location", "Sanbi")), region, save)
		_words_box.add_child(UiParts.paragraph(tr("Winga mail sent to %s.") % shark, 8, Color("8fd3ff")))
		_words_box.add_child(UiParts.paragraph(tr_n("An answer should fly back in about %d day.", "An answer should fly back in about %d days.", days) % days, 7, Color("eef6fa")))
		return
	if not _ok:
		_words_box.add_child(UiParts.paragraph(tr("%s said no.") % shark, 8, Color("e43b44")))
		_words_box.add_child(UiParts.paragraph(tr("The loan is due when it was."), 7, Color("c0cbdc")))
		return
	var days := int(_answer.get("days", int(Loans.config().get("plea", {}).get("extend", 5))))
	_words_box.add_child(UiParts.paragraph(tr("%s gave Sinoi more time.") % shark, 8, Color("63c74d")))
	if StoryPreview.active or days > 0:
		_words_box.add_child(UiParts.paragraph(tr_n("%d more day to pay.", "%d more days to pay.", days) % days, 7, Color("eef6fa")))
		var added := int(_answer.get("added", 10))
		var more := Money.text(tr("But the debt went up by %s."), [added], 7, Color("ffd166"), false)
		more.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_words_box.add_child(more)
	else:
		_words_box.add_child(UiParts.paragraph(tr("Sinoi had already paid him."), 7, Color("c0cbdc")))


func _process(delta: float) -> void:
	_time += delta
	if now() >= _words_at() + FADE and not _go.visible:
		_go.visible = true
		_skip.visible = false
	_cue()
	_place_words()
	queue_redraw()


func now() -> float:
	return _time + _shift


func _words_at() -> float:
	return (FLOWN if mode == "send" else LETTER) + WORDS_AFTER


func _place_words() -> void:
	var w := minf(size.x - 8.0, 176.0)
	_words.custom_minimum_size = Vector2(w, 0)
	_words.reset_size()
	_go.reset_size()
	# Under the letter, or on a wide screen beside it (white paper chapter
	# 16, "Story"); a mail just sent has left the middle empty.
	var beside := _beside()
	_words.position = Vector2(roundf((size.x - _words.size.x) / 2.0), roundf(size.y / 2.0 + 40.0))
	if beside:
		_words.position = Vector2(roundf(size.x / 2.0 + (size.x / 2.0 - _words.size.x) / 2.0), roundf((size.y - _words.size.y - _go.size.y - 6.0) / 2.0))
	elif ScreenFit.landscape(size):
		_words.position.y = roundf((size.y - _words.size.y - _go.size.y - 6.0) / 2.0)
	_words.modulate.a = clampf((now() - _words_at()) / FADE, 0.0, 1.0)
	_words.visible = _words.modulate.a > 0.0
	_go.position = Vector2(roundf(_words.position.x + (_words.size.x - _go.size.x) / 2.0), minf(_words.position.y + _words.size.y + 6.0, size.y - _go.size.y - 4.0))


## The shark's answer on a wide screen: the letter on the left, the words on
## the right.
func _beside() -> bool:
	return mode != "send" and ScreenFit.landscape(size)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()
		accept_event()


## A tap: on to the next beat.
func advance() -> void:
	var beats: Array = [SCRIBBLE, PAPER_UP, SKETCH, SEALED, _words_at()] if mode == "send" else [OPEN, LETTER, _words_at()]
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


func skip() -> void:
	if now() < _words_at():
		_shift += _words_at() - now()
	else:
		finish()


func go_back() -> bool:
	skip()
	return true


func finish() -> void:
	if not is_inside_tree():
		return
	if StoryPreview.active:
		StoryPreview.done(get_tree())
		return
	get_tree().change_scene_to_file(MAP)


func _cue() -> void:
	var beats: Array = [["pack", 0.2], ["pack", 1.2], ["coin", SKETCH + 0.3], ["travel", SEALED]] if mode == "send" else [["travel", 0.1], ["coin", DROP], ["pack", OPEN]]
	for i in beats.size():
		var beat: Array = beats[i]
		if now() >= float(beat[1]) and not _cued.has(i):
			_cued[i] = true
			Sound.play(str(beat[0]))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("181425"))
	var mid := (size / 2.0 - Vector2(0, 24)).floor()
	if _beside():
		mid = Vector2(size.x / 4.0 + 8.0, size.y / 2.0).floor()
	if mode == "send":
		_draw_send(mid, now())
	else:
		_draw_reply(mid, now())


## Sinoi scribbles; the paper comes up with his drawing on it; it slides into
## the envelope; the Winga takes it away.
func _draw_send(mid: Vector2, t: float) -> void:
	if t < PAPER_UP:
		var sinoi := Sheet.open("res://assets/placeholder/characters/sinoi_react")
		if sinoi != null:
			var fade := clampf((PAPER_UP - t) / 0.3, 0.0, 1.0)
			# Twice the size (whole pixels), so the scribbling reads on a phone.
			var big := sinoi.size * 2.0
			var at := (mid - big / 2.0).round()
			var frame: Rect2 = sinoi.frames[sinoi.frame_at("scribble", t)]
			draw_texture_rect_region(sinoi.texture, Rect2(at, big), frame, Color(1, 1, 1, fade))
		if t < SCRIBBLE:
			_word(tr("*scribble scribble*"), mid + Vector2(0, 62), 8, Color("eef6fa", clampf(t / 0.4, 0.0, 1.0)), Color("181425"), true)
	if t >= SCRIBBLE and t < SKETCH:
		# The paper rises from the crate and opens out with his drawing.
		var k := clampf((t - SCRIBBLE) / (PAPER_UP - SCRIBBLE), 0.0, 1.0)
		WingaMailArt.paper(self, mid.lerp(mid, k), k, _drawing, clampf(k * 2.0, 0.0, 1.0), false)
	elif t >= SKETCH and t < SEALED:
		# Folded into the envelope: the letter slides in, the flap shuts.
		var k := clampf((t - SKETCH) / (SEALED - SKETCH), 0.0, 1.0)
		var env := Vector2(64, 42).lerp(Vector2(12, 8), ease(clampf(k * 1.6 - 0.6, 0.0, 1.0), 1.6))
		WingaMailArt.envelope(self, Rect2(mid - env / 2.0, env), 1.0 - clampf(k * 1.6, 0.0, 1.0), 1.0)
	elif t >= SEALED:
		# The Winga swoops in from the left, takes it, and flies off.
		var env := Vector2(12, 8)
		var pick := mid - WingaMailArt.CLAWS - env / 2.0
		var k := clampf((t - SEALED) / (FLOWN - SEALED), 0.0, 1.0)
		var bird := Vector2.ZERO
		if k < 0.45:
			bird = Vector2(lerpf(-30.0, pick.x, ease(k / 0.45, -2.0)), pick.y - 30.0 * (1.0 - ease(k / 0.45, -2.0)))
			WingaMailArt.envelope(self, Rect2(mid - env / 2.0, env), 0.0, 1.0)
			WingaMailArt.bird(self, bird + Vector2(0, sin(t * 9.0) * 2.0), t, 1.0, false, true)
		else:
			var j := (k - 0.45) / 0.55
			bird = pick + Vector2(j * 140.0, -j * 110.0)
			WingaMailArt.bird(self, bird + Vector2(0, sin(t * 9.0) * 2.0), t, 1.0, true, true)


## The shark's answer: the Winga mail flies in, drops, opens; the letter.
func _draw_reply(mid: Vector2, t: float) -> void:
	_word(tr("Winga mail for Sinoi"), Vector2(mid.x, mid.y - 70.0), 10, Color("8fd3ff", clampf(t / 0.5, 0.0, 1.0)), Color("181425"), true)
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
		WingaMailArt.bird(self, bird, t, 1.0, t < FLY_IN)
	if t < LETTER:
		WingaMailArt.envelope(self, Rect2(env_at, env_size).abs(), clampf((t - OPEN) / (LETTER - OPEN), 0.0, 1.0), 1.0)
	else:
		WingaMailArt.paper(self, mid, (t - LETTER) / 0.4, _drawing)


func _word(text: String, at: Vector2, font_size: int, color: Color, outline: Color, centred := false) -> void:
	if centred:
		at.x -= _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, outline)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
