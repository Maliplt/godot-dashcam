extends Node
## Dashcam: the last seconds before the bug, as one HTML file.
##
## Keeps pictures, input, log lines, errors, node values and the scene tree of the
## last seconds in memory. [method save], the hotkey or a script error writes them to
## [code]user://dashcam/[/code]. Add nodes to the group "dashcam" to record their values.

## Emitted after a file was written. [param path] is a full path on this computer.
signal saved(path: String, reason: String)
## Emitted when a file could not be written.
signal save_failed(message: String)

const Settings := preload("settings.gd")
const CaptureLogger := preload("capture_logger.gd")
const ReportWriter := preload("report_writer.gd")

const GROUP := &"dashcam"
const FOLDER := "user://dashcam"
const MAX_LOG := 3000
const MAX_INPUT := 6000
const MAX_PROPERTIES := 24
const TREE_EVERY_MS := 500
const JOURNAL_EVERY_MS := 3000
const JOURNAL_IS_OLD_S := 10
const MAX_WRITERS := 3
const PRIVATE_WORDS := ["password", "passwd", "secret", "token", "api_key", "apikey", "credential"]

## True while something is being recorded.
var recording := false

var _logger: CaptureLogger
var _window_ms := 30_000
var _hotkey: InputEventKey
var _save_on := 0

# What was recorded, oldest first. Every entry starts with its time in ms.
var _samples: Array[Array] = []
var _inputs: Array[Array] = []
var _log: Array[Dictionary] = []
var _marks: Array[Array] = []
var _scenes: Array[Array] = []
var _trees: Array[Array] = []
var _shots: Array[Array] = []
var _log_dropped := 0
var _dropped_at := 0

var _held_at_start := {}  # keys that were already down when the recording window begins
var _held_now := {}

var _tracks := {}  # instance id -> [path, class, properties]
var _watched := {}  # instance id -> PackedStringArray from watch()
var _characters := {}  # instance id -> true
var _property_cache := {}
var _extra_properties := PackedStringArray()
var _max_nodes := 24
var _watch_top := true
var _script_variables := 1

var _sample_every := 100
var _next_sample := 0
var _shot_every := 0
var _next_shot := 0
var _shot_width := 480
var _shot_quality := 0.7
var _shot_task := -1
var _shot_result: Array = []
var _next_trim := 0
var _next_tree := 0
var _tree_max := 0
var _tree_dirty := true
var _worst_frame_us := 0
var _last_frame_us := 0
var _actions: Array[StringName] = []
var _scene_path := ""

var _error_save_at := 0
var _error_reason := ""
var _last_error_save := -1_000_000_000
var _error_saves := 0
var _writers := {}  # path -> task that is writing it
var _toast: Label

var _journal := ""
var _journal_task := -1
var _next_journal := 0
var _next_recovery := 0


func _enter_tree() -> void:
	if Engine.is_editor_hint() or recording:
		return
	if not Settings.value("general/enabled"):
		return
	if not OS.is_debug_build() and not Settings.value("general/enabled_in_release_builds"):
		return
	_start()


func _exit_tree() -> void:
	if not recording:
		return
	_stop()


