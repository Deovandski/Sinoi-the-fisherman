extends Node
## Two screens in a wide, short window (1280 x 800 and 1280 x 720 at 3x):
## the market's deal button stays on the screen, whatever is on it (a debt, a
## bigger backpack, Larger text), and the opening's four panels all show. Run:
##   godot --headless --path game res://tests/wide_layout.tscn   # look for WIDE LAYOUT OK

const VIEWS := [Vector2i(426, 266), Vector2i(426, 240), Vector2i(320, 240), Vector2i(180, 320)]

var _failures := 0


func _ready() -> void:
	# The window is the view, as in text_fit.gd.
	var fitter := get_node_or_null("/root/ScreenFitter")
	if fitter != null:
		fitter.process_mode = Node.PROCESS_MODE_DISABLED
		if get_tree().root.size_changed.is_connected(fitter.fit):
			get_tree().root.size_changed.disconnect(fitter.fit)
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	await get_tree().process_frame
	var sm := get_node("/root/SaveManager")
	sm.save_path = "user://wide_layout_save.json"   # never touch a real save
	for view in VIEWS:
		get_tree().root.content_scale_size = view
		await get_tree().process_frame
		for large in [false, true]:
			for full in [false, true]:
				await _market(sm, view, large, full)
		_opening(view)
	AccessSettings.large_text = false
	for p in sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("WIDE LAYOUT OK")
	get_tree().quit(1 if _failures > 0 else 0)


## Every stall, with something moved across: the deal button ends on the screen.
## `full`: he owes Forway and carries a bigger backpack.
func _market(sm: Node, view: Vector2i, large: bool, full: bool) -> void:
	sm.data = sm.default_data()
	var save: Dictionary = sm.data
	save.play.intro_seen = true
	save.location = "Sanbi"
	save.pearls = 500
	save.play.day = 11
	AccessSettings.large_text = large
	if full:
		save.play.bag = str(Bags.all()[3].id)
		Loans.borrow_forway(save, Loans.forway_amounts()[0])
	Market.after_trip = false
	Market.section = ""
	var m: Control = load("res://scenes/market.tscn").instantiate()
	get_tree().root.add_child(m)
	get_tree().current_scene = m
	for i in 4:
		await get_tree().process_frame
	var worst := -INF
	for id in m._tabs:
		m._pick_tab(id)
		for i in 3:
			await get_tree().process_frame
		if m._stall_view.visible and not m._stall_view.bag.placed().is_empty():
			m._down(m._stall_view.bag.placed()[0])
			for i in 3:
				await get_tree().process_frame
		worst = maxf(worst, m._deal.get_global_rect().end.y - m.size.y)
	_check(worst <= 0.0, "%s%s%s: the market's deal button is on the screen (%.0f px from the bottom)" % [view, " Larger text" if large else "", " a debt and a bigger backpack" if full else "", -worst])
	m.queue_free()
	await get_tree().process_frame


## The opening's panels, where the page puts them.
func _opening(view: Vector2i) -> void:
	var intro: Node = load("res://scripts/intro.gd").new()
	var screen := Rect2(Vector2.ZERO, view)
	var fits := true
	for i in 4:
		var sheet := Sheet.open(intro.ART + str(intro._panels[i][0]))
		fits = fits and screen.encloses(Rect2(intro.panel_at(i, Vector2(view)), sheet.size))
	_check(fits, "%s: the opening's four panels are on the screen" % view)
	intro.free()


func _check(ok: bool, what: String) -> void:
	if ok:
		print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
