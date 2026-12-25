class_name Credits
extends RefCounted
## The credits, links and one-line description, from data/credits.json (the
## one source shared with the website; see CLAUDE.md, "One source").

const PATH := "res://data/credits.json"

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(PATH, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		if typeof(parsed) == TYPE_DICTIONARY:
			_data = parsed
		else:
			push_error("Credits: can't read %s" % PATH)
	return _data


static func support_text() -> String:
	return str(data().get("support_text", ""))


## A link by name: "amazon", "world_lore", "series", "github", "website",
## "deovandski", "wizard_deo", "ai", "privacy", "terms", "languages", "soundtrack_youtube" or
## "soundtrack_suno".
static func link(link_name: String) -> String:
	return str(data().get("links", {}).get(link_name, ""))


## Marks a link to the game's own website as opened from the game (issue
## #354): the site then hides what offers the game (its hero, playing in the
## browser, installing it; site/style.css, .from-app). Other links unchanged.
const FROM_APP := "src=inAppInfo"


static func from_app(url: String) -> String:
	var site := link("website")
	if site == "" or not url.begins_with(site) or url.contains(FROM_APP):
		return url
	var at := url.find("#")
	var hash := url.substr(at) if at >= 0 else ""
	var base := url.left(at) if at >= 0 else url
	return base + ("&" if base.contains("?") else "?") + FROM_APP + hash


## Opens link `link_name` in a new browser tab (see open_url).
static func open(link_name: String) -> void:
	open_url(link(link_name))


## Opens `url` in a new browser tab, never in a browser inside the game
## (Deovandski, 2026-12-05, issue #313: "have it so that it opens a new tab
## instead of a browser within the game"). On the web, a new tab; in the
## installed app on Android, where a link would open in a browser view inside
## the app, an intent hands it to Chrome itself (or, without Chrome, the
## fallback opens the page); elsewhere the system browser.
static func open_url(url: String) -> void:
	if url == "":
		return
	if OS.has_feature("web"):
		var in_app := bool(JavaScriptBridge.eval("/Android/.test(navigator.userAgent) && (window.matchMedia('(display-mode: standalone)').matches || window.matchMedia('(display-mode: fullscreen)').matches)", true))
		if in_app and url.begins_with("https://"):
			var intent := "intent://%s#Intent;scheme=https;package=com.android.chrome;S.browser_fallback_url=%s;end" % [url.trim_prefix("https://"), url.uri_encode()]
			JavaScriptBridge.eval("window.location.href = %s;" % JSON.stringify(intent), true)
		else:
			JavaScriptBridge.eval("window.open(%s, '_blank', 'noopener');" % JSON.stringify(url), true)
		return
	OS.shell_open(url)


## The Support us screen's words (issue #96): "maker" or "series".
static func support_screen(part: String) -> String:
	return str(data().get("support_screen", {}).get(part, ""))