func _start() -> void:
	recording = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1_000_000  # after the game's own _process, so values are this frame's
	_window_ms = int(Settings.value("general/seconds")) * 1000
	_save_on = Settings.value("errors/save_on")
	_sample_every = maxi(1, roundi(1000.0 / maxf(0.1, Settings.value("values/per_second"))))
	_extra_properties = Settings.value("values/extra_properties")
	_max_nodes = Settings.value("values/max_nodes")
	_watch_top = Settings.value("values/watch_scene_and_autoloads")
	_script_variables = Settings.value("values/script_variables")
	_tree_max = Settings.value("values/scene_tree_max_nodes") if Settings.value("values/scene_tree") else 0
	if Settings.value("pictures/enabled") and DisplayServer.get_name() != "headless":
		_shot_every = maxi(1, roundi(1000.0 / maxf(0.1, Settings.value("pictures/per_second"))))
	_shot_width = Settings.value("pictures/width")
	_shot_quality = Settings.value("pictures/jpeg_quality")
	_hotkey = _parse_hotkey(Settings.value("general/hotkey"))
	_find_actions()
	_logger = CaptureLogger.new()
	OS.add_logger(_logger)
	var tree := get_tree()
	tree.node_added.connect(_on_node_added)
	tree.node_removed.connect(_on_node_removed)
	tree.root.window_input.connect(_on_input)
	if Settings.value("values/watch_characters"):
		for type in ["CharacterBody2D", "CharacterBody3D"]:
			for node in tree.root.find_children("*", type, true, false):
				_characters[node.get_instance_id()] = true
	_last_frame_us = Time.get_ticks_usec()
	# The editor's Stop button kills the game, which would look like a crash every time.
	if Settings.value("general/crash_recovery") and not OS.has_feature("editor") and not OS.has_feature("web"):
		_journal = FOLDER.path_join("running-%d.journal" % OS.get_process_id())


func _stop() -> void:
	recording = false
	OS.remove_logger(_logger)
	var tree := get_tree()
	tree.node_added.disconnect(_on_node_added)
	tree.node_removed.disconnect(_on_node_removed)
	tree.root.window_input.disconnect(_on_input)
	# An error in the last second would otherwise be lost when the game quits.
	if _error_save_at > 0:
		_take_log(Time.get_ticks_msec())
		_error_save_at = 0
		save(_error_reason)
	_collect_shot()
	for path: String in _writers:
		_wait(_writers[path])
	_writers.clear()
	if _journal:
		_wait(_journal_task)
		_journal_task = -1
		DirAccess.remove_absolute(_journal)


#region Public API

## Puts a named mark on the timeline: [code]Dashcam.mark("boss spawned")[/code].
func mark(text: String) -> void:
	if recording:
		_marks.append([Time.get_ticks_msec(), text.left(200)])


## Records [param properties] of [param node] next to its usual values. Works for any
## property, also for nested ones such as "position:x".
func watch(node: Node, properties: PackedStringArray = PackedStringArray()) -> void:
	if not recording or node == null:
		return
	var id := node.get_instance_id()
	var list: PackedStringArray = _watched.get(id, PackedStringArray())
	for property in properties:
		if property not in list:
			list.append(property)
	_watched[id] = list
	if _tracks.has(id):
		# Rows that are already recorded have no names, only an order. So new ones go to the end.
		var track: Array = _tracks[id]
		var all: Array[NodePath] = track[2].duplicate()
		for property in properties:
			if _node_path(property) not in all:
				all.append(_node_path(property))
		_tracks[id] = [track[0], track[1], all]


## Stops recording a node that was added with [method watch].
func unwatch(node: Node) -> void:
	if node != null:
		_watched.erase(node.get_instance_id())


## Writes the recording to one HTML file and returns its full path, or "" when nothing
## is being recorded. The file is written on another thread; wait for [signal saved]
## before you read it.
func save(reason := "saved by the game") -> String:
	if not is_inside_tree() or (_samples.is_empty() and _log.is_empty()):
		return ""
	# Never wait for other threads here, unless somebody saves again and again.
	while _writers.size() >= MAX_WRITERS:
		var oldest: String = _writers.keys()[0]
		_wait(_writers[oldest])
		_writers.erase(oldest)
	if _shot_task != -1 and WorkerThreadPool.is_task_completed(_shot_task):
		_collect_shot()
	var now := Time.get_ticks_msec()
	_take_log(now)
	_trim(now)
	var path := _new_path()
	_writers[path] = WorkerThreadPool.add_task(_write.bind(_recording(now, reason, path)), false, "Dashcam: write report")
	return path


## Opens the folder with the saved files in the file manager.
func open_folder() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	OS.shell_open(ProjectSettings.globalize_path(FOLDER))

#endregion


#region Recording

