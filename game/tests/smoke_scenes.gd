extends Node
## Opens every screen in res://scenes/ for a few frames, with the autoloads
## running (unlike the -s tests), so a script error in any screen shows up.
## Run: godot --headless --path game res://tests/smoke_scenes.tscn
## It prints SMOKE OK when every screen opened; CI also fails on any
## "SCRIPT ERROR" in the output. The save is a fresh one, never written.
## It also checks every list can be flicked (issue #156: TouchScroll).

const FRAMES := 20


func _ready() -> void:
	# The root is still adding this scene: adding the first screen now fails
	# ("Parent node is busy"), and it would never be opened.
	await get_tree().process_frame
	var save := get_node("/root/SaveManager")
	save.save_path = "user://smoke_save.json"   # never touch a real save
	save.data = save.default_data()
	save.data.play.intro_seen = true
	var scenes: Array[String] = []
	for f in ResourceLoader.list_directory("res://scenes"):
		if f.ends_with(".tscn"):
			scenes.append("res://scenes/" + f)
	scenes.sort()
	# A trip needs one in progress.
	Trip.start(save.data, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	for path in scenes:
		print("SMOKE ", path)
		var n: Node = load(path).instantiate()
		get_tree().root.add_child(n)
		get_tree().current_scene = n
		for i in FRAMES:
			await get_tree().process_frame
		# Flick to scroll (issue #156): nothing plain inside a list may stop the touch.
		if is_instance_valid(n):
			for sc in n.find_children("*", "ScrollContainer", true, false):
				for c in sc.find_children("*", "Control", true, false):
					if TouchScroll.blocks_scroll(c):
						print("SCRIPT ERROR: %s: %s (%s) inside a list stops the touch, so the list can't be flicked" % [path, c.name, c.get_class()])
		if is_instance_valid(n):
			n.queue_free()
		await get_tree().process_frame
		# Screens may switch scenes themselves; clear whatever is current.
		var cur := get_tree().current_scene
		if cur != null and cur != self and is_instance_valid(cur):
			cur.queue_free()
			await get_tree().process_frame
	# Every place's pop-up on the map, from Tastyleaf (the sea lane to
	# Endlessfog once froze the game: the travel reel and the scroll bar
	# refitted each other forever in one frame).
	save.data.location = "Tastyleaf"
	var map: Node = load("res://scenes/play_map.tscn").instantiate()
	get_tree().root.add_child(map)
	get_tree().current_scene = map
	for i in FRAMES:
		await get_tree().process_frame
	map.finish_zoom()
	var opened := 0
	for p in Travel.places():
		map._on_picked(str(p.id))
		for i in 3:
			await get_tree().process_frame
		opened += 1
	print("SMOKE map pop-ups %d" % opened)
	map.queue_free()
	await get_tree().process_frame
	# A panel over the fishing screen (a fish chip's pop-up, an explainer)
	# pauses the fight, and closing it lets it go on (issue #309).
	save.data.location = "Sanbi"
	Trip.start(save.data, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"})
	var trip: Node = load("res://scenes/trip.tscn").instantiate()
	get_tree().root.add_child(trip)
	get_tree().current_scene = trip
	for i in FRAMES:
		await get_tree().process_frame
	trip._stage.held = false
	var panel := ExplainDialog.show_for(trip, {"title": "test"})
	await get_tree().process_frame
	if not trip._stage.held:
		print("SCRIPT ERROR: a panel over the fight must pause it")
	panel.close()
	for i in 3:
		await get_tree().process_frame
	if trip._stage.held:
		print("SCRIPT ERROR: closing the panel must let the fight go on")
	print("SMOKE trip pauses under a panel")
	trip.queue_free()
	await get_tree().process_frame
	# Made it to 1025 A.G. (issue #321): the map opens the good ending, once.
	save.data.play.trip = {}
	save.data.play.day = GoodEnding.day()
	Awake.slept(save.data)   # the jump isn't five days awake (#814)
	save.data.play.made_it = 0
	await _open_map_and_see("good_ending.tscn", "the map on Asa 1st, 1025 A.G. opens the good ending")
	if int(save.data.play.made_it) != GoodEnding.day():
		print("SCRIPT ERROR: the good ending must be marked as shown")
	await _open_map_and_see("play_map.tscn", "after that the map stays the map")
	print("SMOKE good ending once")
	# Debug › Story (issue #322): each scene comes back to Debug, and the save stays as it was.
	var before := JSON.stringify(save.data)
	for c in [["res://scenes/intro.tscn", "", "finish"], ["res://scenes/itanema.tscn", "threat", "finish"],
			["res://scenes/itanema.tscn", "ending", "finish"], ["res://scenes/game_over.tscn", "", ""], [GoodEnding.SCENE, "", "go_on"],
			[CollapseScreen.SCENE, "wakes", "_roll"], [CollapseScreen.SCENE, "dies", "_roll"]]:   # issue #814
		StoryPreview.play(self, c[0], c[1])
		for i in FRAMES:
			await get_tree().process_frame
		var scene := get_tree().current_scene
		if c[2] != "":
			scene.call(c[2])
		for i in FRAMES:
			await get_tree().process_frame
		if c[1] == "ending":   # the taking goes on to game over
			if not get_tree().current_scene.scene_file_path.ends_with("game_over.tscn"):
				print("SCRIPT ERROR: Debug's taking must go on to game over")
		if get_tree().current_scene.scene_file_path == CollapseScreen.SCENE:   # he woke: Get up
			for b in get_tree().current_scene.find_children("*", "Button", true, false):
				if b.text == "Get up":
					b.pressed.emit()
			for i in FRAMES:
				await get_tree().process_frame
		if get_tree().current_scene.scene_file_path.ends_with("game_over.tscn"):
			for b in get_tree().current_scene.find_children("*", "Button", true, false):
				if b.text == "Start again from zero":
					b.pressed.emit()
			for i in FRAMES:
				await get_tree().process_frame
		if not get_tree().current_scene.scene_file_path.ends_with("debug.tscn"):
			print("SCRIPT ERROR: Debug › Story %s %s must come back to Debug (got %s)" % [c[0], c[1], get_tree().current_scene.scene_file_path])
	var after := JSON.stringify(save.data)
	if before != after:
		print("SCRIPT ERROR: Debug › Story must leave the save as it was")
	print("SMOKE story previews")
	# A finger doesn't hover (issue #325): after a tap nothing stays hovered,
	# so no tooltip turns up on the next screen.
	var probe := Button.new()
	probe.text = "probe"
	probe.tooltip_text = "probe"
	probe.position = Vector2(10, 10)
	probe.size = Vector2(60, 20)
	get_tree().root.add_child(probe)
	await get_tree().process_frame
	var over := InputEventMouseMotion.new()
	over.position = Vector2(20, 20)
	over.global_position = over.position
	Input.parse_input_event(over)
	for i in 3:
		await get_tree().process_frame
	var hovered_by_mouse := probe.is_hovered()
	var tap := InputEventScreenTouch.new()
	tap.position = Vector2(20, 20)
	tap.pressed = true
	Input.parse_input_event(tap)
	await get_tree().process_frame
	tap = tap.duplicate()
	tap.pressed = false
	Input.parse_input_event(tap)
	for i in 4:
		await get_tree().process_frame
	if not hovered_by_mouse or probe.is_hovered():
		print("SCRIPT ERROR: after a tap nothing may stay hovered (mouse hover %s, after the tap %s)" % [hovered_by_mouse, probe.is_hovered()])
	probe.queue_free()
	print("SMOKE a tap leaves no hover")
	print("SMOKE OK %d screens" % scenes.size())
	get_tree().quit()


func _open_map_and_see(wanted: String, label: String) -> void:
	var cur := get_tree().current_scene
	if cur != null and cur != self and is_instance_valid(cur):
		cur.queue_free()
	var m: Node = load("res://scenes/play_map.tscn").instantiate()
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	for i in FRAMES:
		await get_tree().process_frame
	var now := get_tree().current_scene
	if now == null or not now.scene_file_path.ends_with(wanted):
		print("SCRIPT ERROR: %s (got %s)" % [label, now.scene_file_path if now != null else "nothing"])
	if now != null and is_instance_valid(now):
		now.queue_free()
	await get_tree().process_frame
