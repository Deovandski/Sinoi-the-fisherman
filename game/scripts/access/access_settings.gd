class_name AccessSettings
extends RefCounted
## Accessibility settings (issue #610; Deovandski picked them from Claude's
## proposal): kept on the device in user://access.json, apart from the save
## (so no save version), like the controls. Read anywhere as static values;
## the Access autoload does what needs a node (larger text, captions).
##
##   AccessSettings.high_contrast    # the fight box in greys, the colour that counts in white
##   AccessSettings.game_speed       # 1.0, 0.9, 0.8 or 0.7: the fight box's clock
##   AccessSettings.generous         # wider hit windows (data/access.json › generous)
##   AccessSettings.calm             # no flashing or strobing, gentler motion
##   AccessSettings.captions         # a word on screen for sounds that tell something
##   AccessSettings.one_hand         # on touch, the CPU plays a two-finger game's second finger
##   AccessSettings.reel_way         # how a thumb turns the new fishing fight's reel: REEL_WAYS
##   AccessSettings.left_handed      # control strips on the other side
##   AccessSettings.large_text       # every text a size up
##   AccessSettings.timing_offset    # ms this device's taps land late (#941; negative: early)

const PATH := "user://access.json"
const DATA := "res://data/access.json"
const KEYS := ["high_contrast", "game_speed", "generous", "calm", "captions", "one_hand", "reel_way", "left_handed", "large_text", "timing_offset"]

static var high_contrast := false
static var game_speed := 1.0
static var generous := false
static var calm := false
static var captions := false
static var one_hand := false
## "circles" anywhere on its side, two "buttons", "slide" up and down, or
## "auto": it turns by itself (Deovandski, 2027-01-02).
const REEL_WAYS := ["circles", "buttons", "slide", "auto"]
static var reel_way := "circles"
static var left_handed := false
static var large_text := false
static var timing_offset := 0   # ms (issue #941)
static var _loaded := false
static var _data := {}


static func load_settings() -> void:
	_loaded = true
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	high_contrast = bool(parsed.get("high_contrast", false))
	game_speed = clampf(float(parsed.get("game_speed", 1.0)), 0.5, 1.0)
	generous = bool(parsed.get("generous", false))
	calm = bool(parsed.get("calm", false))
	captions = bool(parsed.get("captions", false))
	one_hand = bool(parsed.get("one_hand", false))
	reel_way = str(parsed.get("reel_way", "")) if str(parsed.get("reel_way", "")) in REEL_WAYS else "circles"
	left_handed = bool(parsed.get("left_handed", false))
	large_text = bool(parsed.get("large_text", false))
	timing_offset = clamp_offset(int(parsed.get("timing_offset", 0)))


static func ensure() -> void:
	if not _loaded:
		load_settings()


static func save() -> void:
	SafeFile.write(PATH, JSON.stringify({"high_contrast": high_contrast, "game_speed": game_speed, "generous": generous, "calm": calm,
		"captions": captions, "one_hand": one_hand, "reel_way": reel_way, "left_handed": left_handed, "large_text": large_text,
		"timing_offset": timing_offset}, "\t"))


## A switch by name (Settings' rows): one of KEYS but game_speed and reel_way.
static func flag(key: String) -> bool:
	ensure()
	match key:
		"high_contrast": return high_contrast
		"generous": return generous
		"calm": return calm
		"captions": return captions
		"one_hand": return one_hand
		"left_handed": return left_handed
		"large_text": return large_text
	return false


static func set_flag(key: String, on: bool) -> void:
	ensure()
	match key:
		"high_contrast": high_contrast = on
		"generous": generous = on
		"calm": calm = on
		"captions": captions = on
		"one_hand": one_hand = on
		"left_handed": left_handed = on
		"large_text": large_text = on
	save()


## Back to the defaults (tests, and a fresh device).
static func reset() -> void:
	high_contrast = false
	game_speed = 1.0
	generous = false
	calm = false
	captions = false
	one_hand = false
	reel_way = "circles"
	left_handed = false
	large_text = false
	timing_offset = 0
	_loaded = true


static func data() -> Dictionary:
	if _data.is_empty():
		var file := FileAccess.open(DATA, FileAccess.READ)
		var parsed: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data


## The Game speed choices.
static func speeds() -> Array:
	return data().get("speeds", [1.0])


## How much wider a tuning number `key` of game `id` is (1.0 when it isn't).
static func widen(id: String, key: String) -> float:
	ensure()
	if not generous:
		return 1.0
	var g: Dictionary = data().get("generous", {})
	var keys: Array = (g.get("keys", {}) as Dictionary).get(FightCatalog.base(id), [])   # a land copy follows its original (#733)
	return float(g.get("by", 1.3)) if keys.has(key) else 1.0


## Whether game `id` moves its control strip for a left hand.
static func mirrors(id: String) -> bool:
	ensure()
	return left_handed and (data().get("left_handed", []) as Array).has(FightCatalog.base(id))


## The words shown for sound `name` with Sound cues on screen, or "".
static func caption(name: String) -> String:
	ensure()
	if not captions:
		return ""
	return str((data().get("captions", {}) as Dictionary).get(name, ""))


## A font size with Larger text on: a size up (7 to 8, 8 to 10, 10 to 12).
static func text_size(size: int) -> int:
	ensure()
	return int(round(size * 1.2)) if large_text else size


## Timing offset (issue #941): the setting's range and step, in ms.
static func offset_rules() -> Dictionary:
	return data().get("offset", {"min": -100, "max": 250, "step": 10})


static func clamp_offset(ms: int) -> int:
	var r := offset_rules()
	return clampi(ms, int(r.get("min", -100)), int(r.get("max", 250)))


## How late (in seconds) a tap in game `id` arrives on this device: the
## Timing offset for a game whose timing is the skill (data/access.json ›
## offset › games), 0 for the rest. A game judges its taps that much earlier.
static func late(id: String) -> float:
	ensure()
	if timing_offset == 0:
		return 0.0
	var games: Array = offset_rules().get("games", [])
	return timing_offset / 1000.0 if games.has(FightCatalog.base(id)) else 0.0
