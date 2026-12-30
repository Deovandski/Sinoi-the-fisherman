extends Control
## Home screen: the series' logo and the game's name over a sunset where
## Sinoi sleeps in his boat (issue #208); Play; the trophy (achievements) and
## the gear. Debug (the test screens and save tools, debug_menu.gd) is Dev
## Mode now, at the top right of Settings (#620).

# The support text and links come from data/credits.json, shared with the
# website (see CLAUDE.md, "One source"); the credits are on the Support us
# screen (support_screen.gd).


const LOGO := "res://assets/credits/husbandoutworld_logo.png"
## The game's name in the series' type (issue #553; tools/title_art.py).
const TITLE := "res://assets/credits/sinoi_title.png"

## The menu stays as wide as its backdrop (240, issue #526): on a wider screen
## (a desktop browser, a tablet, the Steam Deck) its buttons sit in a centred
## column over the art instead of stretching across the window.
const COLUMN := 240.0
const TITLE_H := 52.0   # the title picture's height
var _column: Control
var _gear: SettingsGear
var _stats: VBoxContainer
var _status: Label
var _update_button: Button
var _better_on: Button
var _scene: MenuScene
var _top: VBoxContainer
var _bottom: VBoxContainer
var _footer: VBoxContainer


func _ready() -> void:
	theme = UiTheme.build()
	_build()
	SaveManager.changed.connect(_refresh)
	SaveManager.message.connect(_show_status)
	_watch_for_web_update()
	_refresh()
	Sound.music(Jukebox.home_track(SaveManager.data))   # the jukebox's pick, or by vibe (#953)
	# The game closed unexpectedly last time: offer to report it (issue #475).
	if BugReport.crashed():
		(func(): ReportPanel.show_for(self, true)).call_deferred()
	# The save was from an older version (issue #514): say so, once.
	elif SaveManager.older_dropped:
		SaveManager.older_dropped = false
		(func(): _older_save_notice()).call_deferred()


