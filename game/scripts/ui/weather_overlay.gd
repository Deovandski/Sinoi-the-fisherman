class_name WeatherOverlay
extends Control
## The weather over a scene (issue #145): rain streaks, a darker storm with
## the odd flash, drifting fog bands, a grey cloudy tint; nothing when it's
## clear. It never takes touches. Set `kind` and, if it should stop above
## something (the fight box), `bottom` (local y; 0 = to the bottom) or
## `bottom_from`, a Callable asked every frame (for layouts that move).
##
##   var sky := WeatherOverlay.new()
##   sky.set_anchors_preset(Control.PRESET_FULL_RECT)
##   sky.kind = Weather.at(day, place)
##   add_child(sky)

var kind := "clear":
	set(value):
		kind = value
		queue_redraw()
var bottom := 0.0
var bottom_from := Callable()

var _t := 0.0
var _flash := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 7


func _process(delta: float) -> void:
	if kind == "clear":
		return
	_t += delta
	if kind == "storm":
		_flash = maxf(_flash - delta * 3.0, 0.0)
		if _rng.randf() < delta * 0.12:
			_flash = 1.0
	queue_redraw()


func _draw() -> void:
	var b := float(bottom_from.call()) if bottom_from.is_valid() else bottom
	var h := clampf(b, 0.0, size.y) if b > 0.0 else size.y
	var w := size.x
	match kind:
		"cloudy":
			draw_rect(Rect2(0, 0, w, h), Color(0.55, 0.6, 0.68, 0.18))
		"rain", "storm":
			var heavy := kind == "storm"
			draw_rect(Rect2(0, 0, w, h), Color(0.1, 0.14, 0.24, 0.38 if heavy else 0.2))
			var drops := 70 if heavy else 40
			var speed := 220.0 if heavy else 160.0
			for i in drops:
				var x0 := fposmod(float(i * 37 % 211) * w / 211.0 + _t * 30.0, w + 20.0) - 10.0
				var y0 := fposmod(float(i * 53 % 197) * h / 197.0 + _t * speed, h)
				var len := 7.0 if heavy else 5.0
				draw_line(Vector2(x0, y0), Vector2(x0 - 2.0, y0 + len), Color(0.62, 0.76, 0.9, 0.55), 1.0)
			if heavy and _flash > 0.0:
				draw_rect(Rect2(0, 0, w, h), Color(1, 1, 1, 0.35 * _flash))
		"fog":
			draw_rect(Rect2(0, 0, w, h), Color(0.8, 0.84, 0.88, 0.25))
			for i in 5:
				var y := h * (0.2 + 0.15 * i)
				var x := fposmod(_t * (6.0 + i * 2.0) + i * 40.0, w + 80.0) - 80.0
				draw_rect(Rect2(x, y, 90.0, 6.0), Color(0.9, 0.92, 0.95, 0.22))
				draw_rect(Rect2(x - w * 0.6, y + 3.0, 70.0, 4.0), Color(0.9, 0.92, 0.95, 0.16))
