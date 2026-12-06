class_name HeartRow
extends HBoxContainer
## A row of merchant hearts (issue #282): full ones, then empty ones up to the
## most there can be, like Stardew Valley's friendship hearts.
##
##   box.add_child(HeartRow.new(Merchants.hearts(save, "Sanbi"), Merchants.max_hearts()))

func _init(full := 0, most := 10, spacing := 0) -> void:
	add_theme_constant_override("separation", spacing)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in most:
		var t := TextureRect.new()
		t.texture = HudIcons.icon("heart" if i < full else "heart_empty")
		t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(t)
	tooltip_text = TranslationServer.translate("%d of %d hearts") % [full, most]
