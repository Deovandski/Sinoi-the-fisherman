extends SceneTree
## The style shop (issues #576, #581): looks bought with balls, not backpack
## space. Forway sells the Sea glass and Rope & brass buttons; Driftwood is
## the free default. Run from the repo root:
##   godot --headless --path game -s res://tests/test_styles.gd
## Exits with code 1 on failure.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _initialize() -> void:
	_test_data()
	_test_buying()
	_test_theme()
	_test_save()
	if _failures == 0:
		print("All style tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	_check(Styles.default_of(Styles.BUTTONS) == "driftwood", "Driftwood is the default button style")
	var forway := Styles.sold_at("Forway").map(func(s): return str(s.id))
	_check(forway.has("sea_glass") and forway.has("rope"), "Forway sells Sea glass and Rope & brass (got %s)" % str(forway))
	_check(Styles.has_shop("Forway") and not Styles.has_shop("Sanbi"), "only Forway has a style shop for now")
	_check(str(Styles.shown_at("Forway")[0].id) == "driftwood", "the shop shows Driftwood first, to pick it again")
	for s in Styles.all():
		_check(str(s.name) != "" and str(s.get("about", "")) != "", "%s has a name and a line" % s.id)
		if str(s.kind) == Styles.BUTTONS:
			for state in ["normal", "hover", "pressed", "disabled"]:
				var path := UiTheme.BUTTON_ART % [str(s.art), state]
				var tex := Art.tex(path)
				_check(tex != null and tex.get_size() == Vector2(16, 16), "%s has a 16 x 16 %s frame (%s)" % [s.id, state, path])


func _test_buying() -> void:
	var save := SaveManagerScript.default_data()
	_check(Styles.active(save, Styles.BUTTONS) == "driftwood" and Styles.button_art(save) == "button", "a new game uses Driftwood")
	save.pearls = 10
	_check(not Styles.buy(save, "sea_glass") and int(save.pearls) == 10, "not enough balls: nothing bought, nothing paid")
	_check(not Styles.use(save, "sea_glass"), "a style he doesn't own can't be used")
	var price := int(Styles.find("sea_glass").price)
	save.pearls = price + 5
	_check(Styles.buy(save, "sea_glass") and int(save.pearls) == 5 and Styles.owns(save, "sea_glass"), "buying pays its price in balls and owns it")
	_check(not Styles.buy(save, "sea_glass") and int(save.pearls) == 5, "it can't be bought twice")
	_check(Styles.active(save, Styles.BUTTONS) == "driftwood", "buying alone doesn't change the look")
	_check(Styles.use(save, "sea_glass") and Styles.button_art(save) == "button_sea_glass", "used, every button takes its frames")
	_check(Styles.use(save, "driftwood") and Styles.button_art(save) == "button", "Driftwood can always be picked again")
	save.styles.buttons = "gone_style"
	_check(Styles.active(save, Styles.BUTTONS) == "driftwood", "a style that's no longer in the data falls back to Driftwood")


func _test_theme() -> void:
	var wood := UiTheme.build("button")
	var rope := UiTheme.build("button_rope")
	var w := wood.get_stylebox("normal", "Button") as StyleBoxTexture
	var r := rope.get_stylebox("normal", "Button") as StyleBoxTexture
	_check(w != null and r != null and w.texture != r.texture, "the theme draws buttons in the style it's given")
	_check(r.texture.resource_path.ends_with("button_rope_normal.png") or r.texture.get_size() == Vector2(16, 16), "Rope & brass uses its own frame")


func _test_save() -> void:
	var sm := SaveManagerScript.new()
	sm.data = SaveManagerScript.default_data()
	sm.data.pearls = 500
	Styles.buy(sm.data, "rope")
	Styles.use(sm.data, "rope")
	var text: String = sm.to_json()
	var other := SaveManagerScript.new()
	_check(other.apply_json(text).ok and Styles.active(other.data, Styles.BUTTONS) == "rope" and Styles.owns(other.data, "rope"), "what's owned and in use is kept in the save")
	Trip.start_over(other.data)
	_check(Styles.owns(other.data, "rope") and Styles.active(other.data, Styles.BUTTONS) == "rope", "a game over keeps the styles")
	var old := SaveManagerScript.new()
	_check(old.apply_json('{"format": "sinoi-save", "version": %d, "pearls": 5}' % SaveManagerScript.VERSION).ok and Styles.active(old.data, Styles.BUTTONS) == "driftwood", "a save with no styles uses Driftwood")
	sm.free()
	other.free()
	old.free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)
