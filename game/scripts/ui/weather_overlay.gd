class_name WeatherOverlay
extends Control
## The weather over a scene (issues #145, #160): rain streaks, snowflakes, a darker storm with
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
## Weather that's always here, on top of `kind` (spots.json 'always': the
## fog at Endlessfog, issue #838).
var always: Array = []:
	set(value):
		always = value
		queue_redraw()
var bottom := 0.0
var bottom_from := Callable()
## Holds still (issue #964): the rain, snow, fog and flashes stop where they
## are, behind the fight's intro card. They go on when it's false again.
var still := false

var _t := 0.0
var _flash := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 7


func _process(delta: float) -> void:
	if (kind == "clear" and always.is_empty()) or still:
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
	var kinds := [kind]
	for k in always:
		if not kinds.has(k):
			kinds.append(k)
	for k in kinds:
		_draw_kind(str(k), w, h)


func _draw_kind(k: String, w: float, h: float) -> void:
	match k:
		"cloudy":
			draw_rect(Rect2(0, 0, w, h), Color(0.55, 0.6, 0.68, 0.18))
		"rain", "storm":
			var heavy := k == "storm"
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
		"snow":
			# Slow flakes drifting down (issue #160).
			draw_rect(Rect2(0, 0, w, h), Color(0.75, 0.82, 0.92, 0.16))
			for i in 55:
				var x0 := fposmod(float(i * 41 % 223) * w / 223.0 + sin(_t * 0.8 + i) * 6.0 + _t * 4.0, w)
				var y0 := fposmod(float(i * 67 % 191) * h / 191.0 + _t * (18.0 + float(i % 4) * 5.0), h)
				var r := 1.0 if i % 3 else 2.0
				draw_rect(Rect2(roundf(x0), roundf(y0), r, r), Color(1, 1, 1, 0.85))
		"steam":
			# Not a weather: the Boiling Lake's steam, always on (spots.json
			# 'always', issue #838; Land.md › Endlessboil: "always boiling and
			# generating clouds & mist"). Warm puffs rise off the water and fade.
			draw_rect(Rect2(0, 0, w, h), Color(0.95, 0.93, 0.88, 0.12))
			for i in 14:
				var life := fposmod(_t * 0.18 + float(i) / 14.0, 1.0)
				var x := fposmod(float(i * 47 % 181) * w / 181.0 + sin(_t * 0.5 + i) * 6.0, w)
				var y := h * (0.62 - life * 0.5)
				var r := 4.0 + life * 10.0
				draw_circle(Vector2(roundf(x), roundf(y)), r, Color(1, 0.98, 0.94, 0.28 * (1.0 - life)))
		"fog":
			draw_rect(Rect2(0, 0, w, h), Color(0.8, 0.84, 0.88, 0.25))
			for i in 5:
				var y := h * (0.2 + 0.15 * i)
				var x := fposmod(_t * (6.0 + i * 2.0) + i * 40.0, w + 80.0) - 80.0
				draw_rect(Rect2(x, y, 90.0, 6.0), Color(0.9, 0.92, 0.95, 0.22))
				draw_rect(Rect2(x - w * 0.6, y + 3.0, 70.0, 4.0), Color(0.9, 0.92, 0.95, 0.16))
