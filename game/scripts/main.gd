extends Control
## Home screen: Play, and Debug (the test screens and save tools, in
## debug_menu.gd). Placeholder look until the title art exists.

# The support text and links come from data/credits.json, shared with the
# website (see CLAUDE.md, "One source"); the credits are on the Support us
# screen (support_screen.gd).


var _stats: VBoxContainer
var _status: Label
var _update_button: Button


func _ready() -> void:
	theme = UiTheme.build()
	_build()
	SaveManager.changed.connect(_refresh)
	SaveManager.message.connect(_show_status)
	_watch_for_web_update()
	_refresh()
	Sound.music("title")


func _build() -> void:
	var sky := ColorRect.new()
	sky.color = Color("10243a")
	sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sky)

	var water := ColorRect.new()
	water.color = Color("16486a")
	water.anchor_left = 0.0
	water.anchor_right = 1.0
	water.anchor_top = 0.62
	water.anchor_bottom = 1.0
	add_child(water)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(164, 0)
	column.add_theme_constant_override("separation", 3)
	center.add_child(column)

	column.add_child(_spacer(8))

	# Settings, top right (issue #91): the music and sound effects volumes.
	var gear := SettingsGear.new()
	gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -18
	gear.offset_right = -2
	gear.offset_top = 2
	gear.offset_bottom = 17
	add_child(gear)

	# Shown only when the installed web app (PWA) has downloaded a new version.
	_update_button = _button(tr("New version ready: tap to update"), _on_update_pressed)
	_update_button.visible = false
	column.add_child(_update_button)
	column.add_child(_label(tr("Sinoi the Fisherman"), 16, Color("f3e3b3")))
	column.add_child(_label(tr("Pre-production build %s") % str(ProjectSettings.get_setting("application/config/version")), 7, Color("9fc3d6")))
	column.add_child(_label(tr("Made for touch screens. A mouse works for testing."), 7, Color("c9dbe4")))
	column.add_child(_spacer(2))

	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 0)
	column.add_child(_stats)
	column.add_child(_spacer(6))

	# Play on the left, Debug (the test screens and tools) on the right.
	var play := _button(tr("Play"), _on_play)
	play.custom_minimum_size = Vector2(0, 28)
	play.add_theme_font_size_override("font_size", 12)
	var debug := _button(tr("Debug"), func(): get_tree().change_scene_to_file("res://scenes/debug.tscn"))
	debug.custom_minimum_size = Vector2(0, 28)
	var choices := _row([play, debug])
	play.size_flags_stretch_ratio = 1.6
	column.add_child(choices)
	# Achievements (issue #136), under Play.
	var trophies := _button(tr("Achievements: %d of %d") % [Achievements.unlocked_count(SaveManager.data), Achievements.all().size()], func():
		Sound.play("ui_tap")
		get_tree().change_scene_to_file("res://scenes/achievements.tscn"))
	trophies.custom_minimum_size = Vector2(0, 20)
	column.add_child(trophies)
	column.add_child(_spacer(4))

	_status = _label("", 7, Color("ffe08a"))
	column.add_child(_status)

	column.add_child(_spacer(12))
	# Support us opens the credits (issue #96); GitHub and the game's website
	# beside it. The words and links: data/credits.json.
	var support := _button(tr("Support us"), func():
		Sound.play("ui_tap")
		get_tree().change_scene_to_file("res://scenes/support.tscn"))
	support.custom_minimum_size = Vector2(0, 22)
	# Share (issue #198): the phone's share sheet, to Messenger, social media
	# and the rest; the link is copied where the sheet can't open.
	var share := _button(tr("Share"), _on_share)
	share.icon = HudIcons.icon("share")
	share.custom_minimum_size = Vector2(0, 22)
	var support_row := _row([support, share])
	support.size_flags_stretch_ratio = 1.6
	column.add_child(support_row)
	# AI info (issue #102): what's made by people and what's made with AI.
	column.add_child(_row([
		_button(tr("GitHub"), func(): OS.shell_open(Credits.link("github"))),
		_button(tr("Website"), func(): OS.shell_open(Credits.link("website"))),
		_button(tr("AI info"), func():
			Sound.play("ui_tap")
			get_tree().change_scene_to_file("res://scenes/ai_info.tscn")),
	]))
	column.add_child(_spacer(8))


