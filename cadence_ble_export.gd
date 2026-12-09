@tool
extends EditorPlugin

# Adds the CadenceBLE Android library (.aar) to Android exports.

var _export_plugin: CadenceBleExportPlugin


func _enter_tree() -> void:
	_export_plugin = CadenceBleExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	remove_export_plugin(_export_plugin)
	_export_plugin = null


class CadenceBleExportPlugin extends EditorExportPlugin:
	func _get_name() -> String:
		return "CadenceBLE"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		return PackedStringArray(["cadence_ble/bin/cadence-ble-release.aar"])
