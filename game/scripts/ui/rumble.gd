class_name Rumble
extends RefCounted
## A controller's rumble (white paper chapter 16, step 7): the pulses of
## data/rumble.json, on the controller last used. The engine drives the
## motors itself in the apps; in a browser it can't, so the page asks the
## controller (vibrationActuator, which Chrome, Edge and Safari have; Firefox
## stays still). PadInput.buzz(id) is the one to call: it knows the setting.

const PATH := "res://data/rumble.json"

static var _data: Dictionary = {}


## The pulses of `id`: [{"weak", "strong", "seconds"}]; [] if there's none.
static func pulses(id: String) -> Array:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_data = parsed if typeof(parsed) == TYPE_DICTIONARY else {}
	return _data.get(id, [])


static func start(device: int, pulse: Dictionary) -> void:
	var weak := clampf(float(pulse.get("weak", 0.0)), 0.0, 1.0)
	var strong := clampf(float(pulse.get("strong", 0.0)), 0.0, 1.0)
	var seconds := clampf(float(pulse.get("seconds", 0.1)), 0.01, 2.0)
	if OS.has_feature("web"):
		JavaScriptBridge.eval(web_script(device, weak, strong, seconds), true)
	elif weak + strong > 0.0:
		Input.start_joy_vibration(device, weak, strong, seconds)


## The page's own call, for a browser. A controller that can't is left alone.
static func web_script(device: int, weak: float, strong: float, seconds: float) -> String:
	return """(function () {
		try {
			var pad = navigator.getGamepads && navigator.getGamepads()[%d];
			if (pad && pad.vibrationActuator && pad.vibrationActuator.playEffect) {
				pad.vibrationActuator.playEffect('dual-rumble', {startDelay: 0, duration: %d, weakMagnitude: %.2f, strongMagnitude: %.2f}).catch(function () {});
			}
		} catch (e) {}
	})()""" % [device, roundi(seconds * 1000.0), weak, strong]
