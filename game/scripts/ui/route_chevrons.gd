class_name RouteChevrons
extends Control
## The map's route lane in little (issue #282): a dark lane with white
## chevrons marching along it towards the destination, as on the world map
## (MapView), to stand between two place names: "Cruro ›››› Tastyleaf". They
## point the other way in a right-to-left language.
##
##   row.add_child(RouteChevrons.new())

const SPEED := MapView.CHEVRON_SPEED   # steps a second, as on the map
const STEP := 6.0                      # pixels between chevrons

var animate := true


func _init(width := 26.0) -> void:
	custom_minimum_size = Vector2(width, 7)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if animate and is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	var h := size.y
	var mid := h / 2.0
	draw_line(Vector2(h / 2.0, mid), Vector2(size.x - h / 2.0, mid), MapView.LANE, h, true)
	draw_circle(Vector2(h / 2.0, mid), h / 2.0, MapView.LANE)
	draw_circle(Vector2(size.x - h / 2.0, mid), h / 2.0, MapView.LANE)
	var flip := is_layout_rtl()
	var dir := Vector2(-1, 0) if flip else Vector2(1, 0)
	var side := Vector2(0, 1)
	var arm := h * 0.42
	var phase := fmod(Time.get_ticks_msec() / 1000.0 * SPEED, 1.0) * STEP if animate else 0.0
	var span := size.x - h
	var at := phase
	while at < span:
		var x := h / 2.0 + (span - at if flip else at)
		var fade := clampf(at / STEP, 0.0, 1.0) * clampf((span - at) / STEP, 0.0, 1.0)
		if fade > 0.02:
			var p := Vector2(x, mid)
			draw_colored_polygon(PackedVector2Array([
				p + dir * arm,
				p - dir * arm * 0.4 + side * arm,
				p - dir * arm * 0.05,
				p - dir * arm * 0.4 - side * arm,
			]), Color(MapView.CHEVRON, fade))
		at += STEP
