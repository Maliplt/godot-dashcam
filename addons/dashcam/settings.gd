@tool
extends RefCounted
## Every project setting of Dashcam, with its default. One place, used by the editor and the game.

const PREFIX := "dashcam/"

## name -> [default, hint, hint string]
static var ALL := {
	"general/enabled": [true, PROPERTY_HINT_NONE, ""],
	"general/enabled_in_release_builds": [false, PROPERTY_HINT_NONE, ""],
	"general/seconds": [30, PROPERTY_HINT_RANGE, "5,300,1,suffix:s"],
	"general/hotkey": ["F7", PROPERTY_HINT_PLACEHOLDER_TEXT, "F7, Ctrl+F12, ... or empty"],
	"general/show_toast": [true, PROPERTY_HINT_NONE, ""],
	"general/show_in_file_manager": [false, PROPERTY_HINT_NONE, ""],
	"general/crash_recovery": [false, PROPERTY_HINT_NONE, ""],
	"errors/save_on": [1, PROPERTY_HINT_ENUM, "Never,Script errors,Any error"],
	"errors/seconds_after": [1.0, PROPERTY_HINT_RANGE, "0,10,0.1,suffix:s"],
	"errors/min_seconds_between_saves": [60, PROPERTY_HINT_RANGE, "1,3600,1,suffix:s"],
	"errors/max_saves_per_run": [5, PROPERTY_HINT_RANGE, "1,100,1"],
	"pictures/enabled": [true, PROPERTY_HINT_NONE, ""],
	"pictures/per_second": [4.0, PROPERTY_HINT_RANGE, "0.5,15,0.5"],
	"pictures/width": [480, PROPERTY_HINT_RANGE, "160,1280,1,suffix:px"],
	"pictures/jpeg_quality": [0.7, PROPERTY_HINT_RANGE, "0.1,1,0.05"],
	"values/per_second": [10.0, PROPERTY_HINT_RANGE, "1,60,1"],
	"values/watch_characters": [true, PROPERTY_HINT_NONE, ""],
	"values/watch_scene_and_autoloads": [true, PROPERTY_HINT_NONE, ""],
	"values/script_variables": [1, PROPERTY_HINT_ENUM, "None,All simple ones,Only @export"],
	"values/extra_properties": [PackedStringArray(), PROPERTY_HINT_NONE, ""],
	"values/max_nodes": [24, PROPERTY_HINT_RANGE, "1,200,1"],
	"values/scene_tree": [true, PROPERTY_HINT_NONE, ""],
	"values/scene_tree_max_nodes": [300, PROPERTY_HINT_RANGE, "20,3000,1"],
}


static func value(key: String) -> Variant:
	return ProjectSettings.get_setting_with_override(PREFIX + key) if ProjectSettings.has_setting(PREFIX + key) else ALL[key][0]


static func register() -> void:
	var order := 1000
	for key: String in ALL:
		var path := PREFIX + key
		if not ProjectSettings.has_setting(path):
			ProjectSettings.set_setting(path, ALL[key][0])
		ProjectSettings.set_initial_value(path, ALL[key][0])
		ProjectSettings.set_as_basic(path, true)
		ProjectSettings.set_order(path, order)
		ProjectSettings.add_property_info({
			"name": path, "type": typeof(ALL[key][0]), "hint": ALL[key][1], "hint_string": ALL[key][2],
		})
		order += 1
