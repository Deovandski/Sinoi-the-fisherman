class_name JournalBack
extends RefCounted
## Where the Journal's Back button goes: Debug by default, the Play map when
## it was opened from there (issue #58). `fish` is the fish the Journal opens
## at, once (the fish pop-up's Journal button, issue #290).

static var scene := "res://scenes/debug.tscn"
static var fish := ""
