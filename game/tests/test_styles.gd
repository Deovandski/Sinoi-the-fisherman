extends SceneTree
## The style shop (issues #576, #581): looks bought with balls, not backpack
## space. Forway sells the Sea glass and Rope & brass buttons; Driftwood is
## the free default. Run from the repo root:
##   godot --headless --path game -s res://tests/test_styles.gd
## Exits with code 1 on failure.

const SaveManagerScript := preload("res://scripts/autoload/save_manager.gd")

var _failures := 0


func _initialize() -> void:
	Styles.device_path = "user://test_styles_device.json"
	DirAccess.remove_absolute(Styles.device_path)
	_test_data()
	_test_buying()
	_test_theme()
	_test_save()
	_test_device()
	_test_looks()
	_test_town_shops_628()
	_test_skins_632()
	_test_home_layers_702()
	DirAccess.remove_absolute(Styles.device_path)
	if _failures == 0:
		print("All style tests passed.")
	quit(1 if _failures > 0 else 0)


func _test_data() -> void:
	_check(Styles.default_of(Styles.BUTTONS) == "driftwood", "Driftwood is the default button style")
	var forway := Styles.sold_at("Forway").map(func(s): return str(s.id))
	_check(forway.has("sea_glass") and forway.has("rope"), "Forway sells Sea glass and Rope & brass (got %s)" % str(forway))
	for kingdom in ["Forway", "Sanbi", "Freeish", "Tolerideme"]:
		_check(Styles.has_shop(kingdom), "%s has a tailor shop" % kingdom)
	_check(not Styles.has_shop("Cruro"), "a village has none")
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


## Kept on the device too (Deovandski: "do both. Both save and device."): a
## brand-new save still owns, and uses, what was bought before.
func _test_device() -> void:
	DirAccess.remove_absolute(Styles.device_path)
	Styles.device_path = "user://test_styles_device2.json"
	var save := SaveManagerScript.default_data()
	save.erase("styles")
	save.pearls = 1000
	Styles.buy(save, "rope")
	Styles.use(save, "rope")
	_check(FileAccess.file_exists(Styles.device_path), "buying writes the device's copy")
	Styles.device_path = "user://test_styles_device3.json"   # forget what's cached
	Styles.device_path = "user://test_styles_device2.json"
	var fresh := {"pearls": 0}
	_check(Styles.owns(fresh, "rope") and Styles.active(fresh, Styles.BUTTONS) == "rope", "a save with no styles takes the device's")
	var other := SaveManagerScript.default_data()
	_check(Styles.owns(other, "rope"), "a new game still owns what the device bought")
	DirAccess.remove_absolute(Styles.device_path)
	Styles.device_path = "user://test_styles_device.json"


## The mini-games' looks (issue #576; Deovandski: "do the same LCD style as
## the default for all minigames. Then add 4 other as optional styles. The
## current style will be called 'Old as Gabiro' and be something the user can
## buy."): LCD free, Old as Gabiro and four more for sale, one per kingdom.
func _test_looks() -> void:
	var looks := Styles.of_kind(Styles.MINIGAMES)
	_check(Styles.default_of(Styles.MINIGAMES) == Styles.LCD, "the LCD look is every mini-game's default")
	_check(looks.size() == 7, "seven mini-game looks: the LCD, Old as Gabiro, four kingdoms and Fuhrair Frost (#628) (got %d)" % looks.size())
	var gabiro := Styles.find(Styles.FULL_COLOUR)
	_check(str(gabiro.get("name", "")) == "Old as Gabiro" and int(gabiro.get("price", 0)) > 0 and Styles.look_settings(Styles.FULL_COLOUR).is_empty(), "Old as Gabiro is today's full-colour look, for sale")
	for s in looks:
		if str(s.id) != Styles.FULL_COLOUR:
			var look: Dictionary = s.get("look", {})
			_check(look.has("backdrop") and look.has("ink") and (look.get("signals", []) as Array).size() == 5, "%s has its screen's colours and five signal inks" % s.id)
			var inks: Array = look.get("signals", [])
			var apart := true
			for i in inks.size():
				for j in range(i + 1, inks.size() - 1):   # white may share the plain ink
					if Color(str(inks[i])).is_equal_approx(Color(str(inks[j]))):
						apart = false
			_check(apart, "%s keeps gold, green, red and cyan apart" % s.id)
	var save := SaveManagerScript.default_data()
	_check(Styles.active(save, Styles.MINIGAMES) == Styles.LCD, "a new game plays in the LCD look")
	save.pearls = 1000
	_check(Styles.buy(save, Styles.FULL_COLOUR) and Styles.use(save, Styles.FULL_COLOUR) and Styles.active(save, Styles.MINIGAMES) == Styles.FULL_COLOUR, "Old as Gabiro can be bought and used")
	_check(Styles.active(save, Styles.BUTTONS) == "driftwood", "a mini-game look leaves the buttons alone")
	var at_forway := Styles.shown_at("Forway").map(func(s): return str(s.kind))
	_check(at_forway.find(Styles.MINIGAMES) > at_forway.rfind(Styles.BUTTONS), "the shop lists each kind together, buttons then mini-games")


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