func _process(_delta: float) -> void:
	if not recording:
		return
	var us := Time.get_ticks_usec()
	_worst_frame_us = maxi(_worst_frame_us, us - _last_frame_us)
	_last_frame_us = us
	var now := us / 1000
	_take_log(now)
	# One job per frame where possible. In a slow game every frame is due for a sample, so
	# the others don't wait forever.
	var busy := false
	if now >= _next_sample:
		# Keep the rhythm, but don't try to catch up after a long frame.
		_next_sample = maxi(_next_sample + _sample_every, now + _sample_every / 2)
		_sample(now)
		busy = true
	if _shot_every > 0 and now >= _next_shot and _shot_task == -1 and (not busy or now - _next_shot > 50):
		_next_shot = now + _shot_every
		_shoot(now)
		busy = true
	if now >= _next_trim and (not busy or now - _next_trim > 200):
		_next_trim = now + 1000
		_trim(now)
	if _journal and now >= _next_journal and _writers.is_empty():
		if _journal_task == -1:
			_next_journal = now + JOURNAL_EVERY_MS
			_journal_task = WorkerThreadPool.add_task(_write_journal.bind(_recording(now, "", "")), false, "Dashcam: crash recovery")
			if now >= _next_recovery:
				_next_recovery = now + (JOURNAL_IS_OLD_S + 2) * 1000 if _next_recovery == 0 else 1 << 60
				_recover()
		elif WorkerThreadPool.is_task_completed(_journal_task):
			_wait(_journal_task)
			_journal_task = -1
	if _shot_task != -1 and WorkerThreadPool.is_task_completed(_shot_task):
		_collect_shot()
	if _error_save_at > 0 and now >= _error_save_at:
		_error_save_at = 0
		save(_error_reason)


func _take_log(now: int) -> void:
	for entry in _logger.take():
		_log.append(entry)
		if _save_on == 0 or (entry.k != "script" and not (_save_on == 2 and entry.k in ["error", "shader"])):
			continue
		if _error_save_at == 0 and _error_saves < int(Settings.value("errors/max_saves_per_run")) \
				and now - _last_error_save >= int(Settings.value("errors/min_seconds_between_saves")) * 1000:
			_error_saves += 1
			_last_error_save = now
			_error_reason = "%s: %s" % ["Script error" if entry.k == "script" else "Error", entry.m]
			_error_save_at = now + int(float(Settings.value("errors/seconds_after")) * 1000.0) + 1
	if _log.size() > MAX_LOG:
		_log_dropped += _log.size() - MAX_LOG
		_dropped_at = now
		_log = _log.slice(-MAX_LOG)


func _sample(now: int) -> void:
	var tree := get_tree()
	var scene := tree.current_scene
	var scene_path := "" if scene == null else (scene.scene_file_path if scene.scene_file_path else String(scene.name))
	if scene_path != _scene_path:
		_scene_path = scene_path
		_scenes.append([now, scene_path])
	if _tree_dirty and _tree_max > 0 and now >= _next_tree:
		_tree_dirty = false
		_next_tree = now + TREE_EVERY_MS
		_trees.append([now, _tree_snapshot()])

	var values := {}
	for id: int in _watched.keys():
		_sample_node(id, values, _watched)
	for node in tree.get_nodes_in_group(GROUP):
		if values.size() >= _max_nodes:
			break
		_sample_node(node.get_instance_id(), values)
	var gone := false
	for id: int in _characters:
		if values.size() >= _max_nodes:
			break
		if not _sample_node(id, values):
			gone = true
	if _watch_top:
		# The scene itself and the autoloads: that is where games keep their state.
		for node in tree.root.get_children():
			if values.size() >= _max_nodes:
				break
			var script: Script = node.get_script()
			if node != self and script != null and not script.resource_path.begins_with("res://addons/"):
				_sample_node(node.get_instance_id(), values)
	if gone:
		_forget_dead_characters()

	var down: Array[StringName] = []
	for action in _actions:
		if InputMap.has_action(action) and Input.is_action_pressed(action):
			down.append(action)
	var root := tree.root
	var size := root.get_visible_rect().size
	var mouse := root.get_mouse_position() / size if size.x > 0.0 and size.y > 0.0 else Vector2(-1, -1)
	_samples.append([now, Engine.get_frames_per_second(), _worst_frame_us, mouse, down, values,
			tree.paused, tree.get_node_count(), OS.get_static_memory_usage()])
	_worst_frame_us = 0


