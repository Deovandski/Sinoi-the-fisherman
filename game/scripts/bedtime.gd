class_name Bedtime
extends Control
## Bedtime (issue #171): every time Sinoi sleeps, he spits his Steen stick
## out, gets into bed and snores. Then the game goes on to wherever the
## night leads (the map, or the sharks' visit, or game over).
##
## One wide panel per place he can sleep (the ids in inns.json: "home", the
## four inn tiers, "rough" for outside), each an Aseprite sheet with the
## tags spit, climb and snore, in assets/placeholder/bedtime/. The words
## ("*ptoo*", the Zzz) are drawn here, not in the art, so they translate;
## the sheet's "mouth" slice says where.
## A tap (or Back) goes straight on; otherwise it goes on after a few snores.
##
##   Bedtime.start(self, Inn.HOME, Trip.scene_after_sleep(outcome))

const SCENE := "res://scenes/bedtime.tscn"
const ART := "res://assets/placeholder/bedtime/bedtime_"
## How long he snores before the night goes on by itself (seconds).
const SNORES := 3.2
const PARTS := ["spit", "climb", "snore"]

## Where he sleeps tonight and the scene after it. Set by start().
static var place := "home"
static var next_scene := "res://scenes/play_map.tscn"
## The inn's own name from the World Lore, when it has one (issue #360).
static var inn_name := ""

var _time := 0.0
var _leaving := false
var _font: Font
var _spat := false
var _snoring := false
var _card: DayReviewCard = null   # the day in review, first (#937)


## Plays the bedtime scene for `id` (where he sleeps), then opens `then`.
## `lore` is the inn's own name, shown instead of its level's.
static func start(from: Node, id: String, then: String, lore := "") -> void:
	place = id
	inn_name = lore
	next_scene = then
	from.get_tree().change_scene_to_file(SCENE)


## The sheet for a place; home's for anything unknown.
static func sheet_for(id: String) -> Sheet:
	if FileAccess.file_exists(ART + id + ".json"):
		return Sheet.open(ART + id)
	return Sheet.open(ART + Inn.HOME)


## The caption under the panel: where he is sleeping.
static func caption(id: String) -> String:
	match id:
		Inn.HOME:
			return TranslationServer.translate("Home in %s") % TranslationServer.translate(Inn.home())
		Inn.ROUGH:
			return TranslationServer.translate("Under the stars")
	if inn_name != "":
		return TranslationServer.translate(inn_name)
	var t := Inn.tier(id)
	return TranslationServer.translate(str(t.get("name", id)))


## When each part starts (seconds) for this sheet: spit, climb, snore.
static func starts(sheet: Sheet) -> Array[float]:
	var out: Array[float] = []
	var t := 0.0
	for part in PARTS:
		out.append(t)
		t += sheet.length(part)
	return out


func _ready() -> void:
	theme = UiTheme.build()
	_font = get_theme_default_font()
	# The day in review comes first (issue #937); the scene waits for it.
	var review := DayLedger.take()
	if not review.is_empty():
		var sm := get_node_or_null("/root/SaveManager")
		# A Debug › Story preview changes nothing: no "Don't show again" there.
		var keep: Dictionary = sm.data if sm != null and next_scene != StoryPreview.BACK else {}
		_card = DayReviewCard.show_for(self, review, keep)
		_card.done.connect(func():
			_card = null
			Sound.play("sleep"))
		return
	Sound.play("sleep")


func _process(delta: float) -> void:
	if _card != null:
		return
	_time += delta
	var sheet := sheet_for(place)
	if sheet != null:
		var at := starts(sheet)
		if not _spat and _time >= at[0] + _spit_time(sheet):
			_spat = true
			Sound.play("spit")
		if not _snoring and _time >= at[2]:
			_snoring = true
			Sound.play("snore")
		if _time >= at[2] + SNORES:
			finish()
	queue_redraw()


## When the stick leaves his mouth: the spit tag's fourth frame.
func _spit_time(sheet: Sheet) -> float:
	var range_: Vector2i = sheet.tags.get("spit", Vector2i.ZERO)
	var t := 0.0
	for i in range(range_.x, mini(range_.x + 3, range_.y + 1)):
		t += sheet.durations[i]
	return t


func _gui_input(event: InputEvent) -> void:
	if _card != null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		finish()
		accept_event()


## The button strip: any button wakes him.
func prompts() -> Array:
	return [] if _card != null else [["ui_accept", tr("Wake up")]]


## Back wakes him up too: there's no going back to the day (BackNav, #108).
func go_back() -> bool:
	finish()
	return true


func finish() -> void:
	if _leaving:
		return
	_leaving = true
	if is_inside_tree():
		get_tree().change_scene_to_file(next_scene)


## Which part is playing and the frame for it.
func _frame(sheet: Sheet) -> Array:
	var at := starts(sheet)
	for i in range(PARTS.size() - 1, -1, -1):
		if _time >= at[i]:
			return [PARTS[i], sheet.frame_at(PARTS[i], _time - at[i], i == PARTS.size() - 1)]
	return [PARTS[0], sheet.frame_at(PARTS[0], 0.0)]


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("181425"))
	var sheet := sheet_for(place)
	if sheet == null:
		return
	# Twice the size where there's room (a wide screen), with the caption under it.
	var zoom := 2.0 if size.x >= sheet.size.x * 2.0 + 4.0 and size.y >= sheet.size.y * 2.0 + 30.0 else 1.0
	var whole := sheet.size * zoom
	var box := Rect2(((size - whole) / 2.0 - Vector2(0, 16.0 if zoom < 2.0 else 10.0)).floor(), whole)
	var fade := clampf(_time / 0.35, 0.0, 1.0)
	draw_rect(box.grow(1), Color(0.95, 0.89, 0.7, fade))
	var now: Array = _frame(sheet)
	draw_texture_rect_region(sheet.texture, box, sheet.frames[now[1]], Color(1, 1, 1, fade))
	var ink := Color("181425")
	var at := starts(sheet)
	var spit_at := at[0] + _spit_time(sheet)
	if _time >= spit_at and _time < spit_at + 0.7:
		var lips := sheet.slice("mouth", sheet.tags.get("spit", Vector2i.ZERO).x + 3)
		_word(tr("*ptoo*"), box.position + lips * zoom + Vector2(-6, -14), 7, Color("fee761"), ink)
	if _time >= at[2]:
		# Snores drift up from his mouth (his head is on the pillow, left).
		var since := _time - at[2]
		var mouth := sheet.slice("mouth", now[1]) + Vector2(0, -4)
		for k in 3:
			var t := fposmod(since * 0.6 + k / 3.0, 1.0)
			var p := box.position + mouth * zoom + Vector2(t * 18 + k * 6, -t * 26)
			_word(tr("z") if k < 2 else tr("Z"), p, 7 + k, Color(1, 1, 1, 1.0 - t), ink)
	var where := caption(place)
	_word(where, Vector2(box.position.x, box.end.y + 14), 8, Color("c0cbdc"), ink)
	if _snoring:
		var hint := tr("Wake up")
		var w := _font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 7).x
		# Under a long inn name rather than over it (issue #360).
		var lower := _font.get_string_size(where, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + w + 6.0 > box.size.x
		_word(hint, Vector2(box.end.x - w, box.end.y + (24 if lower else 14)), 7, Color("8b9bb4"), ink)


func _word(text: String, at: Vector2, font_size: int, color: Color, outline: Color) -> void:
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 2, outline)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
