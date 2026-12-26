extends Node
## FpsGraph's helper (issue #585): its _process runs after every other node's
## (process_priority 100000), so the graph knows when the game's own work
## for the frame ended, and where the screen's header is by then. Does nothing
## while the graph doesn't show.


func _process(_delta: float) -> void:
	var graph := get_parent()
	if graph != null and graph.showing():
		graph._game_done()
