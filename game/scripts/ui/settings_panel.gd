class_name SettingsPanel
extends OverlayPanel
## Settings (issue #91): the Music and Sound effects volumes, as sliders
## from 0 (off) to 100%, links to the soundtrack (issue #421), the language and
## the Battery saver (issue #451), Controls (issue #528) and Report issue (issue #475). Opened by the gear (SettingsGear). Changes are heard
## at once and saved when a slider is let go and when the panel closes.
## Tap outside the panel, or Done, to close.
##
## Groups (#608; Deovandski: "We need to do something similar to debug screen
## with the button layouts. One for Sounds. One for Language. One for
## Controls. One for Performance. One for Accessibility. Below them there
## will be close game in a button (put a red filter on top of it) for the
## linux build and below it the report issue"): the panel opens on a list of
## group buttons, like Debug's; a group shows its settings with a < Back to
## the list (B and Android's back go there first). Controls opens its own
## panel, as before.
##
##   SettingsPanel.show_for(some_control)


static func show_for(from: Node) -> SettingsPanel:
	return OverlayPanel.open(SettingsPanel.new(), from) as SettingsPanel


## The groups, in order (#608). Their titles: title_of().
const GROUPS := ["sounds", "language", "controls", "performance", "accessibility", "wardrobe", "save", "about"]
## The group showing, or "" for the list.
var group := ""
var _title: Label


func build() -> void:
	super.build()
	# The title, with an X at the top right that closes Settings (issue #570;
	# Deovandski: "remove the done button in the bottom and have a X on the top
	# right of the panel"). A controller shows B on it (issue #537).
	var head := HBoxContainer.new()
	var title := UiParts.line(tr("Settings"), 10, Color("f3e3b3"))   # shrinks before it wraps ("Einstellungen")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title = title
	head.add_child(title)
	# Dev Mode (#620; Deovandski: "move the debug button into settings menu
	# top right and call it 'Dev Mode'"): the test screens and save tools.
	# Only on the home screen, where leaving loses nothing (a trip or the map
	# would be left mid-way).
	if dev_mode_here():
		var dev := UiParts.small_button(tr("Dev Mode"), open_dev_mode)
		dev.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		head.add_child(dev)
	var x := Button.new()
	x.text = "X"
	x.tooltip_text = tr("Close")
	x.add_theme_font_size_override("font_size", 7)
	x.custom_minimum_size = Vector2(12, 11)
	x.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	x.pressed.connect(close)
	x.add_to_group("close_button")
	head.add_child(x)
	pin_header(head)   # stays at the top while the rest scrolls
	show_group("")


## Whether Settings offers Dev Mode here: on the home screen.
func dev_mode_here() -> bool:
	var scene := get_tree().current_scene if is_inside_tree() else null
	return scene != null and scene.scene_file_path == "res://scenes/main.tscn"


## The groups offered here. A new language and another save start a screen over
## (or the game), so they're only on the home screen and the map: Menu opens
## Settings anywhere, even in the middle of a fight.
func groups_here() -> Array:
	var scene := get_tree().current_scene if is_inside_tree() else null
	var at := scene.scene_file_path if scene != null else ""
	if at == "" or at in ["res://scenes/main.tscn", "res://scenes/play_map.tscn"]:
		return GROUPS
	return GROUPS.filter(func(id): return not id in ["language", "save"])


func open_dev_mode() -> void:
	close()
	get_tree().change_scene_to_file("res://scenes/debug.tscn")


## A group's title ("" for the list).
func title_of(id: String) -> String:
	match id:
		"sounds": return tr("Sounds")
		"language": return tr("Language")
		"controls": return tr("Controls")
		"performance": return tr("Performance")
		"accessibility": return tr("Accessibility")
		"wardrobe": return tr("Wardrobe")
		"save": return tr("Save")
		"about": return tr("About")
	return ""


