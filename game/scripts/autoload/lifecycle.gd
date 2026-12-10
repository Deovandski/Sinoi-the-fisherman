extends Node
## When the app goes to the background (issue #119; Deovandski, 2026-12-03):
## the game saves and its sound stops; back in front, the sound comes back.
## Autoloaded as "Lifecycle".
##
## - Android: on pause (another app, the home screen, the screen off) and
##   resume. Godot's own pause didn't stop the music at once.
## - Web app: the page's "hidden" / "visible". In the background the browser
##   stops Godot's frames, so this runs straight from the browser's event:
##   save, then write the save to the browser's storage at once (Godot
##   normally does that on its next frame, which a hidden page never gets),
##   then suspend the browser's audio (it otherwise played on for a minute).
##   tools/web_postexport.py exposes Godot's file and audio objects for this
##   (window.sinoiGodot).
## - Desktop: closing the window saves.
## Each also tells BugReport (issue #475) the session ended well, so only a
## crash while on screen is offered as a report at the next start.

const WEB_JS := """
	if (!window.sinoiLifecycle) {
		window.sinoiLifecycle = true;
		document.addEventListener('visibilitychange', function () {
			var g = window.sinoiGodot;
			var ctx = g && g.audio ? g.audio.ctx : null;
			if (document.visibilityState === 'hidden') {
				if (window.sinoiToBackground) { window.sinoiToBackground(); }
				if (g && g.fs && g.fs.is_persistent()) { g.fs.sync(); }
				if (ctx && ctx.state === 'running') { ctx.suspend(); }
			} else {
				if (window.sinoiToForeground) { window.sinoiToForeground(); }
				if (ctx && ctx.state === 'suspended') { ctx.resume(); }
			}
		});
		// Closing or reloading the page while it's on screen is no crash (issue #475).
		window.addEventListener('pagehide', function () {
			var g = window.sinoiGodot;
			if (window.sinoiToBackground) { window.sinoiToBackground(); }
			if (g && g.fs && g.fs.is_persistent()) { g.fs.sync(); }
		});
	}
"""

var _web_callback: JavaScriptObject
var _web_front: JavaScriptObject
var background_count := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Was the last session cut short? Mark this one as running (issue #475).
	BugReport.start()
	if OS.has_feature("web"):
		_web_callback = JavaScriptBridge.create_callback(func(_args: Array): to_background(false))
		var window := JavaScriptBridge.get_interface("window")
		if window != null:
			window.sinoiToBackground = _web_callback
			_web_front = JavaScriptBridge.create_callback(func(_args: Array): BugReport.mark())
			window.sinoiToForeground = _web_front
			JavaScriptBridge.eval(WEB_JS, true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			to_background(true)
		NOTIFICATION_APPLICATION_RESUMED:
			to_foreground()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save()
			BugReport.stop()


## Saves; on Android also mutes everything (the web suspends its audio in JS).
func to_background(mute: bool) -> void:
	background_count += 1
	_save()
	BugReport.stop()   # the system may close it now: that's no crash (issue #475)
	if mute:
		AudioServer.set_bus_mute(0, true)


func to_foreground() -> void:
	AudioServer.set_bus_mute(0, false)
	BugReport.mark()


## Quitting (the back button on the main menu, or a test) is a clean end.
func _exit_tree() -> void:
	BugReport.stop()


func _save() -> void:
	var save := get_node_or_null("/root/SaveManager")
	if save != null:
		save.save_local()
