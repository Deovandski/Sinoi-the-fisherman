class_name MotionSensor
extends RefCounted
## Accelerometer reading for the Shake mode, in m/s^2 with gravity included.
##
## Android: Godot's Input.get_accelerometer(). Web: Godot doesn't read the
## browser's sensors, so this listens to the `devicemotion` event through
## JavaScriptBridge. A controller with motion sensors (the Steam Deck, a
## DualSense, a Switch Pro controller; issue #520) counts too, on any
## platform: shake the controller. Desktops without one (and phones without
## a sensor) never report anything, and `available()` stays false so the mode
## falls back to rubbing.

var _web: JavaScriptObject = null
var _seen := false


func _init() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("""
			if (!window.sinoiMotion) {
				window.sinoiMotion = {x: 0, y: 0, z: 0};
				window.addEventListener('devicemotion', function (e) {
					var a = e.accelerationIncludingGravity || e.acceleration;
					if (!a || a.x === null) { return; }
					window.sinoiMotion.x = a.x;
					window.sinoiMotion.y = a.y;
					window.sinoiMotion.z = a.z;
				});
			}
		""", true)
		_web = JavaScriptBridge.get_interface("sinoiMotion")


func read() -> Vector3:
	var v := Vector3.ZERO
	if _web != null:
		v = Vector3(float(_web.x), float(_web.y), float(_web.z))
	else:
		v = Input.get_accelerometer()
	if v.length() <= 0.1:
		v = _controller()
	if v.length() > 0.1:
		_seen = true
	return v


func available() -> bool:
	return _seen


## The first controller with motion sensors: its accelerometer, gravity
## included (m/s^2, like a phone's). Its sensors are switched on the first time.
func _controller() -> Vector3:
	for device in Input.get_connected_joypads():
		if not Input.has_joy_motion_sensors(device):
			continue
		if not Input.is_joy_motion_sensors_enabled(device):
			Input.set_joy_motion_sensors_enabled(device, true)
		return Input.get_joy_accelerometer(device)
	return Vector3.ZERO