## Shows the list of groups (`id` "") or one group's settings.
func show_group(id: String) -> void:
	var was := group
	group = id if id in GROUPS else ""
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()
	_title.text = tr("Settings") if group == "" else "%s › %s" % [tr("Settings"), title_of(group)]
	if group != "":
		var back := UiParts.small_button(tr("< Back"), func(): show_group(""))
		back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		back.set_meta("leaves_group", true)
		box.add_child(back)
	match group:
		"sounds":
			box.add_child(_slider_row(tr("Music"), "music_volume", ""))
			box.add_child(_slider_row(tr("Sound effects"), "sounds_volume", "coin"))
			box.add_child(_jukebox_row())
			box.add_child(_soundtrack_row())
		"language":
			box.add_child(_language_row())
		"performance":
			box.add_child(_battery_row())
			box.add_child(_graph_row())
		"accessibility":
			box.add_child(_hold_row())
			box.add_child(_access_row("high_contrast", tr("High contrast"), tr("Mini-games in greys: the colour that counts shows white, the rest dark.")))
			box.add_child(_speed_row())
			box.add_child(_access_row("generous", tr("Generous timing"), tr("Wider hit windows and targets in the rhythm and tap games.")))
			box.add_child(_offset_row())
			box.add_child(_access_row("calm", tr("Reduce flashing and motion"), tr("No strobing borders or flashes, and the world map opens without zooming.")))
			box.add_child(_access_row("captions", tr("Sound cues on screen"), tr("Words at the bottom of the screen for sounds that matter: a bite, a snap, a miss.")))
			box.add_child(_access_row("one_hand", tr("One-hand play"), tr("On a touch screen, the CPU plays the second finger in two-finger games.")))
			if LineRules.offered(_saves().data):
				box.add_child(_reel_row())
			box.add_child(_access_row("left_handed", tr("Left-handed layout"), tr("Sliders and side buttons in the mini-games move to the other side.")))
			box.add_child(_access_row("large_text", tr("Larger text"), tr("Every text a size up, from the next screen on.")))
			box.add_child(_review_row(tr("Day in review"), tr("A short card before bed: the day's fish and balls, and what tomorrow holds."), DayLedger.wanted, DayLedger.set_wanted))
			box.add_child(_review_row(tr("End of trip"), tr("A short card when Sinoi is back from fishing or off the road: his catch, and the balls in and out."), DayLedger.trip_wanted, DayLedger.set_trip_wanted))
		"wardrobe":
			_wardrobe_rows()
		"save":
			_save_rows()
		"about":
			_about_rows()
		_:
			# A fight is waiting behind it: its lesson again (#1064).
			var stage := HowToPlayPanel.stage(get_tree()) if is_inside_tree() else null
			if stage != null:
				var how := UiParts.small_button(tr("How to play"), func():
					var from := get_parent()
					close()
					HowToPlayPanel.show_for(from, stage))
				how.icon = HudIcons.icon("how")
				box.add_child(how)
			for gid in groups_here():
				box.add_child(_group_button(gid))
			box.get_child(0).set_meta("pad_start", true)   # the first group, not Dev Mode or the way out
			# Quit game (issues #558, #569; Deovandski: "Move Quit Game under
			# the settings menu"): computers only. Android has its own way out,
			# and a web page can't close itself. Red (#608: "put a red filter
			# on top of it").
			if shows_quit(OS.has_feature("pc"), OS.has_feature("web")):
				var quit := UiParts.small_button(tr("Quit game"), quit_game)
				quit.icon = HudIcons.icon("power")
				quit.self_modulate = QUIT_TINT
				box.add_child(quit)
			box.add_child(_report_row())
	var pad := get_node_or_null("/root/PadInput")
	if pad != null and pad.uses_buttons():
		(func(): if is_inside_tree(): _land(pad, was)).call_deferred()


## Where a controller lands: in a group on its first setting, never on its way
## out, and back on the list on the group he came from.
func _land(pad: Node, came_from: String) -> void:
	if group == "" and came_from == "":
		pad.focus_first()
		return
	var at: Control = null
	for c in box.find_children("*", "Control", true, false):
		if c.is_queued_for_deletion() or c.has_meta("leaves_group") or not (c is BaseButton or c is Slider) or (c is BaseButton and c.disabled):
			continue
		if group == "" and str(c.get_meta("group", "")) != came_from:
			continue
		if at == null or (c.has_meta("pad_start") and not at.has_meta("pad_start")):
			at = c
	if at != null:
		pad.go_to(at)
	else:
		pad.focus_first()


