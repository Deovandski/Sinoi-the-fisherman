class_name InsideFixture
extends RefCounted
## Towns with more than one view for the tests ("Inside a town"), made up here
## so that they never wait for the lore's: Gandew with its mountain cut open and
## an embassy of four floors, Sundeath seen from outside first and with one
## street he keeps to. The pictures are any the game has.
##
##   InsideFixture.on()    # until off(): the game's own data again

const OPEN := "160f"   # a walk row that's all town ground

static var _was := {}


static func on() -> void:
	off()
	var data := CityViews.data()
	_was = {"places": data.places.duplicate(true), "views": data.get("views", {}).duplicate(true)}
	var gandew: Dictionary = data.places.Gandew
	_clean(gandew)
	gandew.points = [
		_spot("gandew-gandew-embassy", "landmark", [546, 229], "Gandew Embassy"),
		_spot("gandew-sandal-rack-hostel", "landmark", [339, 290], "Sandal Rack Hostel"),
		_spot("gandew-grand-hall", "landmark", [279, 148], "Gandew's Grand Hall"),
	]
	gandew.doors = [
		_door("foot", [316, 372], "gandew-inside", "way-in"),
		_door("high", [330, 158], "gandew-inside", "high"),
		{"id": "embassy-door", "point": "gandew-gandew-embassy", "at": [546, 229], "to": "test-embassy", "arrive": "front-door"},
	]
	var sundeath: Dictionary = data.places.Sundeath
	_clean(sundeath)
	sundeath.enter = "sundeath-outside"
	sundeath.points = [
		_spot("sundeath-pharaohs", "landmark", [317, 139], "Pharaohs", "citizens"),
		_spot("sundeath-sundeath-embassy", "landmark", [500, 245], "Sundeath Embassy", "citizens"),
		_spot("market-1", "market", [294, 330], ""),
	]
	sundeath.doors = [_door("tunnel", [294, 388], "sundeath-outside", "main-door")]
	sundeath.walk = _open_ground()   # not the lore's, whose streets can change
	sundeath.ways = [{"id": "pathway-1", "points": [[294, 388], [294, 150], [420, 150]], "width": 12}]
	data.views = {
		"gandew-inside": _view("Gandew", "inside", [
			_spot("dungeons", "landmark", [450, 372], "Dungeons", "danger"),
			_spot("vendor-1", "market", [250, 372], ""),
			_spot("stairs-1", "stairs", [320, 372], "", "", ["ground", "low"]),
			_spot("elevator", "elevator", [400, 296], "", "", ["low", "top"]),
			_spot("high-gandew", "gate", [266, 160], "High-Gandew"),
		], [
			_door("way-in", [120, 372], "Gandew", "foot"),
			{"id": "high", "point": "high-gandew", "at": [266, 160], "to": "Gandew", "arrive": "high"},
		], [
			_floor("deep", -1, "Dungeons", 390, [300, 520], "danger"), _floor("ground", 0, "", 372, [100, 520]), _floor("low", 1, "Low-Gandew", 296, [160, 480]), _floor("top", 2, "High-Gandew", 160, [220, 420]),
		]),
		"sundeath-outside": _view("Sundeath", "outside", [], [_door("main-door", [320, 318], "Sundeath", "tunnel")], []),
		"test-embassy": _view("", "embassy", [
			_spot("lift", "elevator", [130, 380], "", "", ["f1", "f2", "f3", "f4"]),
			_spot("quest-boards", "landmark", [250, 380], "Quest boards"),
			_spot("bank", "landmark", [240, 332], "Bank"),
			_spot("loan-desk", "landmark", [380, 332], "Loan desk"),
		], [
			{"id": "front-door", "at": [170, 380], "to": "back"},
		], [
			_floor("f1", 1, "Lounge", 380, [118, 512]), _floor("f2", 2, "Bank and badges", 332, [118, 512], "badge"),
			_floor("f3", 3, "", 284, [118, 512], "badge"), _floor("f4", 4, "Administration", 236, [118, 512], "staff"),
		]),
	}
	data.views["sundeath-outside"].exits = sundeath.exits.duplicate(true)


static func off() -> void:
	if _was.is_empty():
		return
	CityViews.data().places = _was.places
	CityViews.data().views = _was.views
	_was = {}


static func _clean(v: Dictionary) -> void:
	for key in ["enter", "doors", "ways", "floors", "seen"]:
		v.erase(key)


static func _view(of: String, side: String, points: Array, doors: Array, floors: Array) -> Dictionary:
	var v := {"side": side, "size": [640, 400], "pictures": {"pixel": "pixel/gandew.png"}, "lamps": [], "points": points, "exits": [], "doors": doors, "walk": _open_ground()}
	if of != "":
		v.of = of
	if not floors.is_empty():
		v.floors = floors
		v.seen = "cut"
	return v


static func _open_ground() -> String:
	var rows := PackedStringArray()
	rows.resize(100)
	rows.fill(OPEN)
	return " ".join(rows)


static func _spot(id: String, kind: String, at: Array, name: String, access := "", floors := []) -> Dictionary:
	var p := {"id": id, "kind": kind, "at": at, "tall": 16}
	if name != "":
		p.name = name
	if access != "":
		p.access = access
	if not floors.is_empty():
		p.floors = floors
	return p


static func _door(id: String, at: Array, to: String, arrive: String) -> Dictionary:
	return {"id": id, "at": at, "to": to, "arrive": arrive}


static func _floor(id: String, n: int, name: String, y: int, x: Array, access := "") -> Dictionary:
	var f := {"id": id, "n": n, "name": name, "y": y, "x": x}
	if access != "":
		f.access = access
	return f
