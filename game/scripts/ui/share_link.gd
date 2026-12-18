class_name ShareLink
extends RefCounted
## Shares a link through the phone's own share sheet (Messenger, WhatsApp,
## social media, text messages...) where the game can open it, and copies it
## otherwise (issue #198).
##
##   ShareLink.share(self, tr("Sinoi the Fisherman"), tr("Come fish with me"), url, func(note): _status.text = note)
##
## - Web (the /play/ page, on Android and iPhone): the browser's share sheet
##   (navigator.share). The press that calls this counts as the gesture the
##   browser needs.
## - The Android app (#215): the phone's own share sheet, through the game's
##   Android plugin (`SinoiShare`, android/sinoi-share/, added by game/addons/sinoi_share/).
## - Anywhere it can't open (desktop browsers without a share sheet; a share
##   that fails; an Android build without the plugin): the text and link go to
##   the clipboard and `on_note` gets a line saying so, to show the player.
## `on_note` also gets "" when the sheet opened (nothing to say).
##
## Pictures (the Journal's photo, #727): share_picture() hands a PNG to the
## same share sheets (the browser's with the file, the phone's), and
## save_picture() saves it: a download on the web, the system's save dialog
## elsewhere. The game itself sends nothing.

## The share sheet's answer, kept on the page by the JavaScript below.
const _RESULT := "window.sinoiShareResult"


## The Android app's share plugin (#215), or null where there's none.
static func android_plugin() -> Object:
	if OS.has_feature("android") and Engine.has_singleton("SinoiShare"):
		return Engine.get_singleton("SinoiShare")
	return null


static func share(owner: Node, title: String, text: String, url: String, on_note: Callable) -> void:
	var plugin := android_plugin()
	if plugin != null:
		plugin.call("shareText", title, "%s %s" % [text, url])
		on_note.call("")
		return
	if OS.has_feature("web") and _web_share(title, text, url):
		on_note.call("")
		# A refused share (no permission, nothing to share to) is only known
		# a moment later: copy it then.
		var timer := owner.get_tree().create_timer(1.5)
		timer.timeout.connect(func():
			if not is_instance_valid(owner):
				return
			if str(JavaScriptBridge.eval(_RESULT, true)) == "failed":
				on_note.call(_copy(text, url)))
		return
	on_note.call(_copy(text, url))


## Opens the browser's share sheet; false if the browser has none.
static func _web_share(title: String, text: String, url: String) -> bool:
	var data := JSON.stringify({"title": title, "text": text, "url": url})
	var js := """
		(function (d) {
			%s = 'open';
			if (!navigator.share) { return 'none'; }
			navigator.share(d).then(function () { %s = 'shared'; }).catch(function (e) {
				%s = (e && e.name === 'AbortError') ? 'cancelled' : 'failed';
			});
			return 'sheet';
		})(%s)
	""" % [_RESULT, _RESULT, _RESULT, data]
	return str(JavaScriptBridge.eval(js, true)) == "sheet"


static func _copy(text: String, url: String) -> String:
	DisplayServer.clipboard_set("%s %s" % [text, url])
	return TranslationServer.translate("Link copied. Paste it in a message or a post.")


## Shares a picture (PNG bytes) through the share sheet where there is one;
## elsewhere it saves it instead (save_picture). `on_note` gets a line to show,
## or "" when the sheet opened.
static func share_picture(owner: Node, png: PackedByteArray, file_name: String, text: String, on_note: Callable) -> void:
	var plugin := android_plugin()
	if plugin != null:
		var path := OS.get_cache_dir().path_join(file_name)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_buffer(png)
			file.close()
			plugin.call("shareImage", path, "image/png", text)
			on_note.call("")
			return
	if OS.has_feature("web"):
		var js := """
			(function (b64, name, text) {
				%s = 'open';
				var raw = atob(b64), bytes = new Uint8Array(raw.length);
				for (var i = 0; i < raw.length; i++) { bytes[i] = raw.charCodeAt(i); }
				var file = new File([bytes], name, {type: 'image/png'});
				if (!navigator.canShare || !navigator.canShare({files: [file]})) { return 'none'; }
				navigator.share({files: [file], text: text}).then(function () { %s = 'shared'; }).catch(function (e) {
					%s = (e && e.name === 'AbortError') ? 'cancelled' : 'failed';
				});
				return 'sheet';
			})(%s, %s, %s)
		""" % [_RESULT, _RESULT, _RESULT, JSON.stringify(Marshalls.raw_to_base64(png)), JSON.stringify(file_name), JSON.stringify(text)]
		if str(JavaScriptBridge.eval(js, true)) == "sheet":
			on_note.call("")
			return
	save_picture(png, file_name, on_note)


## Saves a picture (PNG bytes): a download on the web, the system's save
## dialog where there is one, else the game's own folder. `on_note` gets a
## line saying where.
static func save_picture(png: PackedByteArray, file_name: String, on_note: Callable) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(png, file_name, "image/png")
		on_note.call(TranslationServer.translate("Picture downloaded as %s.") % file_name)
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show(TranslationServer.translate("Save picture"), OS.get_system_dir(OS.SYSTEM_DIR_PICTURES),
			file_name, false, DisplayServer.FILE_DIALOG_MODE_SAVE_FILE, PackedStringArray(["*.png ; PNG"]),
			func(status: bool, paths: PackedStringArray, _filter: int):
				if not status or paths.is_empty():
					on_note.call(TranslationServer.translate("Not saved."))
					return
				var file := FileAccess.open(paths[0], FileAccess.WRITE)
				if file == null:
					on_note.call(TranslationServer.translate("Couldn't save the picture there."))
					return
				file.store_buffer(png)
				file.close()
				on_note.call(TranslationServer.translate("Picture saved.")))
		return
	var path := "user://".path_join(file_name)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(png)
		f.close()
	on_note.call(TranslationServer.translate("Picture saved in the game's folder: %s") % ProjectSettings.globalize_path(path))