## Quit game's red filter (#608). ConfirmPanel.DANGER_TINT is the same: change together.
const QUIT_TINT := Color(1.0, 0.45, 0.42)


## Save (issue #648; Deovandski: "move the Save from Dev mode into the main
## settings menu since there is export/import and reset options inside. Make
## the reset the same button style as crashing or closing the game. On reset
## also open a dialog asking the user if they are sure of it"): Export, Import,
## Paste (not on the web) and a red Reset that asks first. What happens shows
## on a line under them. A new or reset game away from the home screen goes
## back there, so no screen goes on showing the old game.
var _save_status: Label


## The SaveManager autoload, looked up rather than named: a script that
## names an autoload doesn't compile in the -s test scripts, which open
## Settings too (#661).
func _saves() -> Node:
	return get_node("/root/SaveManager")


func _save_rows() -> void:
	box.add_child(label(tr("Keep a copy of your game, bring one back, or start over."), 7, Color("9fc3d6"), true))
	var row := UiParts.flow_row()
	row.add_child(UiParts.small_button(tr("Export save"), _saves().export_save))
	row.add_child(UiParts.small_button(tr("Import save"), ask_replace.bind(tr("Import save"), _saves().import_save)))
	if not OS.has_feature("web"):
		row.add_child(UiParts.small_button(tr("Paste save"), ask_replace.bind(tr("Paste save"), _saves().import_from_clipboard)))
	box.add_child(row)
	# Two resets (issue #726; Deovandski: "Let's have a soft reset and hard
	# reset. Soft reset basically resets the save as if it is a instant game
	# over"): the soft one keeps what a game over keeps, the hard one erases it all.
	var resets := UiParts.flow_row()
	var soft := UiParts.small_button(tr("Soft reset"), ask_soft_reset)
	soft.self_modulate = QUIT_TINT
	resets.add_child(soft)
	var reset := UiParts.small_button(tr("Hard reset"), ask_reset)
	reset.self_modulate = QUIT_TINT
	resets.add_child(reset)
	box.add_child(resets)
	_save_status = label("", 7, Color("ffe08a"), true)
	box.add_child(_save_status)
	if not _saves().message.is_connected(_on_save_message):
		_saves().message.connect(_on_save_message)
	if not _saves().changed.is_connected(_on_save_changed):
		_saves().changed.connect(_on_save_changed)


## Importing and pasting write over the game in progress, so they ask first, as
## the resets do. With no game started yet there's nothing to lose.
func ask_replace(action: String, go: Callable) -> void:
	if not bool(_saves().data.get("play", {}).get("intro_seen", false)):
		go.call()
		return
	ConfirmPanel.ask(self, tr("Replace this game?"), tr("The save you bring in takes the place of this one. Export a copy first if you might want it back."), action, go, true)


## Asks before erasing the game (issue #648): the hard reset.
func ask_reset() -> void:
	ConfirmPanel.ask(self, tr("Hard reset?"),
		tr("Everything is erased: the game, the achievements, the Journal, his XP and the merchants' hearts. Export a copy first if you might want it back."),
		tr("Hard reset"), reset_save, true)


func reset_save() -> void:
	_saves().reset()
	_on_save_message(tr("Save reset."))


## The soft reset asks too (issue #726): a new game, as after a game over.
func ask_soft_reset() -> void:
	var sentence := tr("A new game starts, as after a game over: the purse, debts, gear and date start over. He keeps the achievements, the Journal, his XP and the merchants' hearts.")
	if DevMode.ready_made(_saves().data):
		sentence = tr("This is a ready-made save from Dev Mode: starting again erases everything, as a hard reset does.")
	ConfirmPanel.ask(self, tr("Soft reset?"), sentence, tr("Soft reset"), soft_reset_save, true)


func soft_reset_save() -> void:
	_saves().soft_reset()
	_on_save_message(tr("A new game has started."))


func _on_save_message(text: String) -> void:
	if is_instance_valid(_save_status):
		_save_status.text = text