## #628: a tailor shop in every market town Sinoi can reach; Flatland
## carries Gandew's and Fuhrair's (he never goes to Fuhrair); nothing is sold
## where he can't go.
func _test_town_shops_628() -> void:
	for place in Merchants.places():
		if Travel.is_village(place):   # a village has no tailor (#710)
			_check(not Styles.has_shop(place), "%s, a village, has no tailor" % place)
		else:
			_check(Styles.has_shop(place), "%s has a tailor shop" % place)
	var flatland := Styles.sold_at("Flatland").map(func(s): return str(s.id))
	_check(flatland.has("desert") and flatland.has("frost") and flatland.has("miners_steel"), "Flatland sells Gandew Desert, Fuhrair Frost and Miner's steel (%s)" % str(flatland))
	for s in Styles.all():
		for place in s.get("sold_at", []):
			_check(not Travel.off_limits(str(place)), "%s isn't sold at %s, where Sinoi never goes" % [s.id, place])
	_check(not Styles.look_settings("frost").is_empty(), "Fuhrair Frost has a look")


## #632: the eight skins: each kind has a free default (what the game had
## before), every sheet a skin names is there, they're bought and used like
## any style, and boat paint repaints the wood.
func _test_skins_632() -> void:
	var kinds := ["bobber", "line", "frame", "map_paper", "journal", "sky", "boat", "egua"]
	for kind in kinds:
		var d := Styles.default_of(kind)
		_check(d != "" and int(Styles.find(d).get("price", 1)) == 0, "%s has a free default (%s)" % [kind, d])
		_check(Styles.of_kind(kind).size() >= 4, "%s has things to buy" % kind)
		_check(Styles.kind_name(kind) != kind, "%s has a heading" % kind)
	_check(str(Styles.find(Styles.default_of("bobber")).art) == "fx/bobber" and str(Styles.find(Styles.default_of("sky")).art) == "menu/menu_sunset", "the defaults are the old float and sunset")
	for s in Styles.all():
		if str(s.kind) in ["bobber", "sky"]:
			var sheet := Sheet.open("res://assets/placeholder/" + str(s.art))
			_check(sheet != null and sheet.texture != null, "%s's sheet is there (%s)" % [s.id, s.art])
	var save: Dictionary = SaveManagerScript.default_data()
	save.pearls = 500
	_check(Styles.active(save, "line") == "plain_line", "the plain line to start with")
	_check(Styles.buy(save, "red_silk") and Styles.use(save, "red_silk") and Styles.active(save, "line") == "red_silk", "a line bought and used")
	_check(Styles.active(save, BUTTONS_KIND) == "driftwood", "buying a line leaves the buttons alone")
	var img := Image.create(2, 1, false, Image.FORMAT_RGBA8)
	img.set_pixel(0, 0, Color("b86f50"))   # wood
	img.set_pixel(1, 0, Color("c0cbdc"))   # grey, not wood
	var painted := BoatPaint.paint(ImageTexture.create_from_image(img), "2f6fb0").get_image()
	_check(painted.get_pixel(0, 0).b > painted.get_pixel(0, 0).r and painted.get_pixel(1, 0).is_equal_approx(Color("c0cbdc")), "boat paint repaints the wood only")


const BUTTONS_KIND := "buttons"


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)


## The home screen's layers (issue #702): the boat takes the paint, the rod
## the one he carries, and the True Sanbi King has his peek.
func _test_home_layers_702() -> void:
	var rods := Sheet.open(MenuScene.LAYERS + "menu_rod")
	for r in Gear.rods():
		var tag := "%s_%s" % [str(r.weight), str(r.ball)]
		_check(rods != null and rods.has_tag(tag), "the home screen has a rod for %s" % r.id)
	var save: Dictionary = SaveManagerScript.default_data()
	var starter := Gear.starter()
	_check(MenuScene.rod_tag(save) == "%s_%s" % [str(starter.weight), str(starter.ball)], "a new game shows the starter rod (%s)" % MenuScene.rod_tag(save))
	_check(MenuScene.rod_tag({}) == "light_pearl", "no save: the starter's look")
	for sheet in ["menu_boat", "menu_sinoi"]:
		var s := Sheet.open(MenuScene.LAYERS + sheet)
		_check(s != null and s.has_tag("sleep") and s.size == Vector2(240, 440), "%s lies on the sky's canvas" % sheet)
	_check(Sheet.open(MenuScene.LAYERS + "menu_sinoi").slice("zzz", 0).x >= 0.0, "Sinoi's layer marks his snore")
	# Things in the water (#703): 1 in 39 every second (#878; 3 s from #787, 9 before), then one
	# of the list. No roll while one plays, so a long one (the bottle, the
	# burial boat) is never cut off or doubled.
	_check(MenuScene.odds() == 39 and is_equal_approx(MenuScene.every(), 1.0), "1 in 39 every second (#878)")
	var events: Array = MenuScene.events_data().get("events", [])
	_check(events.size() >= 8 and str(events[0].id) == "king", "the King and the other seven are on the list")
	for e in events:
		var sheet := Sheet.open("res://assets/placeholder/" + str(e.sheet))
		_check(sheet != null and sheet.has_tag(str(e.get("tag", "play"))) and sheet.size == Vector2(240, 440) and sheet.length(str(e.get("tag", "play"))) > 0.0, "%s lies on the sky's canvas and plays" % e.id)
	var seen := {}
	for i in 800:
		seen[str(MenuScene.pick_event(i / 800.0).id)] = int(seen.get(str(MenuScene.pick_event(i / 800.0).id), 0)) + 1
	_check(seen.size() == events.size() and seen.values().all(func(n): return n == 100), "each event as likely as the others (%s)" % str(seen))
	var hull := Sheet.open(MenuScene.LAYERS + "menu_boat")
	var painted := BoatPaint.paint(hull.texture, "b03a3a")
	_check(painted != hull.texture, "the boat paint repaints the home screen's hull")
