class_name ForwayCard
extends Control
## Forway's debt card (issue #476; Deovandski, 2026-12-10: "We need a forway
## debt status as well, so reduce the loan shark warning on top right and have
## the forway below it"): while Sinoi owes Forway, a small card under the
## loan sharks' danger card (DangerBar), the same size, with a Forway guard
## under a meter of what he owes against the limit where Forway calls the debt
## in (ForwayDebt.limit, 3x what he borrowed): green, then orange past the
## notice (2x), then red. Its edge is gold, orange once Forway's notice has
## come, and a pulsing red once Forway has called the debt in (issue #327).
## Along its bottom, what he owes and the days left once the notice has come
## ("!" once called in), as the shark card shows its own (issue #476).
## Tapping or holding it says where the loan stands.
##
##   var card := ForwayCard.new()
##   add_child(card)
##   card.refresh(SaveManager.data)
##   TopRight.place(self, top, [[danger, card]])

const W := DangerBar.W
const H := DangerBar.H
const BAR := DangerBar.BAR
const GUARD := "res://assets/placeholder/characters/forway_guard"

var _fill := 0.0
var _warn := 2.0 / 3.0
var _state := ""
var _guard: Sheet
var _t := 0.0
var _owed := ""
var _days := ""


func _init() -> void:
	anchor_left = 1.0
	anchor_right = 1.0
	offset_right = -2
	offset_left = -2 - W
	place_at(19)
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_meta("pad_focus", true)   # a controller can focus it and press A (PadInput, #520)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	Explain.attach(self, func() -> Dictionary: return explain(SaveManager.data))


func _ready() -> void:
	_guard = Sheet.open(GUARD)


## Puts the card's top `y` pixels down from the top of the screen, `right`
## pixels in from its right edge (#808: the loan cards side by side).
func place_at(y: float, right := 2.0) -> void:
	offset_top = y
	offset_bottom = y + H
	offset_right = -right
	offset_left = -right - W


func refresh(save: Dictionary) -> void:
	var owed := Loans.forway_owed(save)
	visible = owed > 0
	if not visible:
		return
	_state = ForwayDebt.state(save)
	# What he owes and, once Forway's notice has come, the days left to pay
	# something (issue #476: the cards carry the debt, not Sinoi's status).
	_owed = DangerBar.short(owed)
	_days = ("%dd" % maxi(ForwayDebt.days_left(save), 0)) if _state == ForwayDebt.WARNED else ("!" if _state == ForwayDebt.DEFAULT else "")
	var limit := maxf(float(ForwayDebt.limit(save)), 1.0)
	_fill = clampf(owed / limit, 0.04, 1.0)
	var r := ForwayDebt.rules()
	_warn = float(r.get("warn_times", 2.0)) / float(r.get("default_times", 3.0))
	queue_redraw()


## What the card says, in plain words: what he owes, Forway's cut, and the
## notice or the flagged badge.
static func explain(save: Dictionary) -> Dictionary:
	var lines: Array[String] = []
	match ForwayDebt.state(save):
		ForwayDebt.DEFAULT:
			lines.append(TranslationServer.translate("Your badge is flagged."))
		ForwayDebt.WARNED:
			lines.append(TranslationServer.translate("Pay something within %d days, or Forway calls the debt in.") % maxi(ForwayDebt.days_left(save), 0))
	lines.append(TranslationServer.translate("Forway takes %d%% of everything you sell or hand in until the loan is paid. Pay at any Forway embassy.") % roundi(Loans.garnish_share(save) * 100.0))
	var out := {"title": TranslationServer.translate("Forway embassy"), "money": [TranslationServer.translate("Owe Forway %s"), [Loans.forway_owed(save)]], "text": " ".join(lines), "icon": HudIcons.icon("embassy")}
	return out


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		ExplainDialog.show_for(self, explain(SaveManager.data))
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), DangerBar.BG)
	var edge := Color("ffd166")
	match _state:
		ForwayDebt.WARNED:
			edge = Color("f77622")
		ForwayDebt.DEFAULT:
			edge = Color(0.9, 0.23, 0.27, 0.75 + 0.25 * sin(Time.get_ticks_msec() / 250.0))
	# The guard at the desk, writing (the 64 x 48 frame, his head in view).
	if _guard != null:
		var at := Vector2(floorf(size.x / 2.0) - 32.0, BAR.end.y - 2.0)
		var clip := Rect2(Vector2(1, BAR.end.y + 1), Vector2(size.x - 2, size.y - BAR.end.y - DangerBar.BAND - 2))
		_guard.draw_clipped(self, _guard.frame_at("idle", _t), at, clip)
	var tone := Color("e43b44") if _state != "" else Color("f77622")
	DangerBar.draw_numbers(self, size, _owed, _days, tone, tone)
	draw_rect(Rect2(Vector2.ZERO, size), edge, false, 1.0)
	_draw_meter(BAR)


## What he owes against the limit, from the start edge (the right in Arabic).
func _draw_meter(r: Rect2) -> void:
	var rtl := is_layout_rtl()
	var fill_rect := func(from: float, to: float, color: Color) -> void:
		var a := r.position.x + 1 + (r.size.x - 2) * from
		var b := r.position.x + 1 + (r.size.x - 2) * to
		if rtl:
			var w := r.position.x * 2 + r.size.x
			var na := w - b
			b = w - a
			a = na
		draw_rect(Rect2(a, r.position.y + 1, b - a, r.size.y - 2), color)
	draw_rect(r, Color("1a0a10"))
	fill_rect.call(0.0, _warn, Color(0.39, 0.78, 0.3, 0.18))
	fill_rect.call(_warn, 1.0, Color(0.97, 0.46, 0.13, 0.18))
	if _state == ForwayDebt.DEFAULT:
		fill_rect.call(0.0, 1.0, Color("e43b44"))
	else:
		fill_rect.call(0.0, minf(_fill, _warn), Color("63c74d"))
		if _fill > _warn:
			fill_rect.call(_warn, _fill, Color("f77622"))
	draw_rect(r, Color("181425"), false, 1.0)
	var x: float = r.position.x + 1 + (r.size.x - 2) * (1.0 - _warn if rtl else _warn)
	draw_line(Vector2(x, r.position.y), Vector2(x, r.end.y), Color("181425"), 1.0)
