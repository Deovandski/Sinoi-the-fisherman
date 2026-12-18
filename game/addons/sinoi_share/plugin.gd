@tool
extends EditorPlugin
## Adds the export plugin below while the editor (or a headless export) runs.

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = preload("res://addons/sinoi_share/export_plugin.gd").new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null
