@tool
extends EditorPlugin
## Registers the export step that adds the AfterhoursPhone AAR to Android gradle builds (D-1208).

var _export: EditorExportPlugin


func _enter_tree() -> void:
	_export = preload("res://addons/afterhours_phone/export_plugin.gd").new()
	add_export_plugin(_export)


func _exit_tree() -> void:
	remove_export_plugin(_export)
	_export = null
