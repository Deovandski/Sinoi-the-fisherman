extends Node
## Back (issue #108; Deovandski, 2026-12-03): Android's back button or
## gesture, and the browser's back in the web app, go back inside the game
## instead of leaving it. Autoloaded as "BackNav". In order:
## 1. an open panel closes (Settings, the money panel, the backpack: nodes in
##    the "closes_on_back" group, newest first, through their close());
## 2. else the screen's own go_back() runs, if it has one (the trip, where a
##    back swipe mustn't end a fight by accident; the intro, which skips);
## 3. else the screen's back button is pressed ("< Home", "< Map", "< Back":
##    UiParts.back_button puts them in the "back_button" group), so back
##    always does what that button does;
## 4. on the home screen, back leaves the game, as before.
##
## Web: the page keeps one extra history entry. Back pops it, the game goes
## back a screen and puts it back; on the home screen it isn't put back, and
## the browser goes on back. Browsers may skip an entry added without a tap
## in between, so two quick backs with no tap may still leave the game.

const HOME := "res://scenes/main.tscn"

var _popstate: JavaScriptObject
var _armed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_popstate = JavaScriptBridge.create_callback(_on_popstate)
		var window := JavaScriptBridge.get_interface("window")
		if window != null:
			window.addEventListener("popstate", _popstate)


## Android's back (needs application/config/quit_on_go_back off, so the game
## decides).
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if go_back() == "leave":
			get_tree().quit()


## Web: the history entry is added on a tap, because browsers skip entries a
## page adds without one.
func _input(event: InputEvent) -> void:
	if OS.has_feature("web") and not _armed and ((event is InputEventScreenTouch or event is InputEventMouseButton) and event.pressed):
		_arm()


func _arm() -> void:
	_armed = true
	JavaScriptBridge.eval("history.pushState({ sinoiBack: 1 }, '')", true)


func _on_popstate(_args: Array) -> void:
	_armed = false
	if go_back() == "leave":
		JavaScriptBridge.eval("history.back()", true)
	else:
		_arm()


## Goes back one step. Returns what happened: "panel" (a panel closed),
## "screen" (another screen), "leave" (on the home screen: the caller leaves
## the game) or "none" (nothing to do here, like the game over screen).
func go_back() -> String:
	var scene := get_tree().current_scene
	if scene == null:
		return "none"
	var panels := get_tree().get_nodes_in_group("closes_on_back").filter(func(n): return n is CanvasItem and n.is_visible_in_tree())
	if not panels.is_empty():
		var top: Node = panels.back()
		if top.has_method("close"):
			top.close()
		else:
			top.queue_free()
		return "panel"
	if scene.has_method("go_back"):
		return "screen" if scene.go_back() else "none"
	for b in get_tree().get_nodes_in_group("back_button"):
		if b is Button and b.is_visible_in_tree() and not b.disabled and scene.is_ancestor_of(b):
			b.pressed.emit()
			return "screen"
	if scene.scene_file_path == HOME:
		return "leave"
	return "none"
