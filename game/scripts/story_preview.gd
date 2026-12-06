class_name StoryPreview
extends RefCounted
## Debug › Story (issue #322): plays a story scene (the intro, bedtime, the
## sharks' threat, the taking at night, game over, the good ending) without
## touching the save, and comes back to Debug at the end of it.
##
##   StoryPreview.play(self, "res://scenes/itanema.tscn", "ending")
##   # in a scene's way out:
##   if StoryPreview.active:
##       StoryPreview.done(get_tree())
##       return
##
## The scenes read `mode` where they have more than one way to go: the
## Itanema scene plays "threat" (the Winga mail) or "ending" (the taking at
## night, then game over).

const BACK := "res://scenes/debug.tscn"

static var active := false
static var mode := ""


static func play(from: Node, scene: String, scene_mode := "") -> void:
	active = true
	mode = scene_mode
	from.get_tree().change_scene_to_file(scene)


## Back to Debug, and the preview is over.
static func done(tree: SceneTree) -> void:
	stop()
	tree.change_scene_to_file(BACK)


static func stop() -> void:
	active = false
	mode = ""
