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
		# Flick to scroll (issue #157): nothing plain inside a list may stop the touch.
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
	print("SMOKE OK %d screens" % scenes.size())
	get_tree().quit()
