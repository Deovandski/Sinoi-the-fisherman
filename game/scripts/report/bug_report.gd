class_name BugReport
extends RefCounted
## Reporting a problem (issue #475; Deovandski, 2026-12-10: "On app crash,
## have the option for the user to open an issue on the repo. Everything is
## public anyways so that should be possible. Also give the option for user to
## "Report issue" on setting which will capture a bunch of stuff that you can
## use to debug and have a box they enter the title and description and that
## creates a ticket as well").
##
## The game never sends anything itself ("Nothing reaches another site by
## itself"): a report is GitHub's new-issue page, opened in the browser with
## the title, the player's words and what the game adds for debugging filled
## in. The player sees it all first and presses Submit there.
##
## A crash: start() marks the session as running; a clean exit, or going to
## the background, clears the mark (stop()). A mark still there at the next
## start means the game closed unexpectedly, and the main menu offers to
## report it, with the errors that session left (ErrorLog).
## Where the mark lives: user://running, but on the web the browser's local
## storage (issue #505; Deovandski: "this message is appearing after every
## update"). The web's user:// files reach the browser's storage a moment
## after they change, and a page being reloaded (the update button, a pull
## to refresh) is gone before that moment, so the mark's removal was lost and
## every update looked like a crash. Local storage is written at once.
##
##   BugReport.start()                       # Lifecycle, at launch
##   BugReport.crashed()                     # true if the last session didn't end well
##   BugReport.url(title, words, info(save)) # the new-issue address
##   BugReport.send(title, words, save)      # opens it

const RUNNING := "user://running"
## The web's mark (issue #505), in the browser's local storage.
const WEB_KEY := "sinoi-running"
## The longest address browsers and GitHub take comfortably.
const MAX_URL := 7500

static var logger: ErrorLog
static var _crashed := false
static var _previous: PackedStringArray = []
static var _started := false


## At launch: was the last session cut short? Then mark this one as running
## and start listening for errors.
static func start() -> void:
	if _started:
		return
	_started = true
	if _web():
		# A string back, never a bare true/false: a JavaScript boolean from
		# eval() didn't compare as one, and the script stopped here.
		var was: Variant = JavaScriptBridge.eval("(function () { try { return localStorage.getItem('%s') || ''; } catch (e) { return ''; } })()" % WEB_KEY, true)
		_crashed = was is String and was != ""
		# The file mark from before #505 is ignored (it was left by every
		# reload), and goes.
		if FileAccess.file_exists(RUNNING):
			DirAccess.remove_absolute(RUNNING)
	else:
		_crashed = FileAccess.file_exists(RUNNING)
	_previous = ErrorLog.previous()
	if FileAccess.file_exists(ErrorLog.PATH):
		DirAccess.remove_absolute(ErrorLog.PATH)
	logger = ErrorLog.new()
	OS.add_logger(logger)
	print("BugReport: the last session %s" % ("closed unexpectedly" if _crashed else "ended well"))
	mark()


## The session is running (again, after the background).
static func mark() -> void:
	if _web():
		JavaScriptBridge.eval("try { localStorage.setItem('%s', new Date().toISOString()); } catch (e) {}" % WEB_KEY, true)
		return
	var f := FileAccess.open(RUNNING, FileAccess.WRITE)
	if f != null:
		f.store_string(Time.get_datetime_string_from_system(true))
		f.close()


## The session ended well (or went to the background, where the system may
## close it without a crash).
static func stop() -> void:
	if _web():
		JavaScriptBridge.eval("try { localStorage.removeItem('%s'); } catch (e) {}" % WEB_KEY, true)
		return
	if FileAccess.file_exists(RUNNING):
		DirAccess.remove_absolute(RUNNING)


## On the web the mark lives in local storage (issue #505).
static func _web() -> bool:
	return OS.has_feature("web")


## True if the last session ended without stop(): the game crashed or was
## killed while on screen. Cleared once the player has answered.
static func crashed() -> bool:
	return _crashed


static func forget_crash() -> void:
	_crashed = false


## The errors the crashed session left, oldest first.
static func previous_errors() -> PackedStringArray:
	return _previous


