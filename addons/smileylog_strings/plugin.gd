@tool
extends EditorPlugin
## Adds the export plugin below.

var exporter: EditorExportPlugin


func _enter_tree() -> void:
	exporter = preload("res://addons/smileylog_strings/strings_export.gd").new()
	add_export_plugin(exporter)


func _exit_tree() -> void:
	remove_export_plugin(exporter)
	exporter = null
