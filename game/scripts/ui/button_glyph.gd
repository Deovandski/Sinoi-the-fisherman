class_name ButtonGlyph
extends RefCounted
## The controller's and keyboard's buttons, drawn at 1x for the prompts
## (issue #536; white paper chapter 15, Deovandski 2026-12-11: drawn in code
## by us, like the medals). Face buttons are 9 x 9; shoulders, triggers and
## keycaps are 9 tall and as wide as their label. No words inside a glyph:
## Menu and View are icons, and a key's name is its letters (ESC, TAB) or an
## icon (Shift, Enter, the arrows), so nothing here needs translating.
##
##   button.icon = ButtonGlyph.for_action("ui_cancel")   # B, or Esc on the keyboard
##   rect.texture = ButtonGlyph.tex(["button", JOY_BUTTON_A])
##   rect.texture = ButtonGlyph.tex("dpad")               # also "lstick", "rstick", "arrows"
##   rect.texture = ButtonGlyph.move()                    # the d-pad, or the arrow keys
##
## Positions, not letters: Godot's A is the bottom face button on every pad,
## so it's drawn as the controller in hand labels that spot (B on a Switch, a
## cross on a PlayStation), the way Steam Input does.
##
## The style: PadInput.button_style ("auto" or one of STYLES); "auto" goes by
## the connected controller (style_for()).

const STYLES := ["xbox", "ps", "switch", "deck"]
const H := 9

const INK := Color("eef6fa")
const PAD := Color("262b44")
const RIM := Color("8b9bb4")
const CAP := Color("e4e8ef")
const CAP_EDGE := Color("8b9bb4")
const CAP_INK := Color("181425")
const LIT := Color("fee761")

