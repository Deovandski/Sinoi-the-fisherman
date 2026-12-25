extends SceneTree
## The game's fourteen languages (issue #212): every .po is listed in the
## project, loads, says its own locale, keeps every %d/%s in the English order
## (GDScript fills them by position) and has its font.

var _failures := 0
const PLACEHOLDER := "%[-+0-9.*]*[sdfxXoc%]"


func _init() -> void:
	var langs: Dictionary = load("res://scripts/autoload/languages.gd").LIST
	var listed: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray())
	_check(langs.size() == 15 and langs.has("en"), "English plus fourteen languages")
	var re := RegEx.create_from_string(PLACEHOLDER)
	for code in langs:
		if code == "en":
			continue
		var path := "res://i18n/%s.po" % code
		_check(listed.has(path), "%s is listed in project.godot" % path)
		var t: Translation = load(path)
		if t == null:
			_check(false, "%s loads" % path)
			continue
		_check(t.locale == langs[code][0], "%s says it is %s (got %s)" % [path, langs[code][0], t.locale])
		_check(t.get_message("Settings") != "" and t.get_message("Settings") != "Settings", "%s translates Settings" % code)
		var ids := t.get_message_list()
		var bad := []
		for id in ids:
			var msg := String(t.get_message(id))
			if msg == "":
				continue
			if _order(re, id) != _order(re, msg):
				bad.append(id)
		_check(ids.size() > 700, "%s has the game's strings (%d)" % [code, ids.size()])
		_check(bad.is_empty(), "%s keeps the placeholders in order %s" % [code, str(bad.slice(0, 3))])
		var fonts: Dictionary = load("res://scripts/autoload/languages.gd").FONTS
		if fonts.has(code):
			_check(ResourceLoader.exists("res://assets/fonts/" + fonts[code]), "%s has its font" % code)
	# Plurals: Arabic has six forms, Japanese one.
	var ar: Translation = load("res://i18n/ar.po")
	var forms := {}
	for n in [0, 1, 2, 3, 11, 100]:
		forms[String(ar.get_plural_message("%d circle", "%d circles", n))] = true
	_check(forms.size() >= 4, "Arabic counts circles with its own plural forms (%d)" % forms.size())
	_shown_names(langs)
	_ok_means_two_things(langs)
	if _failures == 0:
		print("ALL OK")
	quit(_failures)


## "OK" is a button and, in Beat Notes, a so-so hit. Some languages have a word
## for each, so the hit has a context of its own: tr("OK", "a hit").
func _ok_means_two_things(langs: Dictionary) -> void:
	for code in langs:
		if code == "en":
			continue
		var t: Translation = load("res://i18n/%s.po" % code)
		var button := String(t.get_message("OK"))
		var hit := String(t.get_message("OK", "a hit"))
		_check(button != "" and hit != "", "%s has both kinds of OK" % code)
		if code in ["zh", "ko", "vi", "ar"]:
			_check(button != hit, "%s: the OK button isn't the so-so hit (%s)" % [code, button])


## Names the game shows out of its data, which tr() gets as a variable: every
## one is in every .po, so none shows in English.
func _shown_names(langs: Dictionary) -> void:
	var names := {}
	for wet in ["none", "some", "all"]:
		for way in ["Shared", "Private"]:
			names[way + {"none": " Wagon", "some": " Wagon and Boat", "all": " Boat"}[wet]] = true
	for w in load("res://scripts/map/waters.gd").data().get("waters", []):
		names[str(w.name)] = true
	for t in load("res://scripts/map/barter.gd").treasures():
		names[str(t.name)] = true
		names[str(t.about)] = true
	for e in load("res://scripts/map/road_events.gd").config().get("events", []):
		for r in e.get("regions", []):
			names[str(r)] = true
	var catalog: GDScript = load("res://scripts/art/asset_catalog.gd")
	for c in catalog.categories():
		names[catalog.category_name(c)] = true
	for code in langs:
		if code == "en":
			continue
		var t: Translation = load("res://i18n/%s.po" % code)
		var missing := names.keys().filter(func(n): return String(t.get_message(n)) == "")
		_check(missing.is_empty(), "%s has every way to travel, water, treasure, region and art folder %s" % [code, str(missing.slice(0, 3))])


func _order(re: RegEx, text: String) -> Array:
	var out := []
	for m in re.search_all(text):
		if m.get_string() != "%%":
			out.append(m.get_string())
	return out


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok   ", what)
	else:
		_failures += 1
		print("  FAIL ", what)