func _row(children: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	for child in children:
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(child)
	return row


func _label(text: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(164, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(on_press)
	return button


func _spacer(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer


func _refresh() -> void:
	var catches: Array = SaveManager.data.get("catches", [])
	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	_stats.add_child(Money.text(tr("%s   Catches: %d") % ["%s", catches.size()], [int(SaveManager.data.get("pearls", 0))], 9, Color("ffffff")))
	_stats.add_child(_label(tr("At %s") % tr(str(SaveManager.data.get("location", Travel.start()))), 9, Color("ffffff")))


## Web/PWA only (issue #107). The page and game files are network first
## (#18), so opening the app always runs the newest deploy. The prompt is
## only for a deploy that lands while the game is open: the page compares
## the version it's running (index.js?v=<CACHE_VERSION>, written by
## tools/web_postexport.py) with the deployed worker's CACHE_VERSION, after
## launch (5 s, 30 s), whenever the app comes back to the foreground, and
## every 10 minutes. Offline, the check fails quietly. (Godot's own PWA
## prompt fired for every new worker, even on a launch that already ran the
## new game, and its update call did nothing: since #18 a new worker takes
## over at once, so there's never a waiting one.)
const UPDATE_JS := """
	if (!window.sinoiUpdate) {
		var running = '';
		var tag = document.querySelector('script[src*="index.js?v="]');
		try { running = tag ? (new URL(tag.src).searchParams.get('v') || '') : ''; } catch (e) {}
		window.sinoiUpdate = { ready: false, running: running };
		window.sinoiUpdate.check = function () {
			if (!running) { return; }
			fetch('index.service.worker.js', { cache: 'no-store' })
				.then(function (r) { return r.ok ? r.text() : ''; })
				.then(function (t) {
					var m = t.match(/const CACHE_VERSION = '([^']*)';/);
					if (m && m[1] !== running) { window.sinoiUpdate.ready = true; }
				})
				.catch(function () {});
			if ('serviceWorker' in navigator) {
				navigator.serviceWorker.getRegistration()
					.then(function (r) { return r ? r.update() : null; })
					.catch(function () {});
			}
		};
		setTimeout(window.sinoiUpdate.check, 5000);
		setTimeout(window.sinoiUpdate.check, 30000);
		setInterval(window.sinoiUpdate.check, 600000);
		document.addEventListener('visibilitychange', function () {
			if (document.visibilityState === 'visible') { window.sinoiUpdate.check(); }
		});
	}
"""


func _watch_for_web_update() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval(UPDATE_JS, true)
	var timer := Timer.new()
	timer.wait_time = 2.0
	timer.timeout.connect(func():
		if not _update_button.visible and bool(JavaScriptBridge.eval("!!(window.sinoiUpdate && window.sinoiUpdate.ready)", true)):
			_show_update_button())
	add_child(timer)
	timer.start()


func _show_update_button() -> void:
	_update_button.visible = true


## Saves, then reloads the page: the new deploy loads from the network. The
## short wait lets the browser finish writing the save (IndexedDB). A worker
## from before #18 that's still waiting is told to take over first.
func _on_update_pressed() -> void:
	SaveManager.save_local()
	_update_button.disabled = true
	JavaScriptBridge.eval("""
		setTimeout(function () {
			var reload = function () { location.reload(); };
			if (!('serviceWorker' in navigator)) { reload(); return; }
			navigator.serviceWorker.getRegistration().then(function (r) {
				if (r && r.waiting) { r.waiting.postMessage('update'); setTimeout(reload, 1500); } else { reload(); }
			}).catch(reload);
		}, 700);
	""", true)


## Shares the game's website with the tagline (data/credits.json).
func _on_share() -> void:
	Sound.play("ui_tap")
	var tagline := str(Credits.data().get("tagline", ""))
	ShareLink.share(self, tr("Sinoi the Fisherman"), tr("Sinoi the Fisherman: %s") % tr(tagline), Credits.link("website"), _show_status)


func _show_status(text: String) -> void:
	_status.text = text


## Play: the webcomic intro the first time, then the Play map.
func _on_play() -> void:
	Sound.play("ui_tap")
	var seen := bool(SaveManager.data.get("play", {}).get("intro_seen", false))
	if not seen:
		Trip.begin_game(SaveManager.data)
		SaveManager.save_local()
	if bool(SaveManager.data.get("play", {}).get("game_over", false)):
		get_tree().change_scene_to_file("res://scenes/game_over.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/play_map.tscn" if seen else "res://scenes/intro.tscn")
