extends SceneTree
## The buttons' glyphs and the Button style setting (issue #536; white paper
## chapter 15): every style draws every binding, positions not letters,
## the style follows the controller or the player's choice, and a remap
## changes the glyph.
##   godot --headless --path game -s res://tests/test_button_glyph.gd
## Exits with code 1 on failure.

var _failures := 0
var _pad: Node


func _initialize() -> void:
	await process_frame
	_pad = root.get_node_or_null("PadInput")
	if _pad == null:
		_pad = load("res://scripts/autoload/pad_input.gd").new()
		_pad.name = "PadInput"
		root.add_child(_pad)
		await process_frame
	_pad.reset_controls()
	_sizes()
	_positions()
	_detection()
	_style_setting()
	_follows_bindings()
	_in_the_box()
	await _button_text()
	_pad.reset_controls()
	_pad.use("touch")
	if _failures == 0:
		print("All button glyph tests passed.")
	quit(1 if _failures > 0 else 0)


## Every input in the defaults, plus the d-pad, sticks, Menu and View, in every
## style: drawn, 9 tall, with something on it.
func _sizes() -> void:
	var inputs: Array = ["dpad", "lstick", "rstick", ["button", JOY_BUTTON_START], ["button", JOY_BUTTON_BACK],
			["button", JOY_BUTTON_DPAD_UP], ["button", JOY_BUTTON_PADDLE1], ["button", JOY_BUTTON_LEFT_STICK]]
	for action in _pad.DEFAULTS:
		for device in ["pad", "key"]:
			inputs.append_array(_pad.DEFAULTS[action][device])
	for style in ButtonGlyph.STYLES:
		for input in inputs:
			var img := ButtonGlyph.draw(input, style)
			_check(img.get_height() == ButtonGlyph.H and img.get_width() >= 7 and img.get_width() <= 19, "%s %s is 9 tall and small (%dx%d)" % [style, str(input), img.get_width(), img.get_height()])
			_check(not img.is_invisible(), "%s %s has something drawn" % [style, str(input)])
	for face in [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y]:
		_check(ButtonGlyph.draw(["button", face], "xbox").get_size() == Vector2i(9, 9), "face buttons are 9 x 9")
	# Keys with no letters to draw still get a cap, never an empty glyph.
	_check(not ButtonGlyph.draw(KEY_SECTION, "xbox").is_invisible(), "a key we have no letters for still draws a cap")


## Godot's A is the bottom button: an A on Xbox and the Deck, a B on a Switch,
## a cross on a PlayStation. The shoulders take each controller's names.
func _positions() -> void:
	var a := ["button", JOY_BUTTON_A]
	var b := ["button", JOY_BUTTON_B]
	_check(_same(ButtonGlyph.draw(a, "switch"), _letter_on_deck("B")), "a Switch's bottom button says B")
	_check(_same(ButtonGlyph.draw(b, "switch"), _letter_on_deck("A")), "and its right button says A")
	_check(_same(ButtonGlyph.draw(a, "deck"), _letter_on_deck("A")), "the Deck's bottom button says A")
	_check(not _same(ButtonGlyph.draw(a, "ps"), ButtonGlyph.draw(a, "deck")), "a PlayStation's bottom button is a shape, not a letter")
	_check(not _same(ButtonGlyph.draw(a, "xbox"), ButtonGlyph.draw(a, "deck")), "Xbox's A is in its own colour")
	var lb := ["button", JOY_BUTTON_LEFT_SHOULDER]
	_check(ButtonGlyph.draw(lb, "switch").get_width() < ButtonGlyph.draw(lb, "ps").get_width(), "a Switch's L is narrower than L1")
	_check(_same(ButtonGlyph.draw(lb, "ps"), ButtonGlyph.draw(lb, "deck")), "PlayStation and the Deck both say L1")
	_check(not _same(ButtonGlyph.draw(lb, "xbox"), ButtonGlyph.draw(lb, "deck")), "Xbox says LB")


## The Deck's A drawn by hand: a letter on a dark face button.
func _letter_on_deck(letter: String) -> Image:
	var img := Image.create(9, 9, false, Image.FORMAT_RGBA8)
	ButtonGlyph._disc(img, ButtonGlyph.PAD, ButtonGlyph.RIM)
	ButtonGlyph._text(img, letter, Vector2i(3, 2), ButtonGlyph.INK)
	return img


## The style a controller gets, by its name and maker.
func _detection() -> void:
	_check(ButtonGlyph.style_for("Xbox Wireless Controller", 0x045e, false) == "xbox", "an Xbox pad is Xbox")
	_check(ButtonGlyph.style_for("DualSense Wireless Controller", 0, false) == "ps", "a DualSense is PlayStation, by name")
	_check(ButtonGlyph.style_for("Wireless Controller", 0x054c, false) == "ps", "a Sony pad is PlayStation, by maker")
	_check(ButtonGlyph.style_for("Nintendo Switch Pro Controller", 0, false) == "switch", "a Switch Pro is Switch")
	_check(ButtonGlyph.style_for("Pro Controller", 0x057e, false) == "switch", "a Nintendo pad is Switch, by maker")
	_check(ButtonGlyph.style_for("Steam Deck", 0x28de, false) == "deck", "the Deck's own controls are the Deck")
	_check(ButtonGlyph.style_for("Steam Virtual Gamepad", 0x28de, true) == "deck", "Steam's virtual pad on a Deck is the Deck")
	_check(ButtonGlyph.style_for("Steam Virtual Gamepad", 0x28de, false) == "xbox", "Steam's virtual pad on a desktop is Xbox")
	_check(ButtonGlyph.style_for("", 0, true) == "deck", "no name on a Deck is the Deck")
	_check(ButtonGlyph.style_for("Some Generic Gamepad", 0x1234, false) == "xbox", "anything else is Xbox")