## What the game adds to a report for debugging: the version, the device,
## the screen, the language, where the player is in the game, and the last
## errors. Plain English lines, the same in every language (it's for us).
static func info(save: Dictionary, crash := false) -> String:
	var lines: Array[String] = []
	lines.append("Game: Sinoi the Fisherman %s" % str(ProjectSettings.get_setting("application/config/version", "?")))
	lines.append("System: %s %s" % [OS.get_name(), OS.get_version()])
	var model := OS.get_model_name()
	if model != "" and model != "GenericDevice":
		lines.append("Device: %s" % model)
	if OS.has_feature("web"):
		var agent: Variant = JavaScriptBridge.eval("navigator.userAgent", true)
		if agent != null:
			lines.append("Browser: %s" % str(agent).left(200))
		var installed: Variant = JavaScriptBridge.eval("window.matchMedia('(display-mode: standalone)').matches || window.matchMedia('(display-mode: fullscreen)').matches", true)
		lines.append("Installed app: %s" % ("yes" if bool(installed) else "no"))
	lines.append("Graphics: %s" % RenderingServer.get_video_adapter_name())
	var screen := DisplayServer.screen_get_size()
	var view := Vector2i(Engine.get_main_loop().root.get_visible_rect().size) if Engine.get_main_loop() is SceneTree else Vector2i.ZERO
	lines.append("Screen: %dx%d, game view %dx%d" % [screen.x, screen.y, view.x, view.y])
	var settings: Dictionary = save.get("settings", {})
	var lang := str(settings.get("language", ""))
	lines.append("Language: %s (device %s)" % [lang if lang != "" else "the device's", OS.get_locale()])
	lines.append("Battery saver: %s" % ("on" if bool(settings.get("battery_saver", false)) else "off"))
	lines.append_array(input_lines())
	var play: Dictionary = save.get("play", {})
	lines.append("Save: version %d, day %d, at %s, %d pearls" % [int(save.get("version", 0)), int(play.get("day", 0)), str(save.get("location", "?")), int(save.get("pearls", 0))])
	if Engine.get_main_loop() is SceneTree:
		var scene: Node = (Engine.get_main_loop() as SceneTree).current_scene
		if scene != null and scene.scene_file_path != "":
			lines.append("Screen open: %s" % scene.scene_file_path.get_file())
	var errors: PackedStringArray = _previous if crash else (logger.lines() if logger != null else PackedStringArray())
	if crash:
		lines.append("The game closed unexpectedly before this start.")
	if errors.is_empty():
		lines.append("Last errors: none")
	else:
		lines.append("Last errors%s:" % (" before it closed" if crash else ""))
		for e in errors:
			lines.append("- " + e)
	return "\n".join(lines)


## The body of the issue: the player's words, then the game's.
## The controllers and the input settings (#608; Deovandski: "On the Report
## Issue information it gathers, also add info on controller, inputs"): what
## played last, each controller connected (name, maker and product IDs), the
## button style, and every control setting that isn't the default.
static func input_lines(pad: Node = null) -> Array[String]:
	var lines: Array[String] = []
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		lines.append("Controllers: none")
	else:
		lines.append("Controllers:")
		for d in pads:
			var joy := Input.get_joy_info(d)
			lines.append("- %s (vendor %s, product %s)" % [Input.get_joy_name(d), str(joy.get("vendor_id", "?")), str(joy.get("product_id", "?"))])
	lines.append("Touch screen: %s" % ("yes" if DisplayServer.is_touchscreen_available() else "no"))
	if pad == null and Engine.get_main_loop() is SceneTree:
		pad = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("PadInput")
	if pad == null:
		return lines
	var style := str(pad.button_style)
	lines.append("Last input: %s; button style %s%s" % [str(pad.kind), style, (" (%s)" % ButtonGlyph.detected()) if style == "auto" else ""])
	lines.append("Swap sticks: %s; aim assist: %s; rumble: %s; hold to play: %s" % [_yes(bool(pad.swap_sticks)), _yes(bool(pad.aim_assist)), _yes(bool(pad.rumble)), _yes(bool(pad.hold_to_play))])
	lines.append("Pointer: %s (found %s); reel side: %s" % [str(pad.pointer), str(pad.pointer_seen) if str(pad.pointer_seen) != "" else "nothing yet", str(pad.reel_side)])
	var changed: Array[String] = []
	for action in pad.DEFAULTS:
		if pad.bindings.get(action, pad.DEFAULTS[action]) != pad.DEFAULTS[action]:
			changed.append(str(action))
	lines.append("Remapped: %s" % (", ".join(changed) if not changed.is_empty() else "nothing"))
	return lines


static func _yes(on: bool) -> String:
	return "on" if on else "off"


static func body(words: String, details: String) -> String:
	var text := words.strip_edges() if words.strip_edges() != "" else "(no description)"
	return "%s\n\n### From the game\n```\n%s\n```\n_Sent from Sinoi the Fisherman's Report issue._" % [text, details]


## GitHub's new-issue page with everything filled in. The details are cut
## from the oldest error down when the address would be too long.
static func url(title: String, words: String, details: String) -> String:
	var base := Credits.link("github").trim_suffix("/") + "/issues/new"
	var t := title.strip_edges() if title.strip_edges() != "" else "Problem report"
	var d := details
	var out := "%s?title=%s&body=%s" % [base, t.uri_encode(), body(words, d).uri_encode()]
	var lines := d.split("\n")
	while out.length() > MAX_URL and lines.size() > 1:
		var cut := -1
		for i in lines.size():
			if lines[i].begins_with("- "):
				cut = i
				break
		if cut < 0:
			cut = lines.size() - 1
		lines.remove_at(cut)
		d = "\n".join(lines)
		out = "%s?title=%s&body=%s" % [base, t.uri_encode(), body(words, d).uri_encode()]
	# Very long words (or a title): shortened before they're encoded, never the
	# address itself, which could end halfway through a "%E2%80%99" (#636).
	var w := words
	while out.length() > MAX_URL and (w.length() > 0 or t.length() > 20):
		var over := out.length() - MAX_URL
		var cut := maxi(1, over / 9)   # one character can encode to 9
		if w.length() > 0:
			w = w.left(maxi(w.length() - cut, 0))
		else:
			t = t.left(maxi(t.length() - cut, 20))
		out = "%s?title=%s&body=%s" % [base, t.uri_encode(), body(w, d).uri_encode()]
	return out


## Opens the report on GitHub in the browser.
static func send(title: String, words: String, save: Dictionary, crash := false) -> void:
	Credits.open_url(url(title, words, info(save, crash)))