func _build() -> void:
	# Sinoi asleep in his boat at sunset, behind everything (issue #208).
	_scene = MenuScene.new()
	add_child(_scene)
	_column = Control.new()
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.anchor_left = 0.5
	_column.anchor_right = 0.5
	_column.anchor_bottom = 1.0
	add_child(_column)
	resized.connect(_fit_column)
	_fit_column()

	# Achievements (issue #136): a trophy at the top left (issue #208), as
	# wide as the gear across from it, with no count (issue #678; Deovandski:
	# "Can we have the achievements and settings buttons be the same width?").
	var trophy := Button.new()
	trophy.icon = HudIcons.icon("trophy")
	trophy.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	trophy.tooltip_text = tr("Achievements")
	trophy.accessibility_name = tr("Achievements")
	trophy.focus_mode = Control.FOCUS_NONE
	trophy.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	trophy.offset_left = 2
	trophy.offset_right = 23
	trophy.offset_top = 2
	trophy.offset_bottom = 17
	trophy.pressed.connect(func():
		Sound.play("ui_tap")
		get_tree().change_scene_to_file("res://scenes/achievements.tscn"))
	_column.add_child(trophy)
	# The Journal, under the trophy (issue #726; Deovandski: "add the journal
	# button to the main menu"): it outlives a game over, so it opens without
	# loading into a game.
	var journal := Button.new()
	journal.icon = HudIcons.icon("journal")
	journal.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	journal.tooltip_text = tr("Journal")
	journal.accessibility_name = tr("Journal")
	journal.focus_mode = Control.FOCUS_NONE
	journal.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	journal.offset_left = 2
	journal.offset_right = 23
	journal.offset_top = 19
	journal.offset_bottom = 34
	journal.pressed.connect(func():
		Sound.play("ui_tap")
		JournalBack.scene = "res://scenes/main.tscn"
		get_tree().change_scene_to_file("res://scenes/journal.tscn"))
	_column.add_child(journal)
	# Tight Lines, the magazine guide, under the Journal (issue #1167).
	var magazine := Button.new()
	magazine.icon = HudIcons.icon("magazine")
	magazine.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	magazine.tooltip_text = tr("The magazine guide")
	magazine.accessibility_name = tr("The magazine guide")
	magazine.focus_mode = Control.FOCUS_NONE
	magazine.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	magazine.offset_left = 2
	magazine.offset_right = 23
	magazine.offset_top = 36
	magazine.offset_bottom = 51
	magazine.pressed.connect(func():
		Sound.play("ui_tap")
		get_tree().change_scene_to_file("res://scenes/magazine.tscn"))
	_column.add_child(magazine)

	# Settings, top right (issue #91): the music and sound effects volumes.
	var gear := SettingsGear.new()
	gear.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -23
	gear.offset_right = -2
	gear.offset_top = 2
	gear.offset_bottom = 17
	_column.add_child(gear)
	_gear = gear

	# The version, at the very top between the trophy and the gear (issue
	# #226), and by it a small update button, shown only when the installed
	# web app (PWA) has downloaded a new version.
	var version_row := HBoxContainer.new()
	version_row.set_anchors_preset(Control.PRESET_TOP_WIDE)
	version_row.offset_left = 25
	version_row.offset_right = -25
	version_row.offset_top = 2
	version_row.offset_bottom = 17
	version_row.alignment = BoxContainer.ALIGNMENT_CENTER
	version_row.add_theme_constant_override("separation", 2)
	version_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(version_row)
	# A Line (issue #346): it shrinks, then wraps, and never hides the number.
	var version := UiParts.line(tr("Active development %s") % str(ProjectSettings.get_setting("application/config/version")), 7, Color("e3eef4"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	version.add_theme_constant_override("outline_size", 2)
	version.add_theme_color_override("font_outline_color", Color("181425"))
	version_row.add_child(version)
	_update_button = Button.new()
	_update_button.icon = HudIcons.icon("update")
	_update_button.tooltip_text = tr("New version ready: update")
	_update_button.focus_mode = Control.FOCUS_NONE
	_update_button.custom_minimum_size = Vector2(17, 15)
	_update_button.pressed.connect(_on_update_pressed)
	_update_button.visible = false
	version_row.add_child(_update_button)
	# "Better on 🎮" by the gear (issue #528; Deovandski, 2026-12-11): on a
	# computer (not a phone or tablet) with no controller yet. It opens
	# Settings › Controls.
	_better_on = UiParts.small_button(tr("Better on"), func():
		Sound.play("ui_tap")
		ControlsPanel.show_for(self))
	_better_on.set_meta(TapSize.OWN_HEIGHT, true)   # in the version's row, on a computer only
	_better_on.icon = HudIcons.icon("gamepad")
	_better_on.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_better_on.tooltip_text = tr("Plays better with a controller")
	version_row.add_child(_better_on)
	_show_better_on()
	Input.joy_connection_changed.connect(func(_d: int, _c: bool): _show_better_on())
	_fit_column()

	# The top: the series' logo, then the game's name (issue #208), Play and
	# Debug, the purse and where Sinoi is. The sky shows through.
	var top := VBoxContainer.new()
	_top = top
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 8
	top.offset_right = -8
	top.offset_top = 18
	top.add_theme_constant_override("separation", 1)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(top)
	# The game's name first and biggest, then "from the series" and the
	# series' logo under it (issue #553; Deovandski picked A of three mocks):
	# with the logo on top, players read Sinoi as the husband out of this world.
	top.add_child(_picture(TITLE, TITLE_H, tr("Sinoi the Fisherman")))
	top.add_child(_label(tr("from the series"), 7, Color("eef6fa"), 2))
	top.add_child(_picture(LOGO, 30, tr("A Husband Out of This World")))
	top.add_child(_spacer(2))
	# Play, up in the sky under the version, with the purse and where Sinoi
	# is under it (Deovandski, 2026-12-04, issue #222). Debug sat beside it
	# until #620 ("move the debug button into settings menu top right and
	# call it 'Dev Mode'").
	var play := _button(tr("Play"), _on_play)
	play.custom_minimum_size = Vector2(0, 28)
	play.set_meta("pad_start", true)   # a controller starts here
	play.add_theme_font_size_override("font_size", 12)
	var choices := _row([play])
	top.add_child(choices)
	top.add_child(_spacer(2))
	_stats = VBoxContainer.new()
	_stats.add_theme_constant_override("separation", 0)
	top.add_child(_stats)
	_status = _label("", 7, Color("ffe08a"), 2)
	top.add_child(_status)

	# The bottom, over the sea: Support us and Share. Between the two, Sinoi
	# sleeps. GitHub, Website and AI info moved into Support us, as a section
	# about the game's website (Deovandski, 2026-12-06, issue #331).
	var bottom := VBoxContainer.new()
	_bottom = bottom
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 8
	bottom.offset_right = -8
	bottom.offset_bottom = -6
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.add_theme_constant_override("separation", 3)
	_column.add_child(bottom)
	# Support us opens the credits (issue #96). The words and links:
	# data/credits.json.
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
	bottom.add_child(support_row)
	# The footer (issues #562, #568): the series' copyright, the artist, Deo's
	# joke about Claude Code, then Claude's reply, smaller. The words are
	# data/credits.json's "attribution" (one line each) and "attribution_ps".
	# Its own block at the bottom: under Support us and Share on a phone, under
	# the boat on a landscape screen (_fit_column), where the left column has
	# no room for it.
	_footer = VBoxContainer.new()
	_footer.add_theme_constant_override("separation", 0)
	_footer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_footer.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for line in Credits.data().get("attribution", []):
		_footer.add_child(_footer_line(tr(str(line)), 5, Color("c9dbe4")))
	_footer.add_child(_footer_line(_ps(), 4, Color("9fb4c4")))
	_column.add_child(_footer)
	_footer.resized.connect(_fit_column)
	_fit_column()


## The performance counter goes right below the Settings gear (FpsGraph), by
## the same edge of the screen.
func counter_spot(box: Vector2) -> Vector2:
	var gear := _gear.get_global_rect() if is_instance_valid(_gear) else Rect2(size.x - 23.0, 2.0, 21.0, 15.0)
	var x := gear.end.x - box.x if gear.get_center().x > size.x / 2.0 else gear.position.x
	return Vector2(x, gear.end.y + 2.0).round()


## Claude's P.S. under the footer's joke, and how many pull requests he's made
## it open so far (issue #841, Deovandski: "This guy has made me open X PR's so
## far!"). The build stamps the count (tools/version.py --stamp); a build
## without it leaves the sentence out.
func _ps() -> String:
	var ps := tr(str(Credits.data().get("attribution_ps", "")))
	var n := int(ProjectSettings.get_setting("application/config/pull_requests", 0))
	if n > 0:
		ps += " " + tr("This guy has made me open %d pull requests so far!") % n
	return ps


## One centred line of the footer, with a dark edge so it reads over the sea.
func _footer_line(text: String, font_size: int, color: Color) -> Label:
	var l := UiParts.paragraph(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_constant_override("outline_size", 2)
	l.add_theme_color_override("font_outline_color", Color("181425"))
	# The theme's line gap is sized for 7-8 px text: a wrapped footer line
	# kept it (issue #568).
	l.add_theme_constant_override("line_spacing", -2)
	return l


## Shown on a computer (no touchscreen) until a controller is connected.
func _show_better_on() -> void:
	if is_instance_valid(_better_on):
		_better_on.visible = not PadInput.touch_device() and Input.get_connected_joypads().is_empty()


## The column: the whole screen up to COLUMN wide, centred. On a landscape
## screen (the Steam Deck, a computer; issue #552) the top bar spans the
## screen, the title and the buttons take its left half, and Sinoi's boat
## moves to the middle of the right half, where nothing covers him.
func _fit_column() -> void:
	if _column == null:
		return
	var wide := ScreenFit.landscape(size)
	var w := size.x if wide else minf(size.x, COLUMN)
	_column.offset_left = -floorf(w / 2.0)
	_column.offset_right = ceilf(w / 2.0)
	if _scene != null:
		# Arabic mirrors the column, so the boat takes the left half there.
		_scene.center_x = floorf(size.x * (0.25 if is_layout_rtl() else 0.75)) if wide else -1.0
	var half := floorf(size.x / 2.0)
	for box in [_top, _bottom]:
		if box != null:
			box.anchor_right = 0.0 if wide else 1.0
			box.offset_right = (half - 4.0) if wide else -8.0
	if _footer != null and _bottom != null:
		var half_x := floorf(size.x / 2.0)
		_footer.anchor_left = 0.0
		_footer.offset_left = (half_x + 4.0) if wide else 8.0
		_footer.offset_right = -8.0
		_footer.offset_bottom = -3.0
		# On a phone Support us and Share sit on top of it.
		_bottom.offset_bottom = -6.0 if wide else -(ceilf(_footer.size.y) + 6.0)
	if _top != null:
		# The title in the sky, its foot on the horizon; "from the series" and
		# the logo just under it, over the sea (Deovandski's mock, #552). On a
		# short screen the art comes down until the title clears the top bar.
		if wide and _scene != null:
			_scene.horizon_at = 18.0 + TITLE_H + 2.0
			_top.offset_top = floorf(_scene.horizon_y(size.y) - TITLE_H - 1.0)
		else:
			if _scene != null:
				_scene.horizon_at = -1.0
			_top.offset_top = 18.0
	# "Better on" needs the full column; narrower, just the controller shows.
	if is_instance_valid(_better_on):
		_better_on.text = tr("Better on") if w >= COLUMN - 4.0 else ""


func _row(children: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	for child in children:
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(child)
	return row


## A centred label; `outline` (px) draws a dark edge so it reads over the sky.
## A painted picture (the title, the series' logo), as tall as `height`,
## scaled smoothly (lettering, not pixel art); `alt` is its words for screen
## readers and the tooltip.
func _picture(path: String, height: float, alt: String) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = load(path)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.custom_minimum_size = Vector2(0, height)
	pic.tooltip_text = alt
	pic.set_meta("alt", alt)
	return pic


func _label(text: String, font_size: int, color: Color, outline := 0) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(120, 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_constant_override("outline_size", outline)
		label.add_theme_color_override("font_outline_color", Color("181425"))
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
	for child in _stats.get_children():
		_stats.remove_child(child)
		child.queue_free()
	var purse := Money.text(tr("%s   Catches: %d") % ["%s", CatchLog.total(SaveManager.data)], [int(SaveManager.data.get("pearls", 0))], 9, Color("ffffff"))
	purse.add_theme_constant_override("outline_size", 2)
	purse.add_theme_color_override("font_outline_color", Color("181425"))
	_stats.add_child(purse)
	_stats.add_child(_label(tr("At %s") % tr(str(SaveManager.data.get("location", Travel.start()))), 9, Color("ffffff"), 2))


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
	MapOpening.from_home()   # the whole world, zooming in (issue #297); through the intro too
	get_tree().change_scene_to_file("res://scenes/play_map.tscn" if seen else "res://scenes/intro.tscn")


## Before the Official Alpha an older version's save doesn't load (issue #514): a card says
## this is a new game, and that the old save is kept on this device.
func _older_save_notice() -> void:
	var dialog := CatchDialog.new()
	add_child(dialog)
	dialog.chosen.connect(func(_i: int): dialog.queue_free(), CONNECT_ONE_SHOT)
	dialog.open(HudIcons.icon("notice"), tr("A new game"), [tr("This version of the game can't load saves from older versions until the Official Alpha, so Sinoi starts over. Your old save is kept on this device.")], [tr("OK")])