func _on_save_changed() -> void:
	if dev_mode_here():
		return   # the home screen shows the new game by itself
	close()
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _exit_tree() -> void:
	var saves := get_node_or_null("/root/SaveManager")
	if saves == null:
		return
	if saves.message.is_connected(_on_save_message):
		saves.message.disconnect(_on_save_message)
	if saves.changed.is_connected(_on_save_changed):
		saves.changed.disconnect(_on_save_changed)


## Back (B, Android's back, Esc): from a group to the list first (#608).
func back() -> bool:
	if group == "":
		return false
	show_group("")
	return true


## A group's button on the list, with its icon where there's one.
func _group_button(id: String) -> Button:
	var b: Button
	if id == "controls":
		b = UiParts.small_button(title_of(id), func():
			var from := get_parent()
			close()
			ControlsPanel.show_for(from))
	else:
		b = UiParts.small_button(title_of(id), func(): show_group(id))
	b.icon = HudIcons.icon(ICONS[id])
	b.set_meta("group", id)
	return b


## Each group's icon (#608; Deovandski: "On the setting menu add icons by
## each button as well").
const ICONS := {"sounds": "sound", "language": "globe", "controls": "gamepad", "performance": "gauge", "accessibility": "person", "wardrobe": "styles", "save": "save", "about": "about"}


## Show performance (issue #550, here too since #608): the frame graph on
## every screen. The same setting as Debug › Performance (FpsGraph).
func _graph_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var graph := get_node_or_null("/root/FpsGraph")
	var flip := UiParts.small_button("", func(): pass)
	flip.toggle_mode = true
	var on: bool = graph != null and bool(graph.on)
	flip.set_pressed_no_signal(on)
	var show := func(now: bool) -> void:
		flip.text = tr("Show performance: %s") % (tr("On") if now else tr("Off"))
	show.call(on)
	flip.toggled.connect(func(now: bool):
		if graph != null:
			graph.set_on(now)
		Sound.play("ui_tap")
		show.call(now))
	col.add_child(flip)
	col.add_child(label(tr("A graph of the frames at the top right of every screen: green is smooth, red is a hitch."), 7, Color("9fc3d6"), true))
	return col


func _slider_row(title: String, key: String, sample: String) -> VBoxContainer:
	var settings := _settings()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	var title_label := label(title, 8, Color("eef6fa"))
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title_label)
	var pct := label("", 8, Color("9fc3d6"))
	head.add_child(pct)
	col.add_child(head)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 5
	slider.custom_minimum_size = Vector2(0, 14)
	slider.focus_mode = Control.FOCUS_ALL
	_style_slider(slider)
	slider.value = roundf(Sound.volume(settings, key) * 100.0)
	pct.text = _percent(slider.value)
	slider.value_changed.connect(func(v: float):
		_settings()[key] = v / 100.0
		pct.text = _percent(v)
		Sound.refresh())
	_when_set(slider, func():
		if sample != "":
			Sound.play(sample)
		_save())
	col.add_child(slider)
	return col


## Calls `done` once a slider is set: when a drag is let go, and at each step
## of a controller or the arrow keys, which never drag.
static func _when_set(slider: HSlider, done: Callable) -> void:
	slider.drag_started.connect(func(): slider.set_meta("dragging", true))
	slider.drag_ended.connect(func(_changed: bool):
		slider.set_meta("dragging", false)
		done.call())
	slider.value_changed.connect(func(_v: float):
		if not bool(slider.get_meta("dragging", false)):
			done.call())


