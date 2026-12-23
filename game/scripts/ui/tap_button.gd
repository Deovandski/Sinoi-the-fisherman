class_name TapButton
extends BaseButton
## What a plain Button gets from the TapSizer autoload: a small one answers a
## press a little around it too (TapSize). Not made by hand.


func _has_point(point: Vector2) -> bool:
	return TapSize.has_point(self, point)