## Xbox's colours for A, B, X, Y.
const XBOX := {JOY_BUTTON_A: Color("3e8948"), JOY_BUTTON_B: Color("e43b44"), JOY_BUTTON_X: Color("0099db"), JOY_BUTTON_Y: Color("f7b52b")}
## What sits at each face position: a letter, or a PlayStation shape.
const FACE := {
	"xbox": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"},
	"deck": {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y"},
	"switch": {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X"},
	"ps": {JOY_BUTTON_A: "cross", JOY_BUTTON_B: "circle", JOY_BUTTON_X: "square", JOY_BUTTON_Y: "triangle"},
}
const PS_COLOURS := {"cross": Color("6b9bff"), "circle": Color("ff5a5f"), "square": Color("f0a0d0"), "triangle": Color("3fd0a0")}
## Shoulders and triggers, by style.
const SHOULDERS := {
	"xbox": ["LB", "RB", "LT", "RT"],
	"ps": ["L1", "R1", "L2", "R2"],
	"switch": ["L", "R", "ZL", "ZR"],
	"deck": ["L1", "R1", "L2", "R2"],
}

## A 3 x 5 pixel font: each letter's rows, "#" lit.
const FONT := {
	"A": [".#.", "#.#", "###", "#.#", "#.#"], "B": ["##.", "#.#", "##.", "#.#", "##."],
	"C": [".##", "#..", "#..", "#..", ".##"], "D": ["##.", "#.#", "#.#", "#.#", "##."],
	"E": ["###", "#..", "##.", "#..", "###"], "F": ["###", "#..", "##.", "#..", "#.."],
	"G": [".##", "#..", "#.#", "#.#", ".##"], "H": ["#.#", "#.#", "###", "#.#", "#.#"],
	"I": ["###", ".#.", ".#.", ".#.", "###"], "J": ["..#", "..#", "..#", "#.#", ".#."],
	"K": ["#.#", "#.#", "##.", "#.#", "#.#"], "L": ["#..", "#..", "#..", "#..", "###"],
	"M": ["#.#", "###", "###", "#.#", "#.#"], "N": ["##.", "#.#", "#.#", "#.#", "#.#"],
	"O": [".#.", "#.#", "#.#", "#.#", ".#."], "P": ["##.", "#.#", "##.", "#..", "#.."],
	"Q": [".#.", "#.#", "#.#", "##.", ".##"], "R": ["##.", "#.#", "##.", "#.#", "#.#"],
	"S": [".##", "#..", ".#.", "..#", "##."], "T": ["###", ".#.", ".#.", ".#.", ".#."],
	"U": ["#.#", "#.#", "#.#", "#.#", "###"], "V": ["#.#", "#.#", "#.#", "#.#", ".#."],
	"W": ["#.#", "#.#", "###", "###", "#.#"], "X": ["#.#", "#.#", ".#.", "#.#", "#.#"],
	"Y": ["#.#", "#.#", ".#.", ".#.", ".#."], "Z": ["###", "..#", ".#.", "#..", "###"],
	"0": ["###", "#.#", "#.#", "#.#", "###"], "1": [".#.", "##.", ".#.", ".#.", "###"],
	"2": ["##.", "..#", ".#.", "#..", "###"], "3": ["##.", "..#", ".#.", "..#", "##."],
	"4": ["#.#", "#.#", "###", "..#", "..#"], "5": ["###", "#..", "##.", "..#", "##."],
	"6": [".##", "#..", "###", "#.#", "###"], "7": ["###", "..#", ".#.", ".#.", ".#."],
	"8": ["###", "#.#", "###", "#.#", "###"], "9": ["###", "#.#", "###", "..#", "##."],
	"+": ["...", ".#.", "###", ".#.", "..."], "-": ["...", "...", "###", "...", "..."],
	"[": ["##.", "#..", "#..", "#..", "##."], "]": [".##", "..#", "..#", "..#", ".##"],
	"/": ["..#", "..#", ".#.", "#..", "#.."], ".": ["...", "...", "...", "...", ".#."],
	",": ["...", "...", "...", ".#.", "#.."], ";": ["...", ".#.", "...", ".#.", "#.."],
	"'": [".#.", ".#.", "...", "...", "..."], "=": ["...", "###", "...", "###", "..."],
	"`": ["#..", ".#.", "...", "...", "..."], "\\": ["#..", "#..", ".#.", "..#", "..#"],
}
## 5 x 5 icons: the PlayStation shapes, the keys drawn as icons, Menu and View.
const ICONS := {
	"cross": ["#...#", ".#.#.", "..#..", ".#.#.", "#...#"],
	"circle": [".###.", "#...#", "#...#", "#...#", ".###."],
	"square": ["#####", "#...#", "#...#", "#...#", "#####"],
	"triangle": ["..#..", ".#.#.", ".#.#.", "#...#", "#####"],
	"menu": ["#####", ".....", "#####", ".....", "#####"],
	"view": ["###..", "#.###", "###.#", "..#.#", "..###"],
	"shift": ["..#..", ".#.#.", "#...#", ".#.#.", ".###."],
	"enter": ["....#", "....#", ".#..#", "#####", ".#..."],
	"back": ["..###", ".#..#", "#...#", ".#..#", "..###"],
	"up": ["..#..", ".###.", "#.#.#", "..#..", "..#.."],
	"down": ["..#..", "..#..", "#.#.#", ".###.", "..#.."],
	"left": ["..#..", ".#...", "#####", ".#...", "..#.."],
	"right": ["..#..", "...#.", "#####", "...#.", "..#.."],
	"arrows": ["..#..", "..#..", "##.##", "..#..", "..#.."],
}
## Keys drawn as an icon, and keys drawn as a short word of letters.
const KEY_ICONS := {KEY_SHIFT: "shift", KEY_ENTER: "enter", KEY_KP_ENTER: "enter", KEY_BACKSPACE: "back",
		KEY_UP: "up", KEY_DOWN: "down", KEY_LEFT: "left", KEY_RIGHT: "right"}
const KEY_WORDS := {KEY_ESCAPE: "ESC", KEY_TAB: "TAB", KEY_CTRL: "CTRL", KEY_ALT: "ALT", KEY_META: "CMD",
		KEY_CAPSLOCK: "CAPS", KEY_DELETE: "DEL", KEY_INSERT: "INS", KEY_HOME: "HOME", KEY_END: "END",
		KEY_PAGEUP: "PGUP", KEY_PAGEDOWN: "PGDN"}

static var _cache := {}


## The style in use: the player's choice in Settings › Controls, or the
## connected controller's.
static func style() -> String:
	var pad := _pad()
	var chosen := str(pad.button_style) if pad != null else "auto"
	if chosen in STYLES:
		return chosen
	return detected()


## The style of the first connected controller ("xbox" when none or unknown).
static func detected() -> String:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		return style_for("", 0, OS.get_environment("SteamDeck") == "1")
	var info := Input.get_joy_info(pads[0])
	return style_for(Input.get_joy_name(pads[0]), int(info.get("vendor_id", 0)), OS.get_environment("SteamDeck") == "1")


## Which style a controller called `name`, from maker `vendor` (its USB
## vendor ID, 0 if unknown), gets; `on_deck` when the game runs on a Steam
## Deck (Steam sets SteamDeck=1 there), whose built-in controls Steam shows as
## a generic pad.
static func style_for(name: String, vendor: int, on_deck: bool) -> String:
	var n := name.to_lower()
	if vendor == 0x054c or n.contains("playstation") or n.contains("dualsense") or n.contains("dualshock") or n.contains("ps4") or n.contains("ps5") or n.contains("sony"):
		return "ps"
	if vendor == 0x057e or n.contains("nintendo") or n.contains("switch") or n.contains("joy-con") or n.contains("pro controller"):
		return "switch"
	if n.contains("steam deck") or n.contains("steam controller") or (on_deck and (n == "" or n.contains("steam") or n.contains("xbox 360") or n.contains("x-box 360"))):
		return "deck"
	return "xbox"


## The glyph for what `action` is bound to now: the keyboard's key while the
## keyboard is in use, otherwise the controller's first button. Null if
## nothing is bound.
static func for_action(action: String, device := "", in_style := "") -> Texture2D:
	var pad := _pad()
	if pad == null or not pad.bindings.has(action):
		return null
	var dev := device if device != "" else ("key" if str(pad.kind) == "keys" else "pad")
	var list: Array = pad.bindings[action].get(dev, [])
	return tex(list[0], in_style) if not list.is_empty() else null


## The glyph for a game's own button (FightMode.pad_buttons(), the face
## buttons): the controller's, or on the keyboard the key that plays it (#1064).
static func for_button(button: int, in_style := "") -> Texture2D:
	var pad := _pad()
	if pad != null and str(pad.kind) == "keys":
		if PadInput.FACE_KEYS.has(button):
			return tex(PadInput.FACE_KEYS[button], in_style)
		if PadInput.BUTTON_KEYS.has(button):
			return tex(PadInput.BUTTON_KEYS[button][0], in_style)
	return tex(["button", button], in_style)


## What turns the new fishing fight's reel for `ask` (LineReel): S and W, with
## Shift for fast, a trigger, or the stick on its side.
static func reel(ask: int) -> Array:
	var pad := _pad()
	if pad != null and pad.reel_on_keys():
		return [] if ask == LineReel.HOLD else reel_keys(ask < 0, absi(ask) == 2)
	if ReelView.way_now() == "buttons":
		return [] if ask == LineReel.HOLD else [reel_trigger(ask < 0)]
	return [tex("lstick" if _reel_on_left_stick() else "rstick")]


## The stick that has the hook there: the one on the other side.
static func hook() -> Array:
	return [tex("rstick" if _reel_on_left_stick() else "lstick")]


static func _reel_on_left_stick() -> bool:
	var pad := _pad()
	return pad != null and pad.reel_left()


static func reel_trigger(out: bool) -> Texture2D:
	return tex(["axis", JOY_AXIS_TRIGGER_LEFT if out else JOY_AXIS_TRIGGER_RIGHT])


## W to give line (`up`) or S to pull it in, and the key for fast.
static func reel_keys(up: bool, fast: bool) -> Array:
	var out := [tex(KEY_W if up else KEY_S)]
	var more := for_action("finger_2", "key") if fast else null
	if more != null:
		out.append(more)
	return out


## The glyph for the left (1) or right (2) side of a two-sided game (issue
## #1059; Deovandski: "it's using a and R1 when it's supposed to be L1 and
## R1"): finger 1's and finger 2's shoulder button when they have it, else the
## first thing they're bound to; Q and E on keys until the player picks their own.
static func for_side(n: int, in_style := "") -> Texture2D:
	var pad := _pad()
	if pad == null:
		return null
	if str(pad.kind) == "keys":
		return tex(pad.side_key(n), in_style) if pad.side_key(n) != KEY_NONE else for_action("finger_%d" % n, "key", in_style)
	var shoulder := JOY_BUTTON_LEFT_SHOULDER if n == 1 else JOY_BUTTON_RIGHT_SHOULDER
	for input in pad.bindings["finger_%d" % n].pad:
		if str(input[0]) == "button" and int(input[1]) == shoulder:
			return tex(["button", shoulder], in_style)
	return for_action("finger_%d" % n, "pad", in_style)


## The style for a glyph drawn inside the fight box (#590, #594): Xbox's
## coloured buttons turn to grey blobs under the box's looks (the LCD inks
## colours), so those take the Steam Deck's: the same letters, light on dark.
static func box_style() -> String:
	var s := style()
	return "deck" if s == "xbox" else s


## "Move": the d-pad on a controller, the arrow keys on the keyboard.
static func move() -> Texture2D:
	var pad := _pad()
	return tex("arrows" if pad != null and str(pad.kind) == "keys" else "dpad")


## The glyphs for a name used in prompts and in text ({btn:…}, ButtonText):
## an action PadInput binds, "move" (the d-pad or the arrow keys), "tabs" (L1
## and R1), "triggers" (L2 and R2: every carousel, #836), "ways" (the same, or
## Z and C: the world map's ways to travel), "stick1" / "stick2" (finger 1's
## and finger 2's stick, after Swap the sticks), "zoom" (zoom out and in,
## #939), or "dpad", "lstick", "rstick", "arrows".
static func named(what: String) -> Array:
	var pad := _pad()
	match what:
		"move":
			return [move()]
		"tabs":
			return [PadTabs.glyph(true), PadTabs.glyph(false)]
		"triggers":
			return [tex(["axis", JOY_AXIS_TRIGGER_LEFT]), tex(["axis", JOY_AXIS_TRIGGER_RIGHT])]
		"ways":   # how he travels, on the world map: a keyboard has no triggers
			if pad != null and str(pad.kind) == "keys":
				return TownStrip.KEYS.keys().map(func(k): return tex(k))
			return named("triggers")
		"stick1", "stick2":
			var swapped: bool = pad != null and bool(pad.swap_sticks)
			var left := (what == "stick1") != swapped
			return [tex("lstick" if left else "rstick")]
		"dpad", "lstick", "rstick", "arrows":
			return [tex(what)]
		"zoom":   # the world map's zoom out and in (issue #939)
			return [for_action("zoom_out"), for_action("zoom_in")].filter(func(t): return t != null)
	if pad != null and pad.bindings.has(what):
		var t := for_action(what)
		return [t] if t != null else []
	return []


## Every input bound to `action` side by side (Settings › Controls).
static func row_for(action: String, device: String) -> Texture2D:
	var pad := _pad()
	if pad == null or not pad.bindings.has(action):
		return null
	var list: Array = pad.bindings[action].get(device, [])
	if list.is_empty():
		return null
	var key := "row|%s|%s|%s" % [style(), device, str(list)]
	if _cache.has(key):
		return _cache[key]
	var images: Array[Image] = []
	var seen := {}
	var w := 0
	for input in list:
		var t := tex(input)
		if t == null:
			continue
		var data := t.get_image().get_data()
		if seen.has(data):   # Enter and the keypad's Enter look the same: draw it once
			continue
		seen[data] = true
		images.append(t.get_image())
		w += t.get_width() + (1 if w > 0 else 0)
	var img := Image.create(maxi(w, 1), H, false, Image.FORMAT_RGBA8)
	var x := 0
	for part in images:
		img.blit_rect(part, Rect2i(Vector2i.ZERO, part.get_size()), Vector2i(x, 0))
		x += part.get_width() + 1
	var out := ImageTexture.create_from_image(img)
	_cache[key] = out
	return out


## One input's glyph: ["button", JOY_BUTTON_*], ["axis", JOY_AXIS_*], a
## keycode, or "dpad", "lstick", "rstick".
static func tex(input: Variant, in_style := "") -> Texture2D:
	var s := in_style if in_style != "" else style()
	var key := "%s|%s" % [s, str(input)]
	if _cache.has(key):
		return _cache[key]
	var img := draw(input, s)
	var out := ImageTexture.create_from_image(img)
	_cache[key] = out
	return out


## The glyph as an image (for tex() and the tests).
static func draw(input: Variant, s: String) -> Image:
	if input is String:
		match str(input):
			"dpad":
				return _dpad("")
			"lstick":
				return _stick("L")
			"rstick":
				return _stick("R")
			"arrows":
				var img := Image.create(H, H, false, Image.FORMAT_RGBA8)
				_cap(img)
				_icon(img, ICONS["arrows"], Vector2i(2, 1), CAP_INK)
				return img
		return _keycap("?")
	if input is Array:
		var n := int(input[1])
		if str(input[0]) == "axis":
			if n == JOY_AXIS_TRIGGER_LEFT:
				return _shoulder(SHOULDERS[s][2])
			if n == JOY_AXIS_TRIGGER_RIGHT:
				return _shoulder(SHOULDERS[s][3])
			return _stick("L" if n <= JOY_AXIS_LEFT_Y else "R")
		return _button(n, s)
	return _key(int(input))


static func _button(n: int, s: String) -> Image:
	if FACE[s].has(n):
		return _face(n, s)
	match n:
		JOY_BUTTON_LEFT_SHOULDER:
			return _shoulder(SHOULDERS[s][0])
		JOY_BUTTON_RIGHT_SHOULDER:
			return _shoulder(SHOULDERS[s][1])
		JOY_BUTTON_LEFT_STICK:
			return _stick("L")
		JOY_BUTTON_RIGHT_STICK:
			return _stick("R")
		JOY_BUTTON_DPAD_UP:
			return _dpad("up")
		JOY_BUTTON_DPAD_DOWN:
			return _dpad("down")
		JOY_BUTTON_DPAD_LEFT:
			return _dpad("left")
		JOY_BUTTON_DPAD_RIGHT:
			return _dpad("right")
		JOY_BUTTON_START:
			return _pill_icon("+" if s == "switch" else "menu")
		JOY_BUTTON_BACK:
			return _pill_icon("-" if s == "switch" else "view")
		JOY_BUTTON_PADDLE1:
			return _shoulder("R4")
		JOY_BUTTON_PADDLE2:
			return _shoulder("L4")
		JOY_BUTTON_PADDLE3:
			return _shoulder("R5")
		JOY_BUTTON_PADDLE4:
			return _shoulder("L5")
	return _shoulder(str(n))


# --- Drawing ----------------------------------------------------------------------

## A round face button: Xbox's in its colours, the rest dark with the letter
## or shape in light (PlayStation's shapes in theirs).
static func _face(n: int, s: String) -> Image:
	var img := Image.create(H, H, false, Image.FORMAT_RGBA8)
	var fill := XBOX[n] as Color if s == "xbox" else PAD
	_disc(img, fill, RIM if s != "xbox" else fill.darkened(0.35))
	var mark := str(FACE[s][n])
	if ICONS.has(mark):
		_icon(img, ICONS[mark], Vector2i(2, 2), PS_COLOURS[mark])
	else:
		_text(img, mark, Vector2i(3, 2), INK)
	return img


## A 9 x 9 disc with a 1-pixel rim.
static func _disc(img: Image, fill: Color, rim: Color) -> void:
	for y in H:
		for x in H:
			var d := Vector2(x - 4, y - 4).length()
			if d <= 4.3:
				img.set_pixel(x, y, rim if d > 3.3 else fill)


## A shoulder, trigger or paddle: a dark pill with its label.
static func _shoulder(label: String) -> Image:
	var w := _text_width(label) + 4
	var img := Image.create(w, H, false, Image.FORMAT_RGBA8)
	_pill(img, PAD, RIM)
	_text(img, label, Vector2i(2, 2), INK)
	return img


## A pill with an icon in it (Menu, View, Switch's + and −).
static func _pill_icon(mark: String) -> Image:
	if FONT.has(mark):
		var img := Image.create(7, H, false, Image.FORMAT_RGBA8)
		_pill(img, PAD, RIM)
		_text(img, mark, Vector2i(2, 2), INK)
		return img
	var img := Image.create(9, H, false, Image.FORMAT_RGBA8)
	_pill(img, PAD, RIM)
	_icon(img, ICONS[mark], Vector2i(2, 2), INK)
	return img


static func _pill(img: Image, fill: Color, rim: Color) -> void:
	var w := img.get_width()
	for y in H:
		for x in w:
			var corner := (x == 0 or x == w - 1) and (y == 0 or y == H - 1)
			if corner:
				continue
			var edge := x == 0 or y == 0 or x == w - 1 or y == H - 1
			img.set_pixel(x, y, rim if edge else fill)


## A stick: a ring with L or R in it.
static func _stick(side: String) -> Image:
	var img := Image.create(H, H, false, Image.FORMAT_RGBA8)
	_disc(img, PAD, INK)
	_text(img, side, Vector2i(3, 2), INK)
	return img


## The d-pad, with one arm lit ("" lights all four: "move").
static func _dpad(lit: String) -> Image:
	var img := Image.create(H, H, false, Image.FORMAT_RGBA8)
	var arms := {"up": Rect2i(3, 0, 3, 3), "left": Rect2i(0, 3, 3, 3), "right": Rect2i(6, 3, 3, 3), "down": Rect2i(3, 6, 3, 3)}
	img.fill_rect(Rect2i(3, 3, 3, 3), PAD)
	for arm in arms:
		img.fill_rect(arms[arm], LIT if lit == "" or lit == arm else RIM)
	img.fill_rect(Rect2i(4, 4, 1, 1), RIM)
	return img


## A key: a light keycap with its letters, or an icon.
static func _key(code: int) -> Image:
	if KEY_ICONS.has(code):
		var img := Image.create(H, H, false, Image.FORMAT_RGBA8)
		_cap(img)
		_icon(img, ICONS[KEY_ICONS[code]], Vector2i(2, 1), CAP_INK)
		return img
	if code == KEY_SPACE:
		var img := Image.create(15, H, false, Image.FORMAT_RGBA8)
		_cap(img)
		img.fill_rect(Rect2i(3, 4, 9, 1), CAP_INK)
		img.fill_rect(Rect2i(3, 3, 1, 1), CAP_INK)
		img.fill_rect(Rect2i(11, 3, 1, 1), CAP_INK)
		return img
	var word: String = KEY_WORDS.get(code, OS.get_keycode_string(code).to_upper())
	return _keycap(word)


static func _keycap(word: String) -> Image:
	var shown := ""
	for c in word:
		if FONT.has(c):
			shown += c
	if shown == "":
		shown = "-"   # a key with no letters we can draw (a symbol in another layout)
	shown = shown.substr(0, 4)
	var w := maxi(_text_width(shown) + 4, H)
	var img := Image.create(w, H, false, Image.FORMAT_RGBA8)
	_cap(img)
	_text(img, shown, Vector2i((w - _text_width(shown)) / 2, 1), CAP_INK)
	return img


## A keycap: light top, darker bottom edge.
static func _cap(img: Image) -> void:
	var w := img.get_width()
	for y in H:
		for x in w:
			if (x == 0 or x == w - 1) and (y == 0 or y == H - 1):
				continue
			var c := CAP
			if x == 0 or x == w - 1 or y == 0:
				c = CAP_EDGE
			elif y >= H - 2:
				c = CAP_EDGE
			img.set_pixel(x, y, c)


static func _text_width(word: String) -> int:
	return maxi(word.length() * 4 - 1, 0)


static func _text(img: Image, word: String, at: Vector2i, colour: Color) -> void:
	var x := at.x
	for c in word:
		var rows: Array = FONT.get(c, [])
		for y in rows.size():
			var line: String = rows[y]
			for i in line.length():
				if line[i] == "#":
					img.set_pixel(x + i, at.y + y, colour)
		x += 4


static func _icon(img: Image, rows: Array, at: Vector2i, colour: Color) -> void:
	for y in rows.size():
		var line: String = rows[y]
		for i in line.length():
			if line[i] == "#":
				img.set_pixel(at.x + i, at.y + y, colour)


## Forgets the drawn glyphs (the style changed, or a test).
static func clear() -> void:
	_cache.clear()


static func _pad() -> Node:
	var loop := Engine.get_main_loop()
	if loop is SceneTree:
		return (loop as SceneTree).root.get_node_or_null("/root/PadInput")
	return null