## Home screen song (issue #953): the songs heard so far, by title, and the
## ones not heard yet as "???". Pick one for the home screen, or By vibe.
func _jukebox_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var sm := get_node_or_null("/root/SaveManager")
	var save: Dictionary = sm.data if sm != null else {}
	var all := Jukebox.songs()
	var heard := Jukebox.heard(save)
	col.add_child(label(tr("Home screen song"), 8, Color("eef6fa")))
	col.add_child(label(tr_n("%d of %d song collected. Each one is yours the first time it plays.", "%d of %d songs collected. Each one is yours the first time it plays.", all.size()) % [all.filter(func(t): return heard.has(t)).size(), all.size()], 7, Color("9fc3d6"), true))
	var buttons := {}
	var mark := func() -> void:
		var picked := Jukebox.pick(save) if heard.has(Jukebox.pick(save)) else ""
		for id in buttons:
			(buttons[id] as Button).set_pressed_no_signal(id == picked)
	var choose := func(id: String) -> void:
		Jukebox.set_pick(save, id)
		_save()
		mark.call()
		# On the home screen, the pick plays now.
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path.ends_with("main.tscn"):
			Sound.music(Jukebox.home_track(save))
	var by_vibe := UiParts.small_button(tr("By vibe"), func(): choose.call(""))
	by_vibe.toggle_mode = true
	buttons[""] = by_vibe
	col.add_child(by_vibe)
	for id in all:
		var known := heard.has(id)
		var b := UiParts.small_button(MusicCatalog.title_of(id) if known else "???", func(): choose.call(id))
		b.toggle_mode = true
		b.disabled = not known
		buttons[id] = b
		col.add_child(b)
	mark.call()
	return col


## The soundtrack (issue #421): Deovandski's playlists of every song in the
## game, on YouTube and on Suno. Each opens in a new browser tab.
func _soundtrack_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.add_child(label(tr("The soundtrack"), 8, Color("eef6fa")))
	var row := UiParts.flow_row()
	# The sites' own names: the heading says what they hold, and names aren't translated.
	row.add_child(UiParts.small_button("YouTube", func(): Credits.open("soundtrack_youtube")))
	row.add_child(UiParts.small_button("Suno", func(): Credits.open("soundtrack_suno")))
	col.add_child(row)
	return col


## The game's language (issue #212): the device's, or one of the series'
## languages, each by its own name. Picking one saves it and redraws the
## screen in it.
func _language_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	# In another language the English word follows, so a player who picked a
	# language they can't read can still find the way back.
	var title := tr("Language")
	if title != "Language":
		title += " · Language"
	col.add_child(label(title, 8, Color("eef6fa")))
	var pick := OptionButton.new()
	pick.custom_minimum_size = Vector2(0, 16)
	pick.add_item(tr("Device language"))
	pick.set_item_metadata(0, "")
	var langs := get_node_or_null("/root/Languages")
	var chosen: String = langs.chosen_code() if langs != null else ""
	for code in Languages.LIST:
		pick.add_item(str(Languages.LIST[code][1]))
		var i := pick.item_count - 1
		pick.set_item_metadata(i, code)
		if code == chosen:
			pick.select(i)
	if chosen == "":
		pick.select(0)
	pick.item_selected.connect(func(i: int):
		var code := str(pick.get_item_metadata(i))
		close()
		if langs != null:
			langs.choose(code))
	col.add_child(pick)
	# Asking for another language (issue #28): the issue that collects them.
	var ask := UiParts.small_button(tr("Want a language added?"), func(): Credits.open("languages"))
	ask.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(ask)
	return col


