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
## - Web crash (issue #479): when the engine crashes, the browser just stops
##   its frames and the last picture stays on screen, as if nothing happened.
##   The page then covers it with "The game crashed" and a Reload button (in
##   the player's language, words set below), writes the save and the error
##   log to the browser's storage, and leaves the dead engine alone after.

const WEB_JS := """
	if (!window.sinoiLifecycle) {
		window.sinoiLifecycle = true;
		document.addEventListener('visibilitychange', function () {
			if (window.sinoiCrashed) { return; }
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
			if (window.sinoiCrashed) { return; }
			var g = window.sinoiGodot;
			if (window.sinoiToBackground) { window.sinoiToBackground(); }
			if (g && g.fs && g.fs.is_persistent()) { g.fs.sync(); }
		});
		// The engine crashed (issue #479): WebAssembly stops with a RuntimeError
		// and Godot draws no more frames. Show it, and keep what it wrote.
		window.addEventListener('error', function (e) {
			var err = e.error;
			if (window.sinoiCrashed || !err || !(err instanceof WebAssembly.RuntimeError || err.name === 'RuntimeError')) { return; }
			window.sinoiCrashed = true;
			var g = window.sinoiGodot;
			try { if (g && g.fs && g.fs.is_persistent()) { g.fs.sync(); } } catch (x) {}
			try { var ctx = g && g.audio ? g.audio.ctx : null; if (ctx && ctx.state === 'running') { ctx.suspend(); } } catch (x) {}
			var w = window.sinoiCrashWords || {};
			var cover = document.createElement('div');
			cover.id = 'sinoi-crashed';
			cover.setAttribute('role', 'alertdialog');
			cover.setAttribute('aria-modal', 'true');
			cover.setAttribute('aria-labelledby', 'sinoi-crashed-title');
			cover.lang = w.lang || 'en';
			cover.dir = w.dir || 'ltr';
			cover.style.cssText = 'position:fixed;inset:0;z-index:2147483647;display:flex;align-items:center;justify-content:center;padding:24px;background:rgba(10,18,30,0.92);color:#f4ead2;font:16px/1.4 system-ui,sans-serif;text-align:center';
			var box = document.createElement('div');
			box.style.cssText = 'max-width:320px;padding:20px;border:2px solid #f0b23c;border-radius:6px;background:#14233a';
			var title = document.createElement('h1');
			title.id = 'sinoi-crashed-title';
			title.style.cssText = 'margin:0 0 10px;font-size:20px;color:#f0b23c';
			title.textContent = w.title || 'The game crashed';
			var text = document.createElement('p');
			text.style.cssText = 'margin:0 0 16px';
			text.textContent = w.text || 'Sorry! Reload to play again. The game will offer to report what happened.';
			var button = document.createElement('button');
			button.type = 'button';
			button.style.cssText = 'min-height:44px;padding:8px 24px;border:1px solid #f0b23c;border-radius:4px;background:#f0b23c;color:#14233a;font:600 16px system-ui,sans-serif;cursor:pointer';
			button.textContent = w.reload || 'Reload';
			button.addEventListener('click', function () { location.reload(); });
			box.appendChild(title);
			box.appendChild(text);
			box.appendChild(button);
			cover.appendChild(box);
			document.body.appendChild(cover);
			button.focus();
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
			_set_crash_words()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			to_background(true)
		NOTIFICATION_APPLICATION_RESUMED:
			to_foreground()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save()
			BugReport.stop()
		NOTIFICATION_TRANSLATION_CHANGED:
			_set_crash_words()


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


## The web crash cover's words (issue #479), in the player's language: the
## page can't ask the engine once it has crashed, so they wait there.
func _set_crash_words() -> void:
	if not OS.has_feature("web") or not is_inside_tree():
		return
	var locale := TranslationServer.get_locale()
	var words := {
		"title": tr("The game crashed"),
		"text": tr("Sorry! Reload to play again. The game will offer to report what happened."),
		"reload": tr("Reload"),
		"lang": locale.replace("_", "-"),
		"dir": "rtl" if locale.begins_with("ar") else "ltr",
	}
	JavaScriptBridge.eval("window.sinoiCrashWords = %s;" % JSON.stringify(words), true)