## Returns false when the node is gone.
func _sample_node(id: int, values: Dictionary, owner_list: Variant = null) -> bool:
	if values.has(id):
		return true
	var node := instance_from_id(id) as Node if is_instance_id_valid(id) else null
	if node == null:
		if owner_list != null:
			owner_list.erase(id)
		return false
	if not node.is_inside_tree():
		return true
	var track: Array = _tracks.get(id, [])
	if track.is_empty():
		track = [String(node.get_path()), node.get_class(), _properties_of(node)]
		_tracks[id] = track
	if track[2].is_empty():
		return true
	var row := []
	for property: NodePath in track[2]:
		row.append(_plain(node.get_indexed(property)))
	values[id] = row
	return true


## Values are kept as they are when they are plain. Objects and collections would keep
## changing, or stay alive, so those become text right away.
func _plain(value: Variant) -> Variant:
	match typeof(value):
		TYPE_OBJECT:
			if not is_instance_valid(value):
				# A freed object equals null, but str() can still tell them apart. So should the report.
				return "<freed>" if "Freed" in str(value) else "null"
			if value is Node:
				return "%s (%s)" % [value.name, value.get_class()]
			if value is Resource and value.resource_path:
				return "%s (%s)" % [value.resource_path.get_file(), value.get_class()]
			return "<%s>" % value.get_class()
		TYPE_NIL:
			return "null"
		TYPE_STRING, TYPE_STRING_NAME, TYPE_NODE_PATH:
			return String(value).left(200)
		TYPE_ARRAY, TYPE_DICTIONARY:
			if value.size() <= 8:
				return _short_text(value, 200, 0).left(200)
			return "%s, %d items" % ["Array" if value is Array else "Dictionary", value.size()]
		TYPE_CALLABLE, TYPE_SIGNAL, TYPE_RID:
			return type_string(typeof(value))
	if typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
		return "%s, %d items" % [type_string(typeof(value)), value.size()]
	return value


## Like str(), but stops when it has enough. str() on a dictionary with a whole save game in
## it takes longer than a frame, and it would call _to_string() of the game's objects.
func _short_text(value: Variant, room: int, depth: int) -> String:
	if typeof(value) in [TYPE_STRING, TYPE_STRING_NAME]:
		return "\"%s\"" % String(value).left(room)
	if not (value is Array or value is Dictionary):
		return str(_plain(value))
	var is_list := value is Array
	if value.is_empty():
		return "[]" if is_list else "{}"
	if depth >= 4:
		return "[...]" if is_list else "{...}"
	var out := "[" if is_list else "{ "
	var first := true
	for item: Variant in value:
		if not first:
			out += ", "
		first = false
		if out.length() > room:
			return out + "..."
		if not is_list:
			out += _short_text(item, room, 4) + ": "
			if _is_private(str(_plain(item))):
				out += "***"
				continue
			item = value[item]
		out += _short_text(item, room - out.length(), depth + 1)
	return out + ("]" if is_list else " }")


static func _is_private(name_: String) -> bool:
	var lower := name_.to_lower()
	return PRIVATE_WORDS.any(func(word: String) -> bool: return word in lower)


static func _node_path(property: String) -> NodePath:
	return NodePath(property if ":" in property else ":" + property)


func _properties_of(node: Node) -> Array[NodePath]:
	var names := PackedStringArray()
	names.append_array(_watched.get(node.get_instance_id(), PackedStringArray()))
	var key: String = node.get_class()
	var script: Script = node.get_script()
	if script != null:
		key += str(script.get_instance_id())
	if not _property_cache.has(key):
		_property_cache[key] = _usual_properties(node)
	for property: String in _property_cache[key]:
		if property not in names and names.size() < MAX_PROPERTIES:
			names.append(property)
	var out: Array[NodePath] = []
	for property in names:
		out.append(_node_path(property))
	return out