## Battery saver (issue #451): off by default; on, the game draws at most
## 60 frames a second. The button says which, and pressing it switches.
func _battery_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	var title := label(tr("Battery saver"), 8, Color("eef6fa"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var flip := FitButton.new("", 7)
	flip.toggle_mode = true
	flip.button_pressed = BatterySaver.is_on(_settings())
	flip.text = _on_off(flip.button_pressed)
	flip.toggled.connect(func(on: bool):
		_settings()["battery_saver"] = on
		flip.text = _on_off(on)
		BatterySaver.apply(_settings())
		_save())
	head.add_child(flip)
	col.add_child(head)
	col.add_child(label(tr("At most %d frames a second. Uses less battery, looks the same.") % BatterySaver.FPS, 7, Color("9fc3d6"), true))
	return col


## Hold to play (issue #541; like Dave the Diver's Automate button tapping):
## in some games, holding a finger down plays the tiring part.
func _hold_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var pad := get_node("/root/PadInput")
	var flip := UiParts.small_button("", func(): pass)
	flip.toggle_mode = true
	flip.set_pressed_no_signal(bool(pad.hold_to_play))
	var show := func(on: bool) -> void:
		flip.text = tr("Hold to play: %s") % (tr("On") if on else tr("Off"))
	show.call(bool(pad.hold_to_play))
	flip.toggled.connect(func(on: bool):
		pad.set_hold_to_play(on)
		if on:
			warn_forgiveness()
		Sound.play("ui_tap")
		show.call(on))
	col.add_child(flip)
	col.add_child(label(tr("Shake and follow games play by holding a finger down."), 7, Color("9fc3d6"), true))
	return col


## An accessibility switch (#610): its name and On / Off, and a line saying
## what it does. Kept on the device (AccessSettings).
func _access_row(key: String, title: String, what: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var flip := UiParts.small_button("", func(): pass)
	flip.toggle_mode = true
	var on := AccessSettings.flag(key)
	flip.set_pressed_no_signal(on)
	var show := func(now: bool) -> void:
		flip.text = "%s: %s" % [title, _on_off(now)]
	show.call(on)
	flip.toggled.connect(func(now: bool):
		AccessSettings.set_flag(key, now)
		Sound.play("ui_tap")
		show.call(now)
		if now and key in FORGIVING:
			warn_forgiveness())
	col.add_child(flip)
	col.add_child(label(what, 7, Color("9fc3d6"), true))
	return col


## The settings that make the mini-games easier (#949): turning one on shows
## Deo's warning. Hold to play and a slower Game speed warn too.
const FORGIVING := ["generous"]


## Deo's warning (chapter 02 › Forgiveness and accessibility, issue #949):
## every time a forgiveness setting is switched on. OK closes it; the
## setting stays on.
func warn_forgiveness() -> ExplainDialog:
	return ExplainDialog.show_for(self, {
		"title": tr("A word from Deo"),
		"text": tr("Use this for accessibility, not to cheese the game! Otherwise you only have yourself to blame when you're bored"),
	})


## How the reel turns in the new fishing fight (Deovandski, 2027-01-02: "switch
## between circles anywhere, two buttons and slide up and down on accessibility
## and even auto play").
func _reel_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.add_child(label(tr("Turning the reel"), 8, Color("eef6fa")))
	var row := UiParts.flow_row()
	var names := {"circles": tr("Circles"), "buttons": tr("Two buttons"), "slide": tr("Slide up and down"), "auto": tr("By itself")}
	AccessSettings.ensure()
	for id: String in AccessSettings.REEL_WAYS:
		var b := UiParts.small_button(names[id], func(): pass)
		b.toggle_mode = true
		b.set_pressed_no_signal(AccessSettings.reel_way == id)
		b.set_meta("reel_way", id)
		b.pressed.connect(func():
			var was := AccessSettings.reel_way
			AccessSettings.reel_way = id
			AccessSettings.save()
			Sound.play("ui_tap")
			for other: Button in row.get_children():
				other.set_pressed_no_signal(str(other.get_meta("reel_way")) == id)
			if id == "auto" and was != "auto":
				warn_forgiveness())
		row.add_child(b)
	col.add_child(row)
	col.add_child(label(tr("In the new fishing fight, draw circles with your thumb anywhere, hold one of two buttons, or slide up and down. A controller's stick and triggers do the same."), 7, Color("9fc3d6"), true))
	return col


## Game speed (#610): each press takes the next speed, 100% to 70% and round.
func _speed_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var pick := UiParts.small_button("", func(): pass)
	var show := func() -> void:
		pick.text = tr("Game speed: %s") % ("%d%%" % roundi(AccessSettings.game_speed * 100.0))
	show.call()
	pick.pressed.connect(func():
		var list := AccessSettings.speeds()
		var i := 0
		for k in list.size():
			if is_equal_approx(float(list[k]), AccessSettings.game_speed):
				i = k
		var was := AccessSettings.game_speed
		AccessSettings.game_speed = float(list[(i + 1) % list.size()])
		AccessSettings.save()
		Sound.play("ui_tap")
		show.call()
		if is_equal_approx(was, 1.0) and AccessSettings.game_speed < 1.0:
			warn_forgiveness())
	col.add_child(pick)
	col.add_child(label(tr("Slows every mini-game down, for more time to react."), 7, Color("9fc3d6"), true))
	return col


## Timing offset (#941): how late this device's taps land, in ms, from the
## tap test or the slider. The rhythm and tap games judge taps that much
## earlier (data/access.json › offset).
func _offset_row() -> VBoxContainer:
	var rules := AccessSettings.offset_rules()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var head := HBoxContainer.new()
	var title := label(tr("Timing offset"), 8, Color("eef6fa"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var value := label("", 8, Color("9fc3d6"))
	head.add_child(value)
	col.add_child(head)
	var slider := HSlider.new()
	slider.min_value = int(rules.get("min", -100))
	slider.max_value = int(rules.get("max", 250))
	slider.step = int(rules.get("step", 10))
	slider.custom_minimum_size = Vector2(0, 14)
	slider.focus_mode = Control.FOCUS_ALL
	_style_slider(slider)
	slider.value = AccessSettings.timing_offset
	value.text = offset_text(AccessSettings.timing_offset)
	slider.value_changed.connect(func(v: float):
		AccessSettings.timing_offset = AccessSettings.clamp_offset(roundi(v))
		value.text = offset_text(AccessSettings.timing_offset))
	_when_set(slider, AccessSettings.save)
	col.add_child(slider)
	var row := UiParts.flow_row()
	row.add_child(UiParts.small_button(tr("Tap test"), func():
		TimingTestPanel.show_for(self, func(ms: int) -> void:
			slider.set_value_no_signal(ms)
			value.text = offset_text(ms))))
	row.add_child(UiParts.small_button(tr("Reset"), func():
		AccessSettings.timing_offset = 0
		AccessSettings.save()
		Sound.play("ui_tap")
		slider.set_value_no_signal(0)
		value.text = offset_text(0)))
	col.add_child(row)
	col.add_child(label(tr("If your taps land late (a TV, Bluetooth headphones, a slow screen), the rhythm and tap games judge them that much earlier."), 7, Color("9fc3d6"), true))
	return col


## An offset as the setting shows it: "+40 ms", "-20 ms", "0 ms".
static func offset_text(ms: int) -> String:
	return TranslationServer.translate("%s ms") % (("+%d" % ms) if ms > 0 else str(ms))


## The day in review before bed (issue #937) and the end of trip card: on by
## default; each card's own "Don't show again" turns it off. Kept in the
## save's settings, read by `wanted` and written by `set_wanted`.
func _review_row(title: String, about: String, wanted: Callable, set_wanted: Callable) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var flip := UiParts.small_button("", func(): pass)
	flip.toggle_mode = true
	var sm := get_node_or_null("/root/SaveManager")
	var save: Dictionary = sm.data if sm != null else {"settings": {}}
	var show := func(now: bool) -> void:
		flip.text = "%s: %s" % [title, _on_off(now)]
	flip.set_pressed_no_signal(wanted.call(save))
	show.call(wanted.call(save))
	flip.toggled.connect(func(now: bool):
		set_wanted.call(save, now)
		_save()
		Sound.play("ui_tap")
		show.call(now))
	col.add_child(flip)
	col.add_child(label(about, 7, Color("9fc3d6"), true))
	return col


## Report issue (issue #475): a title, a description and what the game adds
## for debugging, sent as a GitHub issue the player posts from the browser.
func _report_row() -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	var report := UiParts.small_button(tr("Report issue"), func():
		var from := get_parent()
		close()
		ReportPanel.show_for(from))
	report.icon = HudIcons.icon("bug")
	col.add_child(report)
	col.add_child(label(tr("Something wrong? Tell us, and the game adds what we need to fix it."), 7, Color("9fc3d6"), true))
	return col


## About: the website's privacy policy and Terms of Service, which open in a
## browser tab, and the licenses, which are in the game. Google Play wants the
## privacy policy inside the app, and Godot its notice with every copy.
func _about_rows() -> void:
	box.add_child(label(tr("The privacy policy and the terms open on the game's website."), 7, Color("9fc3d6"), true))
	box.add_child(UiParts.small_button(tr("Privacy policy"), func(): Credits.open_url(Credits.from_app(Credits.link("privacy")))))
	box.add_child(UiParts.small_button(tr("Terms of Service"), func(): Credits.open_url(Credits.from_app(Credits.link("terms")))))
	box.add_child(label(tr("The game engine and the fonts, and their licenses."), 7, Color("9fc3d6"), true))
	box.add_child(UiParts.small_button(tr("Licenses"), func(): LicensesPanel.show_for(self)))


## Quit game shows on a computer build (Steam, Linux, Windows, macOS), not on
## a phone or the web.
static func shows_quit(pc: bool, web: bool) -> bool:
	return pc and not web


## Saves (as closing the window does) and quits.
func quit_game() -> void:
	Sound.play("ui_tap")
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()


func _on_off(on: bool) -> String:
	return tr("On") if on else tr("Off")


func _percent(v: float) -> String:
	return tr("Off") if v <= 0.0 else "%d%%" % int(v)


func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("243447")
	track.border_color = Color("5a6988")
	track.set_border_width_all(1)
	track.content_margin_top = 2
	track.content_margin_bottom = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("feae34")
	fill.content_margin_top = 2
	fill.content_margin_bottom = 2
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := Image.create(7, 11, false, Image.FORMAT_RGBA8)
	knob.fill(Color("eef6fa"))
	for y in 11:
		knob.set_pixel(0, y, Color("181425"))
		knob.set_pixel(6, y, Color("181425"))
	for x in 7:
		knob.set_pixel(x, 0, Color("181425"))
		knob.set_pixel(x, 10, Color("181425"))
	var tex := ImageTexture.create_from_image(knob)
	slider.add_theme_icon_override("grabber", tex)
	slider.add_theme_icon_override("grabber_highlight", tex)


func _settings() -> Dictionary:
	var save := get_node_or_null("/root/SaveManager")
	if save == null:
		return {}
	if not save.data.has("settings"):
		save.data["settings"] = {}
	return save.data.settings


## The Wardrobe (Deovandski, 2026-12-24): the looks bought at the tailors',
## to change on any screen. Nothing here dresses Sinoi, who only wears his own
## things. A row for each kind he has a choice in, and what's on the screen
## follows at once (Styles.dress).
func _wardrobe_rows() -> void:
	var save: Dictionary = _saves().data
	var kinds := Styles.wardrobe(save)
	box.add_child(label(tr("Change the looks bought at the tailors here, on any screen.") if not kinds.is_empty() else tr("No looks bought yet. Tailors sell them in most towns, and they show up here."), 7, Color("9fc3d6"), true))
	for kind in kinds:
		box.add_child(_wardrobe_row(save, str(kind)))


func _wardrobe_row(save: Dictionary, kind: String) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.add_child(ShopFrame.rule())
	col.add_child(ShopFrame.heading(Styles.kind_icon(kind), Styles.kind_name(kind)))
	var row := UiParts.flow_row(4)
	var picture := Control.new()
	picture.custom_minimum_size = LookSwatch.SIZE
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if kind != Styles.BUTTONS:   # a button wears its own style
		row.add_child(picture)
	var buttons := {}
	var names := {}
	var mark := func() -> void:
		var now := Styles.active(save, kind)
		for id in buttons:
			var b: Button = buttons[id]
			b.set_pressed_no_signal(id == now)
			b.add_theme_color_override("font_pressed_color", Color("ffd166"))
			b.text = ("%s: %s" % [tr("In use"), names[id]]) if id == now else str(names[id])
		for old in picture.get_children():
			old.queue_free()
		if kind != Styles.BUTTONS:
			picture.add_child(LookSwatch.new(now) if kind == Styles.MINIGAMES else SkinSwatch.new(Styles.find(now)))
	for style in Styles.owned_of(save, kind):
		var id := str(style.id)
		var b := UiParts.small_button(tr(str(style.name)), func():
			Styles.use(save, id)
			if kind == Styles.MINIGAMES:
				Styles.preview = ""   # Dev Mode's look picker gives way
			_save()
			mark.call()
			Styles.dress(get_tree()))
		b.toggle_mode = true
		if kind == Styles.BUTTONS:
			b.theme = UiTheme.build(str(style.get("art", "button")))
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.set_meta("pad_id", id)
		buttons[id] = b
		names[id] = tr(str(style.name))
		if id == Styles.active(save, kind):
			b.set_meta("pad_start", true)
		row.add_child(b)
	mark.call()
	col.add_child(row)
	return col


func _save() -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		save.save_local()


func close() -> void:
	_save()
	super.close()
