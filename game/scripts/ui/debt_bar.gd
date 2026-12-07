class_name DebtBar
extends VBoxContainer
## How much of a loan is paid, as a line and a bar (issue #373): first shown
## in the market while Sinoi owes Forway, right under the merchants' hearts.
##
##   var bar := DebtBar.new()
##   add_child(bar)
##   bar.title = tr("Forway takes 70% of every sale")
##   bar.show_debt(paid, owed, would_pay)   # pearls; would_pay: green, 0 for none
##
## The bar's whole is what's been paid plus what's still owed, so the daily
## interest makes the whole longer instead of eating into the share paid.
## Gold is paid; green is what a deal on the counter would pay off now; the
## rest, dark, is still owed. Under it: "Paid X of Y" and, with something on
## the counter, "+Z" in green. It wraps onto two lines when there's no room.

const BAR_H := 5.0
const GOLD := Color("ffd166")
const GREEN := Color("63c74d")
const EMPTY := Color(0.1, 0.08, 0.1)
const EDGE := Color("8a6d3b")

var title := "":
	set(value):
		title = value
		if _title != null:
			_title.text = value

var paid := 0
var owed := 0
var would_pay := 0

var _title: FitLabel
var _bar: Control
var _numbers: HFlowContainer
var _paid_text: MoneyText
var _would_text: MoneyText


func _init() -> void:
	add_theme_constant_override("separation", 1)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_title = UiParts.line(title, 7, GOLD)
	add_child(_title)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(0, BAR_H)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(_draw_bar)
	add_child(_bar)
	_numbers = HFlowContainer.new()
	_numbers.add_theme_constant_override("h_separation", 4)
	_numbers.add_theme_constant_override("v_separation", 0)
	add_child(_numbers)
	_paid_text = Money.text(TranslationServer.translate("Paid %s of %s"), [0, 0], 7, Color("c9dbe4"), false)
	_numbers.add_child(_paid_text)
	_would_text = Money.text(TranslationServer.translate("+%s if you sell"), [0], 7, GREEN, false)
	_numbers.add_child(_would_text)


## Shows `p_paid` of `p_paid + p_owed` paid, and `p_would` more in green.
func show_debt(p_paid: int, p_owed: int, p_would := 0) -> void:
	paid = maxi(p_paid, 0)
	owed = maxi(p_owed, 0)
	would_pay = clampi(p_would, 0, owed)
	_paid_text.set_amounts([paid, paid + owed])
	_would_text.visible = would_pay > 0
	if would_pay > 0:
		_would_text.set_amounts([would_pay])
	_bar.queue_redraw()


## The share of the whole that's paid, and that would be with the deal (0..1).
func shares() -> Vector2:
	var whole := float(paid + owed)
	if whole <= 0.0:
		return Vector2(1.0, 1.0)
	return Vector2(paid / whole, (paid + would_pay) / whole)


func _draw_bar() -> void:
	var r := Rect2(Vector2.ZERO, _bar.size)
	_bar.draw_rect(r, EMPTY)
	var s := shares()
	var w := r.size.x
	var rtl := is_layout_rtl()
	_bar.draw_rect(_part(0.0, s.x, w, rtl), GOLD)
	if s.y > s.x:
		_bar.draw_rect(_part(s.x, s.y, w, rtl), GREEN)
	_bar.draw_rect(r, EDGE, false, 1.0)


## A piece of the bar from share `a` to `b`, filling from the reading side.
func _part(a: float, b: float, w: float, rtl: bool) -> Rect2:
	var x0 := floorf(w * a)
	var x1 := floorf(w * b)
	if rtl:
		return Rect2(w - x1, 0.0, x1 - x0, BAR_H)
	return Rect2(x0, 0.0, x1 - x0, BAR_H)
