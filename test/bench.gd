extends Node2D
## Measures what Dashcam costs per frame on the main thread.
##   godot --path . --disable-vsync res://test/bench.tscn        (35 seconds)
## 500 moving nodes, 24 of them recorded, 20 log lines and 10 key events a second.

const SECONDS := 35.0
const Dummy := preload("res://test/dummy.gd")

var _frames := {"nothing": [], "sample": [], "picture": [], "tidy up": []}
var _time := 0.0
var _all := 0.0
var _count := 0
var _next := 0.0
var _nodes: Array[Node2D] = []
var _memory := 0


func _ready() -> void:
	for i in 500:
		var node: Node2D = Dummy.new() if i < 24 else Node2D.new()
		if i >= 24:
			node.draw.connect(func() -> void: node.draw_circle(Vector2.ZERO, 6, Color.from_hsv(i / 500.0, 0.6, 0.9)))
		add_child(node)
		_nodes.append(node)
	Dashcam.set_process(false)
	_memory = OS.get_static_memory_usage()


func _process(delta: float) -> void:
	_time += delta
	for i in _nodes.size():
		_nodes[i].position = Vector2(480 + cos(_time + i) * i, 270 + sin(_time * 1.3 + i) * i * 0.5)
	if _time > _next:
		_next += 0.1
		for i in 2:
			print("line %d at %.2f" % [i, _time])
		var event := InputEventKey.new()
		event.keycode = KEY_A
		event.pressed = int(_time * 10) % 2 == 0
		Input.parse_input_event(event)

	var samples: int = Dashcam._samples.size()
	var shots: int = Dashcam._shot_task
	var trim: int = Dashcam._next_trim
	var before := Time.get_ticks_usec()
	Dashcam._process(delta)
	var cost := Time.get_ticks_usec() - before
	var kind := "nothing"
	if Dashcam._samples.size() != samples:
		kind = "sample"
	elif Dashcam._next_trim != trim:
		kind = "tidy up"
	elif Dashcam._shot_task != -1 and Dashcam._shot_task != shots:
		kind = "picture"
	_frames[kind].append(cost)
	_all += cost
	_count += 1
	if _time >= SECONDS:
		_report()


func _report() -> void:
	set_process(false)
	Dashcam._window_ms = 30_000
	var lines := PackedStringArray(["", "RESULT %d frames, %.0f fps, %s" % [_count, _count / _time, RenderingServer.get_video_adapter_name()],
			"RESULT mean over all frames: %.3f ms" % (_all / _count / 1000.0)])
	for kind: String in _frames:
		var list: Array = _frames[kind]
		if list.is_empty():
			continue
		list.sort()
		lines.append("RESULT %-8s %6d frames  median %.3f ms  99%% below %.3f ms  worst %.3f ms" % [kind, list.size(),
				list[list.size() / 2] / 1000.0, list[int(list.size() * 0.99)] / 1000.0, list[-1] / 1000.0])
	lines.append("RESULT memory grew by %.1f MB, pictures %.1f MB of it" % [(OS.get_static_memory_usage() - _memory) / 1048576.0,
			Dashcam._shots.reduce(func(sum: int, s: Array) -> int: return sum + s[1].size(), 0) / 1048576.0])
	var before := Time.get_ticks_usec()
	Dashcam.save("bench")
	lines.append("RESULT save(): %.2f ms on the main thread" % ((Time.get_ticks_usec() - before) / 1000.0))
	var got: Array = await Dashcam.saved
	lines.append("RESULT file written after %.0f ms, %.1f MB" % [(Time.get_ticks_usec() - before) / 1000.0, FileAccess.get_file_as_bytes(got[0]).size() / 1048576.0])
	for line in lines:
		print(line)
	get_tree().quit()
