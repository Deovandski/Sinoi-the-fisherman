extends CanvasLayer
## Shows "Achievement unlocked" for each new achievement (issue #136), one
## after another, on top of any screen, and hands each to Google Play
## (PlayGames, when it's connected). Autoloaded as "AchievementToasts"; it
## takes what Achievements.pending holds.

const SHOW_TIME := 2.6

var _panel: PanelContainer
var _name: Label
var _medal: TextureRect
var _left := 0.0


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.1, 0.16, 0.95)
	style.border_color = Color("feae34")
	style.set_border_width_all(1)
	style.set_content_margin_all(4)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_panel.offset_top = 18
	TapSize.under_bar(_panel)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	# The achievement's medal (issue #517) beside its name.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	_medal = TextureRect.new()
	_medal.custom_minimum_size = Vector2(AchievementMedals.SIZE, AchievementMedals.SIZE)
	_medal.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	_medal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_medal)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)
	var head := Label.new()
	head.text = tr("Achievement unlocked")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 7)
	head.add_theme_color_override("font_color", Color("feae34"))
	col.add_child(head)
	_name = Label.new()
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 9)
	_name.add_theme_color_override("font_color", Color("eef6fa"))
	col.add_child(_name)
	add_child(_panel)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_panel.visible = false
		return
	if Achievements.pending.is_empty():
		return
	var id: String = Achievements.pending.pop_front()
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		PlayGames.report(save.data, id)
	_name.text = tr(str(Achievements.entry(id).get("name", id)))
	_medal.texture = AchievementMedals.texture(Achievements.entry(id))
	_panel.reset_size()
	_panel.offset_left = -_panel.size.x / 2.0
	_panel.offset_right = _panel.size.x / 2.0
	_panel.visible = true
	_left = SHOW_TIME
	Sound.play("fanfare")