func _usual_properties(node: Node) -> PackedStringArray:
	var names := PackedStringArray()
	for property in _extra_properties:
		if property.get_slice(":", 0) in node:
			names.append(property)
	for property in ["global_position", "position", "velocity", "linear_velocity", "rotation", "visible"]:
		if property in node and not (property == "position" and "global_position" in node):
			names.append(property)
	var script: Script = node.get_script()
	if _script_variables > 0 and script != null:
		# Reading a variable with a getter runs the game's code: it may fail, or change something.
		var getters := {}
		for method in script.get_script_method_list():
			if method.name.begins_with("@") and method.name.ends_with("_getter"):
				getters[method.name.trim_prefix("@").trim_suffix("_getter")] = true
		for info in node.get_property_list():
			if not info.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or info.name in names or getters.has(info.name):
				continue
			if _script_variables == 2 and not info.usage & PROPERTY_USAGE_EDITOR:
				continue
			if _is_private(info.name):
				continue
			names.append(info.name)
	return names


## [[depth, name, class, script file, number of children left out], ...] from the root down.
## In a big tree the deepest nodes are the ones left out.
func _tree_snapshot() -> Array:
	var top := [_tree_row(get_tree().root, 0), []]
	var queue := [[get_tree().root, top]]
	var count := 1
	var next := 0
	while next < queue.size():
		var node: Node = queue[next][0]
		var entry: Array = queue[next][1]
		next += 1
		var children := node.get_child_count()
		for i in children:
			if count >= _tree_max or i >= 60:
				entry[0][4] = children - i
				break
			var child := node.get_child(i)
			var below := [_tree_row(child, entry[0][0] + 1), []]
			entry[1].append(below)
			queue.append([child, below])
			count += 1
	var out := []
	_flatten(top, out)
	return out


static func _tree_row(node: Node, depth: int) -> Array:
	var script: Script = node.get_script()
	return [depth, String(node.name), node.get_class(), script.resource_path.get_file() if script != null else "", 0]


static func _flatten(entry: Array, out: Array) -> void:
	out.append(entry[0])
	for below: Array in entry[1]:
		_flatten(below, out)


func _shoot(now: int) -> void:
	var window := get_tree().root
	if window.mode == Window.MODE_MINIMIZED:
		return
	var image := window.get_texture().get_image()
	if image == null or image.is_empty():
		return
	# Scaling and JPEG happen on another thread. Reading the picture back can't.
	_shot_task = WorkerThreadPool.add_task(_encode.bind(image, now), false, "Dashcam: encode picture")


func _encode(image: Image, now: int) -> void:
	if image.is_compressed():
		return
	if image.get_format() == Image.FORMAT_RGBAH or image.get_format() == Image.FORMAT_RGBH:
		image.linear_to_srgb()
	if image.get_width() > _shot_width:
		image.resize(_shot_width, maxi(1, roundi(float(_shot_width) * image.get_height() / image.get_width())), Image.INTERPOLATE_BILINEAR)
	image.convert(Image.FORMAT_RGB8)
	_shot_result = [now, image.save_jpg_to_buffer(_shot_quality), image.get_width(), image.get_height()]


func _collect_shot() -> void:
	_wait(_shot_task)
	_shot_task = -1
	if not _shot_result.is_empty():
		_shots.append(_shot_result)
		_shot_result = []


