extends Node
## Tight Lines, the magazine guide in the game (issue #1167): its pages turn
## with a finger, a mouse, a controller and the keyboard, on an upright and a
## wide screen, and the other way round in Arabic. Run with the autoloads on:
##   godot --headless --path game res://tests/magazine_pages.tscn   # look for MAGAZINE PAGES OK
## -- upright, wide or rest runs one part of it (side by side they're quicker).
## Under xvfb-run, -- upright|wide <folder> [language] saves every spread.

const SCREEN := "res://scenes/magazine.tscn"

var _failures := 0
var _pad: Node
var _sm: Node
var _mag: Node


func _ready() -> void:
	await get_tree().process_frame
	_pad = get_node("/root/PadInput")
	_sm = get_node("/root/SaveManager")
	_sm.save_path = "user://magazine_pages_save.json"
	_sm.data = _sm.default_data()
	_sm.data.play.intro_seen = true
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		await _pictures(args[0] == "wide", args[1], args[2] if args.size() > 2 else "en")
		get_tree().quit()
		return
	var part := "" if args.is_empty() else args[0]
	if part != "":
		_sm.save_path = "user://magazine_pages_%s.json" % part
	for wide in [false, true]:
		if part not in ["", "wide" if wide else "upright"]:
			continue
		get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 960)
		var what := "wide" if wide else "upright"
		await _through(what)
		await _touch(what)
		await _mouse(what)
		await _controller(what)
	if part in ["", "rest"]:
		await _keyboard()
		await _calm()
		await _arabic()
	_pad.use("touch")
	for p in _sm.local_files():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if _failures == 0:
		print("MAGAZINE PAGES OK")
	get_tree().quit(1 if _failures > 0 else 0)


## From the cover to the back and home again, one page at a time: every page
## is there, nothing runs out of its leaf, and only what's near is kept.
func _through(what: String) -> void:
	_pad.use("touch")
	await _open()
	Engine.time_scale = 10.0   # the turning itself is watched below
	var seen := {0: true}
	var steps := 0
	while not _mag._next.disabled and steps < 400:
		var was := [_mag.sheet, _mag.spread]
		await _turned(func(): _mag.turn(1))
		steps += 1
		if [_mag.sheet, _mag.spread] == was:
			break
		seen[_mag.sheet] = true
		for leaf in _shown():
			var over := _spills(leaf)
			_check(over == "", "%s: sheet %d fits its page (%s)" % [what, _mag.sheet, over], true)
	_check(seen.size() == _mag.sheets() and _mag.sheet == _mag.sheets() - 1, "%s: %d turns, cover to back, every page (%d of %d)" % [what, steps, seen.size(), _mag.sheets()])
	_check(_mag._leaves.size() <= 3, "%s: only the pages near him are kept (%d)" % [what, _mag._leaves.size()])
	var back := 0
	while not _mag._prev.disabled and back < 400:
		await _turned(func(): _mag.turn(-1))
		back += 1
	Engine.time_scale = 1.0
	_check(back == steps and _mag.sheet == 0, "%s: and as many back to the cover (%d)" % [what, back])


func _touch(what: String) -> void:
	await _open()
	await _swipe(-60)
	_check(_mag.sheet == 1, "%s: a swipe to the left turns the page (%d)" % [what, _mag.sheet])
	await _swipe(60)
	_check(_mag.sheet == 0, "%s: and to the right turns it back (%d)" % [what, _mag.sheet])
	await _swipe(-14)
	_check(_mag.sheet == 0 and not _mag.turning, "%s: a small one lets it fall back" % what)
	await _tap_at(0.93)
	_check(_mag.sheet == 1, "%s: a tap on the right side turns it (%d)" % [what, _mag.sheet])
	while _entry(12) == null and _mag.sheet == 1:   # the contents may take two leaves
		await _turned(func(): _mag.turn(1))
	var entry := _entry(12)
	var at: int = _mag.spread
	_check(entry != null, "%s: the contents list page 12" % what)
	if entry != null:
		# A swipe that starts on a line of the contents opens nothing.
		await _swipe(60, entry.get_global_rect().get_center())
		_check(_mag.sheet == 0 if at == 0 else _mag.spread == at - 1, "%s: a swipe over a line of the contents turns the page (%d, %d)" % [what, _mag.sheet, _mag.spread])
		await _turned(func(): _mag.turn(1))
		entry = _entry(12)
		await _tap(entry)
		_check(_mag.sheet == 13, "%s: a tap on it goes there (%d)" % [what, _mag.sheet])
	await _tap(_mag._contents)
	_check(_mag.sheet == 1, "%s: Contents goes back to them" % what)
	await _tap(_mag._next)
	_check(_mag.sheet == 2 or _mag.spread == 1, "%s: and › turns the page" % what)


