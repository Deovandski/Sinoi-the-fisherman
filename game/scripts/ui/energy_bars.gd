class_name EnergyBars
extends Control
## Sinoi's energy as a row of bars (Deovandski, 2026-12-13, #783: "show
## Sinoi's energy bars during travel mode"): the bolt, then one bar per bar
## of his full energy, full ones gold, the one in use emptying as it goes,
## used ones dark, like the column beside him on a fishing trip.
##
##   var bars := EnergyBars.new()
##   bars.show_for(save)   # again whenever his energy changes

var energy := 0
var energy_max := 8
var part := 1.0   # how much of the bar in use is left, 0..1

const BAR := Vector2(3, 7)
const GAP := 1.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	tooltip_text = TranslationServer.translate("Energy")


func show_for(save: Dictionary) -> void:
	energy = int(save.get("play", {}).get("energy", 0))
	energy_max = maxi(Skills.max_energy(save), energy)
	part = TimeKeeper.bar_left(save)
	custom_minimum_size = Vector2(10.0 + energy_max * (BAR.x + GAP), BAR.y + 2.0)
	update_minimum_size()
	queue_redraw()


func _draw() -> void:
	var bolt := HudIcons.icon("energy")
	var y0 := floorf((size.y - BAR.y) / 2.0)
	if bolt != null:
		draw_texture(bolt, Vector2(0, floorf((size.y - bolt.get_height()) / 2.0)))
	var x := 10.0
	for i in energy_max:
		var r := Rect2(x + i * (BAR.x + GAP), y0, BAR.x, BAR.y)
		draw_rect(r, Color("3a4466"))
		if i < energy:
			# The last full bar is the one in use: it empties from the top.
			var h := BAR.y if i < energy - 1 else maxf(roundf(BAR.y * part), 1.0)
			var tired := energy <= 1
			draw_rect(Rect2(r.position.x, r.end.y - h, BAR.x, h), Color("e43b44") if tired else Color("feae34"))
			draw_rect(Rect2(r.position.x, r.end.y - h, BAR.x, 1.0), Color("ff8a8a") if tired else Color("fee761"))
