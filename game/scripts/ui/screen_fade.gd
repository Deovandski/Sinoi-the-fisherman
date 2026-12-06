class_name ScreenFade
extends CanvasLayer
## A dark cover over the whole screen, faded in or out (issue #301): it hides
## the frames where one screen hands over to the next (Godot draws one empty
## frame on a scene change, and the next screen's first frame is laid out
## before it has placed itself). It's black (issue #303; Deo: "can we have a
## black screen? Makes better sense"), the same as the clear colour, so the
## empty frame matches.
##
##   await ScreenFade.to_dark(self, 0.2)      # the screen that leaves
##   var fade := ScreenFade.cover(self)       # the next screen, in _ready: dark at once
##   fade.lift(0.3)                           # once it's ready: fades out, then goes

const COLOR := Color.BLACK

var _rect := ColorRect.new()


func _init() -> void:
	layer = 100   # over everything, pop-ups included
	_rect.color = COLOR
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE   # never eats a tap
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


## Fades `host`'s screen to dark over `time`; await it before leaving.
static func to_dark(host: Node, time := 0.2) -> Signal:
	var f := ScreenFade.new()
	f._rect.modulate.a = 0.0
	host.add_child(f)
	var t := f.create_tween()
	t.tween_property(f._rect, "modulate:a", 1.0, time)
	return t.finished


## Covers `host`'s screen in dark at once (call it in _ready, before the
## first frame is drawn).
static func cover(host: Node) -> ScreenFade:
	var f := ScreenFade.new()
	host.add_child(f)
	return f


## Fades the cover out over `time`, then removes it.
func lift(time := 0.3) -> void:
	var t := create_tween()
	t.tween_property(_rect, "modulate:a", 0.0, time)
	t.tween_callback(queue_free)
