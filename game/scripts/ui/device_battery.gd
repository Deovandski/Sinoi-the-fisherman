class_name DeviceBattery
extends RefCounted
## The battery of the device the game runs on (#804; Deovandski, 2026-12-13:
## "On the world map, the top right battery icon will now be the actual
## battery of the device the user has"), for the map's top bar. Godot has no
## battery call of its own, so each platform is asked its own way:
## - Android: the phone's BatteryManager, through Godot's Android runtime.
## - The web: the browser's Battery Status API (Chrome and Edge have it;
##   Firefox and Safari don't).
## - Linux, the Steam Deck: the battery in /sys/class/power_supply.
## Anywhere else, or a computer with no battery, it says nothing and the map
## hides it. It's only read on the device and never kept or sent.
##
##   var info := DeviceBattery.read()   # {"percent": 0..100, "charging": bool}, or {}

static var _web_asked := false


static func read() -> Dictionary:
	if OS.has_feature("web"):
		return _web()
	match OS.get_name():
		"Android":
			return _android()
		"Linux", "FreeBSD":
			return _linux()
	return {}


static func _android() -> Dictionary:
	if not Engine.has_singleton("AndroidRuntime"):
		return {}
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var context: Variant = runtime.call("getApplicationContext")
	if not context is Object:
		return {}
	var manager: Variant = (context as Object).call("getSystemService", "batterymanager")
	if not manager is Object:
		return {}
	# BatteryManager.BATTERY_PROPERTY_CAPACITY is 4.
	var percent := int((manager as Object).call("getIntProperty", 4))
	if percent < 0 or percent > 100:
		return {}
	return {"percent": percent, "charging": bool((manager as Object).call("isCharging"))}


## The browser answers once, later (a promise); it keeps the last answer in
## the page, and the map asks again every so often.
static func _web() -> Dictionary:
	if not _web_asked:
		_web_asked = true
		JavaScriptBridge.eval("""(function () {
			if (!navigator.getBattery) return;
			navigator.getBattery().then(function (b) {
				var keep = function () { window.sinoiBattery = {p: Math.round(b.level * 100), c: b.charging}; };
				keep();
				b.addEventListener('levelchange', keep);
				b.addEventListener('chargingchange', keep);
			}).catch(function () {});
		})()""", true)
	var raw: Variant = JavaScriptBridge.eval("window.sinoiBattery ? JSON.stringify(window.sinoiBattery) : ''", true)
	if typeof(raw) != TYPE_STRING or str(raw) == "":
		return {}
	var d: Variant = JSON.parse_string(str(raw))
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	return {"percent": clampi(int(d.get("p", 0)), 0, 100), "charging": bool(d.get("c", false))}


static func _linux() -> Dictionary:
	var root := "/sys/class/power_supply"
	var dir := DirAccess.open(root)
	if dir == null:
		return {}
	for name in dir.get_directories():
		var path := root.path_join(name)
		if _first_line(path.path_join("type")) != "Battery":
			continue
		var capacity := _first_line(path.path_join("capacity"))
		if not capacity.is_valid_int():
			continue
		var status := _first_line(path.path_join("status"))
		return {"percent": clampi(int(capacity), 0, 100), "charging": status in ["Charging", "Full"]}
	return {}


static func _first_line(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return f.get_line().strip_edges() if f != null else ""
