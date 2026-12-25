extends SceneTree
## Settings › About: the privacy policy and the Terms of Service on the game's
## own website, and the licenses of the engine and the fonts inside the game.
##   godot --headless --path game -s res://tests/test_about.gd

var _failures := 0


func _init() -> void:
	_test_links()
	_test_licenses()
	_test_panel()
	if _failures == 0:
		print("ABOUT OK")
	quit(1 if _failures > 0 else 0)


func _test_links() -> void:
	for id in ["privacy", "terms"]:
		var url := Credits.link(id)
		_check(url == Credits.link("website") + id + ".html", "%s is a page of the game's website" % id)
		_check(Credits.from_app(url).ends_with("?" + Credits.FROM_APP), "%s says it's opened from the game" % id)


func _test_licenses() -> void:
	_check(LicensesPanel.godot_text().contains("Godot Engine contributors"), "Godot's own notice is there")
	_check(LicensesPanel.godot_text().contains("Permission is hereby granted"), "and its license in full")
	var texts := LicensesPanel.license_texts()
	for id in texts:
		_check(_words(LicensesPanel.reflowed(texts[id])) == _words(texts[id]), "%s: laid out for the panel, not a word changes" % id)
	var parts := LicensesPanel.parts()
	_check(parts.size() > 50, "every part inside Godot is listed")
	for part in parts:
		var lines := str(part.notice).split("\n")
		_check(lines.size() >= 2 and lines[0].begins_with("© "), "%s names who holds the copyright" % part.name)
		# "Unlicense or MIT-0", "Expat and Zlib": each one has its text.
		for id in lines[-1].replace(", ", "|").replace(" and ", "|").replace(" or ", "|").split("|"):
			_check(str(texts.get(id, "")) != "", "%s: the %s license is there in full" % [part.name, id])


## Only the words: where the lines break doesn't matter.
func _words(text: String) -> String:
	return " ".join(text.replace("\n", " ").split(" ", false))


func _test_panel() -> void:
	var p := LicensesPanel.new()
	p.build()
	var said := "\n".join(p.box.find_children("*", "Label", true, false).map(func(l): return l.text))
	_check(_words(said).contains(_words(LicensesPanel.godot_text())), "the panel shows Godot's notice without a press")
	_check(said.contains("The Noto Project Authors"), "and the fonts'")
	p.free()


func _check(ok: bool, what: String) -> void:
	if ok:
		return
	_failures += 1
	push_error("FAIL: " + what)
	print("FAIL: " + what)
