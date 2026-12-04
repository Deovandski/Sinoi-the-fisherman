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
		var missing := 0
		var bad := []
		for id in ids:
			var msg := String(t.get_message(id))
			if msg == "":
				missing += 1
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
	if _failures == 0:
		print("ALL OK")
	quit(_failures)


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