func _mouse(what: String) -> void:
	_pad.use("mouse")
	await _open()
	for notch in [[MOUSE_BUTTON_WHEEL_DOWN, 1], [MOUSE_BUTTON_WHEEL_UP, 0]]:
		var at: Vector2 = _mag._book.get_global_rect().get_center()
		for down in [true, false]:
			_click(notch[0], down, at)
		await _still()
		_check(_mag.sheet == notch[1], "%s: the wheel turns the page (%d)" % [what, _mag.sheet])
		await get_tree().create_timer(0.25).timeout


func _controller(what: String) -> void:
	_pad.use("pad")
	await _open()
	_check(get_viewport().gui_get_focus_owner() == _mag._next, "%s: a controller starts on the next page (%s)" % [what, get_viewport().gui_get_focus_owner()])
	await _press(JOY_BUTTON_A)
	_check(_mag.sheet == 1, "%s: A turns the page (%d)" % [what, _mag.sheet])
	await _pull(JOY_AXIS_TRIGGER_LEFT)
	_check(_mag.sheet == 0, "%s: L2 turns it back" % what)
	await _pull(JOY_AXIS_TRIGGER_RIGHT)
	_check(_mag.sheet == 1, "%s: R2 turns it" % what)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	await _press(JOY_BUTTON_RIGHT_SHOULDER)
	_check(_mag.sheet == 3 and _mag.spread == 0, "%s: R1 goes a whole page on (%d, %d)" % [what, _mag.sheet, _mag.spread])
	await _press(JOY_BUTTON_X)
	_check(_mag.sheet == 1, "%s: X opens the contents (%d)" % [what, _mag.sheet])
	await _press(JOY_BUTTON_DPAD_UP)
	var on := get_viewport().gui_get_focus_owner()
	_check(on != null and on.is_visible_in_tree(), "%s: the d-pad reaches something on the page (%s)" % [what, on])


func _keyboard() -> void:
	_pad.use("keys")
	await _open()
	await _key(KEY_PAGEDOWN)
	_check(_mag.sheet == 1, "Page Down turns the page (%d)" % _mag.sheet)
	await _key(KEY_PAGEUP)
	_check(_mag.sheet == 0, "Page Up turns it back")
	await _key(KEY_E)
	await _key(KEY_E)
	_check(_mag.sheet == 2, "E goes a whole page on (%d)" % _mag.sheet)


## Reduce flashing and motion: the page is simply the next one.
func _calm() -> void:
	_pad.use("touch")
	await _open()
	var was: bool = AccessSettings.calm
	AccessSettings.calm = true
	_mag.turn(1)
	await _frames(1)
	_check(_mag.sheet == 1 and not _mag.turning, "with Reduce flashing and motion the page changes at once")
	AccessSettings.calm = was


func _arabic() -> void:
	get_tree().root.size = Vector2i(540, 960)
	TranslationServer.set_locale("ar")
	await _open()
	await _swipe(60)
	_check(_shown().all(func(l): return _spills(l) == ""), "in Arabic what's on a page is on the page (%s)" % [_shown().map(_spills)])
	_check(_mag.sheet == 1, "in Arabic a swipe to the right turns the page (%d)" % _mag.sheet)
	await _tap_at(0.07)
	_check(_mag.sheet == 2 or _mag.spread == 1, "and a tap on the left side (%d, %d)" % [_mag.sheet, _mag.spread])
	TranslationServer.set_locale("en")


