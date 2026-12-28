@tool
extends EditorPlugin
## Adds the Dashcam autoload and its project settings. Nothing here runs in the game.

const Settings := preload("settings.gd")
const AUTOLOAD := "Dashcam"


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD, "res://addons/dashcam/dashcam.gd")


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD)


func _enter_tree() -> void:
	Settings.register()
