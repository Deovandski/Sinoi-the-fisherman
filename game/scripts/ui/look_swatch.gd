class_name LookSwatch
extends Control
## A small fight box in a mini-game look (issue #576), for the tailor shop:
## the box's water, a target ring, a good and a bad dot, a touch and a fish,
## under that look's shader, so the player sees the look before buying it.
## The full-colour look shows as it is.
##
##   var s := LookSwatch.new("phosphor")

const SIZE := Vector2(40, 30)

var _fish: Texture2D


func _init(look_id := "") -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var settings := Styles.look_settings(look_id)
	if not settings.is_empty():
		var stage := FightStage.new()
		material = stage._style_material(settings)
		stage.free()
	_fish = FishCatalog.art("sabala", 12)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, SIZE)
	draw_rect(r, FightStage.BOX_WATER)
	FightMode.ring(self, Vector2(11, 15), 6.0, FightMode.GOLD, 2.0)
	draw_circle(Vector2(26, 8), 2.5, FightMode.GREEN)
	draw_circle(Vector2(33, 8), 2.5, FightMode.RED)
	FightMode.ring(self, Vector2(11, 15), 2.0, FightMode.WHITE)
	if _fish != null:
		draw_texture(_fish, Vector2(24, 15))
	draw_rect(r, Color("6fa3c0"), false, 1.0)