func _pictures(wide: bool, folder: String, lang: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	TranslationServer.set_locale(lang)
	get_tree().root.size = Vector2i(1280, 800) if wide else Vector2i(540, 1200)
	_pad.use("pad" if wide else "touch")
	var name := folder + ("/wide_%s.png" if wide else "/upright_%s.png")
	RenderingServer.render_loop_enabled = false   # only what's saved is drawn
	await _open()
	var n := 0
	while true:
		await _save(name % ("%03d" % n))
		n += 1
		if _mag._next.disabled:
			break
		Engine.time_scale = 10.0
		await _turned(func(): _mag.turn(1))
		Engine.time_scale = 1.0
	await _mag._begin(-1)
	_mag._pose(0.3 if wide else 0.4)
	await _save(name % "turning")


func _save(file: String) -> void:
	RenderingServer.render_loop_enabled = true
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(file)
	RenderingServer.render_loop_enabled = false


# ------------------------------------------------------------------ helpers

func _open() -> void:
	load("res://scripts/magazine_screen.gd").last = [0, 0]
	var was := get_tree().current_scene
	if was != null and was != self:
		was.queue_free()
		await _frames(2)
	_mag = load(SCREEN).instantiate()
	get_tree().root.add_child(_mag)
	get_tree().current_scene = _mag
	await _frames(4)
	await _still()


## Waits until the page lies still and its neighbours are made.
func _still() -> void:
	await _frames(3)
	var until := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < until:
		if not _mag.turning and not _mag._leaves.is_empty() and _mag._making.is_empty():
			break
		await _frames(1)
	await _frames(1)


func _turned(what: Callable) -> void:
	what.call()
	await _still()


func _shown() -> Array:
	return _mag._pair(_mag.sheet, _mag.spread).filter(func(l): return l != null)


## What on this leaf reaches past its column or under its footer.
func _spills(leaf: Control) -> String:
	if leaf.has_meta("column"):
		var c: Control = leaf.get_meta("column")
		var need: Vector2 = c.get_combined_minimum_size()
		var room: Vector2 = c.get_parent().size
		if need.y > room.y + 1.0:
			return "%s tall in %s" % [need.y, room.y]
		if need.x > room.x + 1.0:
			return "%s wide in %s" % [need.x, room.x]
		if not leaf.get_global_rect().grow(1.0).encloses(c.get_global_rect()):
			return "%s is off its page %s" % [c.get_global_rect(), leaf.get_global_rect()]
	return ""


func _entry(page: int) -> Button:
	for leaf in _shown():
		for b in leaf.find_children("*", "BaseButton", true, false):
			if int(b.get_meta("magazine_page", -1)) == page:
				return b
	return null


func _click(button: int, down: bool, at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _tap(c: Control) -> void:
	await _tap_xy(c.get_global_rect().get_center())


func _tap_at(share: float) -> void:
	var r: Rect2 = _mag._book.get_global_rect()
	await _tap_xy(Vector2(r.position.x + r.size.x * share, r.position.y + 30.0))


func _tap_xy(at: Vector2) -> void:
	await get_tree().create_timer(0.12).timeout
	for down in [true, false]:
		_click(MOUSE_BUTTON_LEFT, down, at)
		await _frames(1)
	await _still()


func _swipe(by: float, from := Vector2(-1, -1)) -> void:
	if from.x < 0.0:
		from = _mag._book.get_global_rect().get_center()
	_click(MOUSE_BUTTON_LEFT, true, from)
	await _frames(1)
	for i in range(1, 9):
		var m := InputEventMouseMotion.new()
		m.position = from + Vector2(by * i / 8.0, 0)
		m.global_position = m.position
		m.relative = Vector2(by / 8.0, 0)
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(m, true)
		await _frames(2)
	_click(MOUSE_BUTTON_LEFT, false, from + Vector2(by, 0))
	await _still()


func _press(button: int) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = button
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
	await _still()


func _pull(axis: int) -> void:
	for v in [0.3, 0.7, 1.0, 0.4, 0.0]:
		var e := InputEventJoypadMotion.new()
		e.axis = axis
		e.axis_value = v
		Input.parse_input_event(e)
		await _frames(1)
	await _still()


func _key(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _frames(2)
	await _still()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(ok: bool, what: String, quiet := false) -> void:
	if ok:
		if not quiet:
			print("ok   " + what)
	else:
		_failures += 1
		push_error("FAIL: " + what)