func _trim(now: int) -> void:
	var start := now - _window_ms
	while not _inputs.is_empty() and (_inputs[0][0] < start or _inputs.size() > MAX_INPUT):
		var cut := 0
		while cut < _inputs.size() and (_inputs[cut][0] < start or _inputs.size() - cut > MAX_INPUT):
			var event := _inputs[cut]
			if event[3]:
				_held_at_start[event[1]] = event
			else:
				_held_at_start.erase(event[1])
			cut += 1
		_inputs = _inputs.slice(cut)
	_samples = _samples.slice(_first_after(_samples, start))
	_marks = _marks.slice(_first_after(_marks, start))
	_shots = _shots.slice(_first_after(_shots, start))
	# The last scene and tree from before the window still hold when it begins.
	_scenes = _scenes.slice(maxi(0, _first_after(_scenes, start) - 1))
	_trees = _trees.slice(maxi(0, _first_after(_trees, start) - 1))
	var old := 0
	while old < _log.size() and _log[old].t < start:
		old += 1
	_log = _log.slice(old)
	var lost := _logger.take_dropped()
	if lost > 0:
		_log_dropped += lost
		_dropped_at = now
	elif _dropped_at < start:
		_log_dropped = 0  # that was before the part of the game that is kept
	if _characters.size() > _max_nodes:
		_forget_dead_characters()
	_find_actions()
	if _tracks.size() > _max_nodes:
		var used := {}
		for sample in _samples:
			used.merge(sample[5])
		for id: int in _tracks.keys():
			if not used.has(id):
				_tracks.erase(id)


static func _first_after(list: Array[Array], start: int) -> int:
	var i := 0
	while i < list.size() and list[i][0] < start:
		i += 1
	return i


func _on_node_added(node: Node) -> void:
	_tree_dirty = true
	if node is CharacterBody2D or node is CharacterBody3D:
		if Settings.value("values/watch_characters"):
			_characters[node.get_instance_id()] = true


func _forget_dead_characters() -> void:
	for id: int in _characters.keys():
		if not is_instance_id_valid(id):
			_characters.erase(id)


## A game may add and erase actions while it runs, for example in a key binding menu.
func _find_actions() -> void:
	_actions.clear()
	for action in InputMap.get_actions():
		if not action.begins_with("ui_") and not action.begins_with("spatial_editor/"):
			_actions.append(action)


func _on_node_removed(_node: Node) -> void:
	_tree_dirty = true

#endregion


#region Input

func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event.is_echo():
		return
	if _hotkey != null and event is InputEventKey and event.pressed and _is_hotkey(event):
		save.call_deferred("%s pressed" % _hotkey.as_text())
		return
	if event is InputEventKey:
		var code: Key = event.keycode if event.keycode != KEY_NONE else event.physical_keycode
		if code & KEY_SPECIAL == 0 and not _held_now.has("k%d" % code) and _is_typing():
			# Somebody fills in a text field. That may be a password, so don't record what.
			if event.pressed:
				_add_input("typing", "(typing)", true, event)
				_add_input("typing", "(typing)", false, event)
			return
		_add_input("k%d" % code, OS.get_keycode_string(code), event.pressed, event)
	elif event is InputEventMouseButton:
		_add_input("m%d" % event.button_index, _mouse_name(event.button_index), event.pressed, event)
	elif event is InputEventJoypadButton:
		_add_input("j%d-%d" % [event.device, event.button_index], "Pad %s" % _pad_name(event.button_index), event.pressed, event)
	elif event is InputEventJoypadMotion:
		# A stick counts as held past the middle, so a resting stick makes no noise.
		for side: int in [-1, 1]:
			_add_input("a%d-%d%d" % [event.device, event.axis, side], "Axis %d%s" % [event.axis, "-" if side < 0 else "+"],
					event.axis_value * side > 0.5, event)
	elif event is InputEventScreenTouch:
		_add_input("t%d" % event.index, "Touch %d" % (event.index + 1), event.pressed, event)


## More keys than needed are fine: the tester may hold Shift to run while pressing F7.
func _is_hotkey(event: InputEventKey) -> bool:
	return _hotkey.is_match(event, false) \
			and (event.shift_pressed or not _hotkey.shift_pressed) and (event.ctrl_pressed or not _hotkey.ctrl_pressed) \
			and (event.alt_pressed or not _hotkey.alt_pressed) and (event.meta_pressed or not _hotkey.meta_pressed)


