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
## - Anywhere it can't open (the Android app, which would need a native
##   plugin and a Gradle build; desktop browsers without a share sheet; a
##   share that fails): the text and link go to the clipboard and `on_note`
##   gets a line saying so, to show the player.
## `on_note` also gets "" when the sheet opened (nothing to say).

## The share sheet's answer, kept on the page by the JavaScript below.
const _RESULT := "window.sinoiShareResult"


static func share(owner: Node, title: String, text: String, url: String, on_note: Callable) -> void:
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
