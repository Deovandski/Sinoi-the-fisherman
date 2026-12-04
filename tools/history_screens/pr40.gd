extends Node
## Screenshots of the game as of pull request #40, for the website's History page
## (issue #234). Runs inside a checkout of that commit, never on today's code:
##   python3 tools/history_screens.py 0.1
## copies it there as res://tests/_history_screens.gd and passes the output folder.
## Each picture is saved under its file name in tools/site_parts/history.json.
const SIZE := Vector2i(402, 852)
var _out := "user://history_screens"

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = SIZE
	await get_tree().process_frame
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://cap_save.json"
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.pearls = 96
	var fish := ["karkoi", "sanbi", "bagnazu", "magatum", "karkoi", "sanbi", "karkoi"]
	var n := 0
	for id in fish:
		n += 1
		var entry := {"fish": id, "pearls": 6 + (n * 7) % 20, "quality": n % 3, "size_cm": 28.0 + n * 3.0, "streak": 0, "caught_at": "2026-12-02T%02d:%02d:00" % [9 + n, (n * 13) % 60]}
		save.catches.append(entry)
		Journal.record(save.journal, entry)

	await _shot("home", "res://scenes/main.tscn")
	# No fishing scene above the box yet: a finger held on the pad starts the fight.
	await _shot("fight", "res://scenes/fish_test.tscn", func(s): _touch(s, Vector2(200, 619)), 90)
	await _shot("modes", "res://scenes/touch_test.tscn", func(s): _touch(s, Vector2(199, 627)), 90)
	await _shot("journal", "res://scenes/journal.tscn")
	get_tree().quit()

func _touch(s: Node, at: Vector2) -> void:
	s._stage._intro_left = 0.0
	var t := InputEventScreenTouch.new()
	t.index = 0
	t.position = at
	t.pressed = true
	Input.parse_input_event(t)
	var d := InputEventScreenDrag.new()
	d.index = 0
	d.position = at + Vector2(6, -4)
	d.relative = Vector2(6, -4)
	Input.parse_input_event(d)


func _shot(name: String, scene: String, setup := Callable(), frames := 20) -> void:
	var s: Node = load(scene).instantiate()
	get_tree().root.add_child(s)
	get_tree().current_scene = s
	for i in 10:
		await get_tree().process_frame
	if setup.is_valid():
		setup.call(s)
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("SCREEN ", name)
	s.queue_free()
	await get_tree().process_frame