func _add_input(id: String, label: String, pressed: bool, event: InputEvent) -> void:
	if _held_now.has(id) == pressed:
		return
	if pressed:
		_held_now[id] = label
	else:
		_held_now.erase(id)
	var actions := PackedStringArray()
	if id != "typing":
		for action in _actions:
			if InputMap.has_action(action) and event.is_action(action):
				actions.append(action)
	_inputs.append([Time.get_ticks_msec(), id, label, pressed, ", ".join(actions)])


func _is_typing() -> bool:
	var focus := get_tree().root.gui_get_focus_owner()
	return (focus is LineEdit or focus is TextEdit) and focus.is_visible_in_tree()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and recording:
		# Key releases don't arrive any more once the window has lost the focus.
		for id: String in _held_now.keys():
			_inputs.append([Time.get_ticks_msec(), id, _held_now[id], false, ""])
		_held_now.clear()


static func _mouse_name(button: int) -> String:
	const NAMES := {1: "Left click", 2: "Right click", 3: "Middle click", 4: "Wheel up", 5: "Wheel down"}
	return NAMES.get(button, "Mouse %d" % button)


static func _pad_name(button: int) -> String:
	const NAMES := ["A", "B", "X", "Y", "Back", "Guide", "Start", "L stick", "R stick", "LB", "RB", "Up", "Down", "Left", "Right"]
	return NAMES[button] if button >= 0 and button < NAMES.size() else str(button)


static func _parse_hotkey(text: String) -> InputEventKey:
	if text.strip_edges().is_empty():
		return null
	var code := OS.find_keycode_from_string(text.strip_edges())
	if code == KEY_NONE:
		push_warning("Dashcam: I don't know the hotkey \"%s\". Use a name such as F7 or Ctrl+F12." % text)
		return null
	var event := InputEventKey.new()
	event.keycode = (code & KEY_CODE_MASK) as Key
	event.shift_pressed = code & KEY_MASK_SHIFT
	event.alt_pressed = code & KEY_MASK_ALT
	event.ctrl_pressed = code & KEY_MASK_CTRL
	event.meta_pressed = code & KEY_MASK_META
	return event

#endregion


#region Writing

