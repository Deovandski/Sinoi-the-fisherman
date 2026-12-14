class_name CollapseScreen
extends Control
## Sinoi collapses (issue #814; Deovandski: "by day 5 Sinoi will collapse.
## There is a chance for gameover with Sinoi Soul dying rather than waking up
## if he collapses."). He has gone collapse_days without sleep (sleep.json):
## he falls where he is. Then the day's roll (Awake.collapse): his soul leaves
## (the soul game over), or he wakes the next morning with little energy,
## maybe robbed, maybe a fish short (Deo: "Chance of getting robbed or lost a
## catch. Will wake up the next day with low energy").
## Debug › Story plays it without touching the save: mode "wakes" or "dies".
##
##   get_tree().change_scene_to_file(CollapseScreen.SCENE)

const SCENE := "res://scenes/collapse.tscn"

var _column: VBoxContainer
var _art: CollapsedSinoi
var _done := false


func _ready() -> void:
	theme = UiTheme.build()
	Sound.music("trouble")
	var bg := ColorRect.new()
	bg.color = Color("0b0d18")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_column = VBoxContainer.new()
	_column.custom_minimum_size = Vector2(160, 0)
	_column.add_theme_constant_override("separation", 6)
	center.add_child(_column)
	_column.add_child(UiParts.line(tr("Sinoi collapsed"), 12, Color("f4856b")))
	_art = CollapsedSinoi.new()
	_column.add_child(_art)
	_column.add_child(UiParts.paragraph(tr("Five days without sleep, and his body gave out where he stood."), 8, Color("eef6fa")))
	var go := UiParts.button(tr("Does he wake up?"), _roll)
	_column.add_child(go)
	if PadInput.uses_buttons():
		go.grab_focus.call_deferred()


## Back (BackNav): it has to be answered, so it rolls.
func go_back() -> bool:
	if not _done:
		_roll()
	return true


func _roll() -> void:
	if _done:
		return
	_done = true
	var result := {}
	var save: Node = get_node_or_null("/root/SaveManager")
	if StoryPreview.active:
		result = {"dies": StoryPreview.mode == "dies", "robbed": 12 if StoryPreview.mode == "wakes" else 0, "lost": "sabala" if StoryPreview.mode == "wakes" else "", "outcome": ""}
	elif save != null:
		result = Awake.collapse(save.data)
		save.save_local()
	if bool(result.get("dies", false)):
		if StoryPreview.active:
			StoryPreview.mode = "soul"
		get_tree().change_scene_to_file("res://scenes/game_over.tscn")
		return
	_wake(result)


## He wakes the next morning: what the night cost him, then on.
func _wake(result: Dictionary) -> void:
	for c in _column.get_children():
		if c is Button:
			c.queue_free()
	Sound.play("ui_tap")
	_column.add_child(UiParts.paragraph(tr("He wakes the next morning, still worn out."), 8, Color("7fe0a0")))
	if int(result.get("robbed", 0)) > 0:
		_column.add_child(Money.text(tr("Someone took %s while he was out."), [int(result.robbed)], 8, Color("f6757a"), false))
	if str(result.get("lost", "")) != "":
		var fish := FishCatalog.entry(str(result.lost))
		if not fish.is_empty():
			_column.add_child(UiParts.paragraph(tr("A %s is gone from his backpack.") % FishCatalog.display_name(fish), 8, Color("f6757a")))
	var on := UiParts.button(tr("Get up"), func():
		if StoryPreview.active:
			StoryPreview.done(get_tree())
			return
		get_tree().change_scene_to_file(Trip.scene_after_sleep(str(result.get("outcome", "")))))
	_column.add_child(on)
	if PadInput.uses_buttons():
		on.grab_focus.call_deferred()
