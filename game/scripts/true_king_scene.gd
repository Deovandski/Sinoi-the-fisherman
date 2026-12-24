class_name TrueKingScene
extends Control
## The True Sanbi King's encounter, as a story scene (issue #690): four
## pictures (game/assets/placeholder/story/true_king_<n>.png, the
## illustrator's first) and the lines of data/true_king.json, a tap (or A) at
## a time. No fight box, nothing to win or lose. The trip screen opens it over
## the water and gives the gift when it ends; Debug › Story plays it on its
## own (scenes/true_king.tscn) and comes back.
##
##   var king := TrueKingScene.open(self)
##   king.finished.connect(func(): ...)

signal finished

const SCENE := "res://scenes/true_king.tscn"
const FRAMES := 4

var _at := 0
var _story: StoryFrame
var _who: Label
var _line: Label
var _next: Button
var _done := false


static func open(host: Node) -> TrueKingScene:
	var scene := TrueKingScene.new()
	host.add_child(scene)
	return scene


static func frame(n: int) -> Texture2D:
	return Art.tex("res://assets/placeholder/story/true_king_%d.png" % clampi(n, 0, FRAMES - 1))


func _ready() -> void:
	add_to_group("closes_on_back")   # back skips to the end (BackNav, issue #108)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.build()
	_story = StoryFrame.new(Color("0b0d1a"))
	add_child(_story)
	_who = UiParts.line("", 9, Color("ffd166"))
	_story.words.add_child(_who)
	_line = UiParts.paragraph("", 8, Color("eef6fa"))
	_line.custom_minimum_size = Vector2(0, 44)
	_story.words.add_child(_line)
	_next = UiParts.button(tr("Go on"), go_on, 9)
	_story.words.add_child(_next)
	move_to_front()
	Sound.music("trouble")   # the endings' dark music (Deovandski, #690: "Yes! Just like the endings")
	Sound.play("splash")
	_show()


func _show() -> void:
	var lines := TrueKing.lines()
	var l: Dictionary = lines[clampi(_at, 0, lines.size() - 1)]
	_story.show_image(frame(int(l.get("frame", 0))))
	match str(l.get("who", "")):
		"king":
			_who.text = tr("True Sanbi King")
			_who.add_theme_color_override("font_color", Color("ffd166"))
		"sinoi":
			_who.text = tr("Sinoi")
			_who.add_theme_color_override("font_color", Color("9fc3d6"))
		_:
			_who.text = ""
	_line.text = tr(str(l.text))
	_next.text = tr("Go on") if _at < lines.size() - 1 else tr("Fish on")


## The next line, or the end.
func go_on() -> void:
	_at += 1
	if _at >= TrueKing.lines().size():
		close()
		return
	if int(TrueKing.lines()[_at].get("frame", 0)) == 2 and int(TrueKing.lines()[_at - 1].get("frame", 0)) != 2:
		Sound.play("splash")
	_show()


## Back skips to the end; the scene ends once either way.
## The strip: A goes on, and B, held, skips to the end (PadInput.hold_left).
func prompts() -> Array:
	return [["ui_accept", _next.text], ["ui_cancel", tr("Hold to skip")]]


func holds_back() -> bool:
	return true


func close() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	if StoryPreview.active:   # Debug › Story (issue #322)
		StoryPreview.done(get_tree())
		return
	queue_free()


func go_back() -> bool:
	close()
	return true