## The process id keeps two copies of the game apart, such as server and client on one computer.
func _new_path() -> String:
	var stamp := "%s-%d" % [Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_"), OS.get_process_id()]
	var path := ProjectSettings.globalize_path(FOLDER.path_join("dashcam-%s.html" % stamp))
	var n := 2
	while _writers.has(path) or FileAccess.file_exists(path):
		path = ProjectSettings.globalize_path(FOLDER.path_join("dashcam-%s-%d.html" % [stamp, n]))
		n += 1
	return path


## Everything a report needs. The entries never change after they were added, so copies
## of the lists are enough to hand it to another thread.
func _recording(now: int, reason: String, path: String) -> Dictionary:
	return {
		"now": now, "window": _window_ms, "reason": reason, "path": path,
		"samples": _samples.duplicate(), "inputs": _inputs.duplicate(), "log": _log.duplicate(),
		"marks": _marks.duplicate(), "scenes": _scenes.duplicate(), "trees": _trees.duplicate(),
		"shots": _shots.duplicate(), "held": _held_at_start.duplicate(), "tracks": _tracks.duplicate(),
		"dropped": _log_dropped, "info": _system_info(), "pictures": _shot_every > 0,
		"saved_at": Time.get_datetime_string_from_system(false, true),
	}


## Crash recovery: every few seconds the whole recording goes to a file next to the reports.
## A normal exit deletes it. One that is still there later belongs to a game that crashed.
func _write_journal(data: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file := FileAccess.open(_journal + ".new", FileAccess.WRITE)
	if file == null:
		return
	file.store_var(data)
	file.close()
	DirAccess.rename_absolute(_journal + ".new", _journal)


func _recover() -> void:
	for name_ in DirAccess.get_files_at(FOLDER) if DirAccess.dir_exists_absolute(FOLDER) else PackedStringArray():
		var path := FOLDER.path_join(name_)
		if name_.ends_with(".journal.new") and Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) > JOURNAL_IS_OLD_S:
			DirAccess.remove_absolute(path)  # the game stopped in the middle of writing it
		# Another copy of the game may be running, and it renews its file all the time.
		if name_.get_extension() != "journal" or path == _journal \
				or Time.get_unix_time_from_system() - FileAccess.get_modified_time(path) < JOURNAL_IS_OLD_S:
			continue
		var file := FileAccess.open(path, FileAccess.READ)
		var data: Variant = file.get_var() if file != null else null
		file = null
		DirAccess.remove_absolute(path)
		if data is Dictionary and data.has("saved_at"):
			data.reason = "The game stopped without closing, last seen %s" % data.saved_at
			data.path = _new_path()
			_writers[data.path] = WorkerThreadPool.add_task(_write.bind(data), false, "Dashcam: write report")
			return


## Runs on another thread.
func _write(data: Dictionary) -> void:
	var html := ReportWriter.build(data)
	var error := DirAccess.make_dir_recursive_absolute(FOLDER)
	if error == OK or error == ERR_ALREADY_EXISTS:
		var file := FileAccess.open(data.path, FileAccess.WRITE)
		error = FileAccess.get_open_error() if file == null else OK
		if file != null:
			file.store_string(html)
			error = file.get_error()
			file.close()
	_written.call_deferred(data.path, data.reason, error, html if OS.has_feature("web") else "")


func _written(path: String, reason: String, error: int, web_html: String) -> void:
	if _writers.has(path):
		_wait(_writers[path])
		_writers.erase(path)
	if error != OK:
		var message := "Dashcam: can't write %s: %s" % [path, error_string(error)]
		push_warning(message)
		save_failed.emit(message)
		return
	if web_html:
		JavaScriptBridge.download_buffer(web_html.to_utf8_buffer(), path.get_file(), "text/html")
	print("Dashcam: saved ", path)
	if is_inside_tree():
		if Settings.value("general/show_toast"):
			_show_toast("Dashcam saved\n%s" % path.get_file())
		if Settings.value("general/show_in_file_manager") and DisplayServer.get_name() != "headless":
			OS.shell_show_in_file_manager(path)
	saved.emit(path, reason)


func _show_toast(text: String) -> void:
	if _toast == null:
		var layer := CanvasLayer.new()
		layer.layer = 128
		add_child(layer)
		_toast = Label.new()
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.08, 0.09, 0.11, 0.9)
		box.set_content_margin_all(10)
		box.set_corner_radius_all(6)
		_toast.add_theme_stylebox_override(&"normal", box)
		_toast.position = Vector2(16, 16)
		layer.add_child(_toast)
	_toast.text = text
	_toast.show()
	var me := _toast
	get_tree().create_timer(4.0, true, false, true).timeout.connect(func() -> void:
		if is_instance_valid(me) and me.text == text:
			me.hide())


static func _wait(task: int) -> void:
	if task != -1:
		WorkerThreadPool.wait_for_task_completion(task)


func _system_info() -> Dictionary:
	var window := get_tree().root if is_inside_tree() else null
	var version := Engine.get_version_info()
	var info := {
		"Game": str(ProjectSettings.get_setting("application/config/name", "")),
		"Game version": str(ProjectSettings.get_setting("application/config/version", "")),
		"Godot": version.string,
		"Build": "editor" if OS.has_feature("editor") else ("debug export" if OS.is_debug_build() else "release export"),
		"System": ("%s %s" % [OS.get_distribution_name(), OS.get_version()]).strip_edges(),
		"Processor": "%s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()],
		"Graphics": RenderingServer.get_video_adapter_name(),
		"Renderer": "%s (%s)" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_current_rendering_driver_name()],
		"Language": OS.get_locale(),
		"Running for": "%d s" % (Time.get_ticks_msec() / 1000),
	}
	if window != null:
		info["Window"] = "%d x %d" % [window.size.x, window.size.y]
	for key: String in info.keys():
		if String(info[key]).is_empty():
			info.erase(key)
	return info

#endregion
