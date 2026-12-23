class_name SettingsGear
extends Button
## The gear button (issue #91): a small pixel-drawn gear that opens the
## Settings panel (SettingsPanel: the Music and Sound effects volumes).
##
##   var gear := SettingsGear.new()
##   gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
##   add_child(gear)

const SIZE := Vector2(16, 15)

static var _icon: ImageTexture


func _init() -> void:
	custom_minimum_size = SIZE
	tooltip_text = TranslationServer.translate("Settings")
	focus_mode = Control.FOCUS_ALL
	pressed.connect(func():
		Sound.play("ui_tap")
		SettingsPanel.show_for(self))


func _ready() -> void:
	icon = gear_icon()
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	expand_icon = false


## A 9 x 9 gear, drawn once.
static func gear_icon() -> ImageTexture:
	if _icon == null:
		var rows := [
			"...#.#...",
			"..#####..",
			".##...##.",
			"##.....##",
			".#.....#.",
			"##.....##",
			".##...##.",
			"..#####..",
			"...#.#...",
		]
		var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					img.set_pixel(x, y, Color("eef6fa"))
		img.set_pixel(4, 4, Color("eef6fa"))
		_icon = ImageTexture.create_from_image(img)
	return _icon


func _has_point(point: Vector2) -> bool:
	return TapSize.has_point(self, point)