## Settings › Controls › Button style: Automatic or one of the four, kept in
## the controls file and read back.
func _style_setting() -> void:
	var changed := [0]
	var count := func() -> void: changed[0] += 1
	_pad.glyphs_changed.connect(count)
	_check(str(_pad.button_style) == "auto" and ButtonGlyph.style() == ButtonGlyph.detected(), "Automatic by default: the controller's style")
	_pad.set_button_style("ps")
	_check(ButtonGlyph.style() == "ps" and changed[0] == 1, "picking PlayStation draws PlayStation's buttons, and tells the prompts")
	_pad.load_controls()
	_check(str(_pad.button_style) == "ps", "the choice is kept on the device")
	_pad.set_button_style("not a style")
	_check(str(_pad.button_style) == "auto", "anything else is Automatic")
	_pad.set_button_style("switch")
	_pad.reset_controls()
	_check(str(_pad.button_style) == "auto", "Reset to default goes back to Automatic")
	_pad.glyphs_changed.disconnect(count)


## A prompt names an action, so it shows what that action is bound to now:
## the keyboard's key while the keyboard is in use, a remapped button after a
## remap.
func _follows_bindings() -> void:
	_pad.set_button_style("xbox")
	_pad.use("pad")
	_check(_same(ButtonGlyph.for_action("ui_cancel").get_image(), ButtonGlyph.draw(["button", JOY_BUTTON_B], "xbox")), "Back is B on a controller")
	_pad.use("keys")
	_check(_same(ButtonGlyph.for_action("ui_cancel").get_image(), ButtonGlyph.draw(KEY_ESCAPE, "xbox")), "and Esc on the keyboard")
	_pad.use("pad")
	_pad.remap("ui_cancel", "pad", ["button", JOY_BUTTON_PADDLE1])
	_check(_same(ButtonGlyph.for_action("ui_cancel").get_image(), ButtonGlyph.draw(["button", JOY_BUTTON_PADDLE1], "xbox")), "after a remap, Back shows R4")
	var row := ButtonGlyph.row_for("finger_1", "pad")
	_check(row != null and row.get_width() > 20, "Settings › Controls shows every button bound to finger 1 side by side")
	var keys := ButtonGlyph.row_for("ui_accept", "key")
	_check(keys != null and keys.get_width() == ButtonGlyph.draw(KEY_ENTER, "xbox").get_width() + 1 + ButtonGlyph.draw(KEY_SPACE, "xbox").get_width(), "Enter and the keypad's Enter are drawn once")


## Inside the fight box (#594): Xbox's coloured face buttons turned to grey
## blobs under the box's looks, so the box draws them in the Deck's style.
func _in_the_box() -> void:
	_pad.set_button_style("xbox")
	_check(ButtonGlyph.box_style() == "deck", "in the box, Xbox's buttons are drawn the Deck's way")
	_pad.set_button_style("ps")
	_check(ButtonGlyph.box_style() == "ps", "PlayStation's keep their own")
	_pad.use("pad")
	_check(_same(ButtonGlyph.for_action("finger_1", "", "deck").get_image(), ButtonGlyph.draw(["button", JOY_BUTTON_A], "deck")), "finger 1's button in a given style")
	_pad.set_button_style("auto")


## Buttons inside sentences (issue #539): {btn:…} tokens become glyphs, the
## sticks follow Swap the sticks, and the translation check keeps the tokens.
func _button_text() -> void:
	var p := ButtonText.parts("Hold {btn:ui_accept} then {btn:stick1}.")
	_check(p.size() == 5 and p[0] == "Hold " and p[1] == ["btn", "ui_accept"] and p[3] == ["btn", "stick1"] and p[4] == ".", "a sentence splits into words and buttons")
	_check(ButtonText.parts("no buttons") == ["no buttons"], "plain words stay as they are")
	_pad.reset_controls()
	_check(_same(ButtonGlyph.named("stick1")[0].get_image(), ButtonGlyph.tex("lstick").get_image()), "finger 1's stick is the left one")
	_pad.set_swap_sticks(true)
	_check(_same(ButtonGlyph.named("stick1")[0].get_image(), ButtonGlyph.tex("rstick").get_image()), "after Swap the sticks, the right one")
	_pad.reset_controls()
	_check(ButtonGlyph.named("tabs").size() == 2 and ButtonGlyph.named("nothing").is_empty(), "tabs are L1 and R1; an unknown name draws nothing")
	var label := ButtonText.new("In a fight, finger 1 moves with {btn:stick1}.", 7)
	root.add_child(label)
	await process_frame
	_check(not label.get_parsed_text().contains("{btn:"), "no token is left as text")
	_check(label.custom_minimum_size.x > 0.0 and label.custom_minimum_size.x < 60.0, "its narrowest is a word, so it wraps on a small screen")
	label.queue_free()
	# Every translation of a sentence with buttons keeps them (game_i18n.py
	# apply refuses one that doesn't).
	for code in ["de", "ja", "ar"]:
		var po := FileAccess.get_file_as_string("res://i18n/%s.po" % code)
		var at := po.find("msgid \"In a fight, finger 1 moves with {btn:stick1}")
		var msgstr := po.substr(po.find("msgstr", at), 400).get_slice("\n", 0)
		_check(at >= 0 and msgstr.count("{btn:stick1}") == 1 and msgstr.count("{btn:stick2}") == 2, "%s keeps the stick tokens" % code)


func _same(a: Image, b: Image) -> bool:
	return a.get_size() == b.get_size() and a.get_data() == b.get_data()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)
