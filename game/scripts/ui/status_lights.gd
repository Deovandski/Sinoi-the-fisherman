class_name StatusLights
extends Control
## Three LEDs in a column, one lit (issue #75): AI, Illustrator WIP, Done!
## Shows where a piece of art or sound stands (AssetStatus). With `compact`
## it's a single small LED in the lit state's colour, for tiles and rows.
##
##   var lights := StatusLights.new()
##   lights.state = AssetStatus.state("characters/sinoi")   # "ai", "wip", "done"
##   box.add_child(lights)
##
## Music and sound effects name the rows their own way (issue #249):
##   lights.labels = StatusLights.music_labels()   # AI, Deo Review, Suno (AI)
##   lights.labels = StatusLights.sfx_labels()     # AI, Deo Review, TBD

const COLORS := {"ai": Color("feae34"), "wip": Color("2ce8f5"), "done": Color("63c74d")}
const OFF := Color("2a3346")
const LED := 3.0
const ROW := 9.0

var state := "ai":
	set(value):
		state = value if COLORS.has(value) else "ai"
		queue_redraw()
## The rows' names, by state ({} for AI, Illustrator WIP, Done!).
var labels := {}:
	set(value):
		labels = value
		queue_redraw()
var compact := false:
	set(value):
		compact = value
		update_minimum_size()
		queue_redraw()


func _init(p_state := "ai", p_compact := false) -> void:
	state = p_state
	compact = p_compact
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Music (issue #249; Deo, 2026-12-04): his tracks are made with Suno, and
## reviewing them is on him, not an illustrator.
static func music_labels() -> Dictionary:
	return {"ai": TranslationServer.translate("AI"), "wip": TranslationServer.translate("Deo Review"), "done": TranslationServer.translate("Suno (AI)")}


## Sound effects (issue #249): where the final ones come from is still to be decided.
static func sfx_labels() -> Dictionary:
	return {"ai": TranslationServer.translate("AI"), "wip": TranslationServer.translate("Deo Review"), "done": TranslationServer.translate("TBD")}


## A row's name: this light's own, or the art's.
func name_of(s: String) -> String:
	return str(labels.get(s, label_of(s)))


static func label_of(s: String) -> String:
	match s:
		"wip":
			return TranslationServer.translate("Illustrator WIP")
		"done":
			return TranslationServer.translate("Done!")
	return TranslationServer.translate("AI")


func _get_minimum_size() -> Vector2:
	return Vector2(LED * 2 + 2, LED * 2 + 2) if compact else Vector2(70, ROW * 3 + 2)


func _draw() -> void:
	if compact:
		_led(Vector2(LED + 1, LED + 1), COLORS[state], true)
		return
	var font := get_theme_default_font()
	for i in AssetStatus.STATES.size():
		var s: String = AssetStatus.STATES[i]
		var lit := s == state
		var y := 1.0 + i * ROW + ROW / 2.0
		_led(Vector2(LED + 2, y), COLORS[s], lit)
		var c := Color("eef6fa") if lit else Color("5a6988")
		# A label too long for the space ends in "…" (issue #28: German, Arabic).
		var line := TextLine.new()
		line.add_string(name_of(s), font, 7)
		line.width = maxf(size.x - (LED * 2 + 6), 8.0)
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.draw(get_canvas_item(), Vector2(LED * 2 + 6, y - line.get_size().y / 2.0), c)


func _led(at: Vector2, c: Color, lit: bool) -> void:
	if lit:
		draw_circle(at, LED + 1.5, Color(c, 0.3))      # glow
		draw_circle(at, LED, c)
		draw_circle(at + Vector2(-1, -1), 1.0, Color(1, 1, 1, 0.8))
	else:
		draw_circle(at, LED, OFF)
		draw_arc(at, LED, 0, TAU, 12, Color(c, 0.35), 1.0)
