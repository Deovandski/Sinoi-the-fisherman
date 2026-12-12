extends Node
## FpsGraph's helper (issue #585): its _process runs after every other node's
## (process_priority 100000), so the graph knows when the game's own work
## for the frame ended. Does nothing while the graph is off.


func _process(_delta: float) -> void:
	var graph := get_parent()
	if graph != null and graph.on:
		graph._game_done()
