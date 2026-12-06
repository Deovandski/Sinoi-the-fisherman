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
	Trip.start(save.data, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"}, false)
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
	Trip.start(save.data, "Sanbi", {"kind": "shore", "spot": "sanbi_docks"}, false)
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
	print("SMOKE OK %d screens" % scenes.size())
	get_tree().quit()
