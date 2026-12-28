extends Node
## Runs without a window:  godot --headless --path . res://test/test_main.tscn
## Prints one line per check, the path of the file it made, and exits with 1 on a failure.

const Dummy := preload("res://test/dummy.gd")

var failed := 0
var passed := 0
var slow := false


func check(name_: String, ok: bool, detail: Variant = "") -> void:
	if ok:
		passed += 1
		print("ok - ", name_)
	else:
		failed += 1
		print("NOT OK - ", name_, "  ", detail)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)


func picture(color: Color) -> void:
	var image := Image.create(960, 540, false, Image.FORMAT_RGBA8)
	image.fill(color)
	Dashcam._encode(image, Time.get_ticks_msec())
	Dashcam._collect_shot()


func _process(_delta: float) -> void:
	if slow:
		OS.delay_msec(120)


func _ready() -> void:
	await get_tree().process_frame
	await run()
	print("%d passed, %d failed" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func forever(n: int) -> int:
	return forever(n + 1) + 1


func run() -> void:
	check("records in the editor build", Dashcam.recording)
	check("takes no pictures without a window", Dashcam._shot_every == 0 or DisplayServer.get_name() != "headless")

	var hotkey := Dashcam._parse_hotkey("Ctrl+F12")
	check("reads Ctrl+F12", hotkey.keycode == KEY_F12 and hotkey.ctrl_pressed and not hotkey.shift_pressed)
	check("an empty hotkey means none", Dashcam._parse_hotkey("  ") == null)
	check("a wrong hotkey means none", Dashcam._parse_hotkey("Banana") == null)
	var press := InputEventKey.new()
	press.keycode = KEY_F7
	press.shift_pressed = true
	check("the hotkey works while Shift is held", Dashcam._is_hotkey(press))
	Dashcam._hotkey.ctrl_pressed = true
	check("Ctrl+F7 needs Ctrl", not Dashcam._is_hotkey(press))
	Dashcam._hotkey.ctrl_pressed = false

	# First half: red picture, A down, hp 5.
	var dummy := Dummy.new()
	dummy.name = "Işık kapısı"
	add_child(dummy)
	var friend := Node2D.new()
	friend.name = "Friend"
	add_child(friend)
	dummy.friend = friend
	dummy.save_game = {"slots": {"one": range(50_000), "password": "do-not-record-me"}}
	Dashcam.watch(dummy, ["score", "position:x"])
	picture(Color.RED)
	print("first half")
	var t := Time.get_ticks_usec()
	for i in 20:
		Dashcam._plain(dummy.save_game)
	check("a big dictionary is not turned into text as a whole", Time.get_ticks_usec() - t < 200_000, Time.get_ticks_usec() - t)
	key(KEY_A, true)
	await wait(0.6)
	dummy.position = Vector2(12.5, -4)
	dummy.bad_number = INF
	dummy.bag = ["sword", "</script>"]

	# Second half: blue picture, A up, B down, hp 2, then a script error.
	key(KEY_A, false)
	key(KEY_B, true)
	key(KEY_C, true)
	key(KEY_C, false)
	picture(Color.BLUE)
	print("second half")
	dummy.hp = 2
	# The rows before this one have fewer columns. They must keep their meaning.
	Dashcam.watch(dummy, ["scale:y"])
	Dashcam.mark("boss <b>spawned</b>")
	print("nasty: </script><script>window.pwned = 1</script> & \"quotes\" \\ \u2028 \v\u0007 \u001b[31mred\u001b[0m ışık 🎮")
	print("paths: %s/games/x and C:\\Users\\Ayşe\\AppData\\x and C:/Users/ayse/x and /home/ayse/x and /Users/ayse/x and file:///home/ayse/x; but res://scenes/home/shop.tscn and /root/Users/Door" % OS.get_environment("HOME"))
	var profile := OS.get_environment("USERPROFILE")
	print("profile: %s\\AppData\\save.dat and %s/AppData" % [profile, profile.replace("\\", "/").to_lower()])
	print("/*DASHCAM_DATA*/")
	push_warning("a warning")
	push_error("an engine style error")
	for i in 40:
		print("again and again")

	await get_tree().process_frame

	var edit := LineEdit.new()
	add_child(edit)
	edit.grab_focus()
	await get_tree().process_frame
	key(KEY_Q, true)
	key(KEY_Q, false)
	await get_tree().process_frame
	var labels := Dashcam._inputs.map(func(e: Array) -> String: return e[2])
	check("keeps presses", "A" in labels and "B" in labels and "C" in labels, labels)
	check("does not keep what is typed into a text field", "Q" not in labels and "(typing)" in labels, labels)
	key(KEY_B, false)
	await get_tree().process_frame
	check("a key let go in a text field is let go", not Dashcam._held_now.has("k%d" % KEY_B))
	edit.queue_free()

	friend.free()
	await wait(0.3)
	Dashcam._error_saves = 0
	Dashcam._last_error_save = -1_000_000_000
	dummy.fail()
	var got: Array = await Dashcam.saved
	check("a script error saves by itself", got[1].begins_with("Script error"), got)
	dummy.fail()
	await wait(0.2)
	check("the next error soon after does not", Dashcam._error_save_at == 0)

	var second := Dashcam.save("asked for by the test")
	var third := Dashcam.save("asked for again")
	check("two saves in one second get two names", second != third and second and third, [second, third])
	await Dashcam.saved
	await Dashcam.saved
	check("both files are there", FileAccess.file_exists(second) and FileAccess.file_exists(third))
	print("DASHCAM_FILE=", second)

	var html := FileAccess.get_file_as_string(second)
	var json := html.get_slice('<script type="application/json" id="data">', 1).get_slice("</script>", 0)
	var parsed: Variant = JSON.parse_string(json)
	check("the data block is JSON", parsed is Dictionary)
	check("values with secret names are left out", "do-not-record-me" not in html and "api_token" not in html)
	check("no markup from the game gets through", "window.pwned = 1</script>" not in html and "<img src=x" not in html)
	check("no user names in paths", "ayse" not in html and "Ayşe" not in html)
	check("project and node paths stay whole", "res://scenes/home/shop.tscn" in html and "/root/Users/Door" in html)
	check("the getters of the game are not run", not dummy.getter_ran)

	# The buffers stay small, whatever the game does.
	Dashcam._window_ms = 1000
	for i in 20_000:
		print("flood %d" % i)
	for i in 300:
		key(KEY_F, i % 2 == 0)
	key(KEY_G, true)
	await wait(0.2)
	check("a flood of lines is cut", Dashcam._log.size() <= Dashcam.MAX_LOG, Dashcam._log.size())
	Dashcam._trim(Time.get_ticks_msec())
	check("the lost lines are counted", Dashcam._log_dropped > 0, Dashcam._log_dropped)
	await wait(2.2)
	check("old samples are dropped", Dashcam._samples.size() <= 21, Dashcam._samples.size())
	check("old lines are dropped", Dashcam._log.size() < 5, Dashcam._log.size())
	check("old pictures are dropped", Dashcam._shots.is_empty() or DisplayServer.get_name() != "headless")
	check("a key held since before the window is still known", Dashcam._held_at_start.has("k%d" % KEY_G), Dashcam._held_at_start)
	check("a released key is not", not Dashcam._held_at_start.has("k%d" % KEY_F))
	check("lines lost long ago are not counted", Dashcam._log_dropped == 0, Dashcam._log_dropped)
	key(KEY_G, false)

	Input.action_press("dash")
	await wait(0.3)
	check("an action pressed from code is seen", &"dash" in Dashcam._samples[-1][4], Dashcam._samples[-1][4])
	Input.action_release("dash")

	InputMap.erase_action("dash")
	await wait(1.3)
	check("an action the game erased is no error", not Dashcam._log.any(func(e: Dictionary) -> bool: return "dash" in e.m), Dashcam._log)

	var pooled := CharacterBody2D.new()
	add_child(pooled)
	for i in 100:
		remove_child(pooled)
		add_child(pooled)
	check("a node that comes and goes is listed once", Dashcam._characters.size() < 10, Dashcam._characters.size())
	pooled.free()

	forever(0)
	check("infinite recursion counts as a script error", Dashcam._logger.take().any(func(e: Dictionary) -> bool: return e.k == "script"))

	slow = true
	await wait(4.0)
	slow = false
	var oldest: int = Time.get_ticks_msec() - Dashcam._samples[0][0]
	check("a game at 8 fps still drops old samples", oldest < 3000, oldest)

	for i in 60:
		var many := Dummy.new()
		many.name = "Many%d" % i
		add_child(many)
		many.queue_free() if i % 2 else many.add_to_group("dashcam")
	await wait(0.4)
	check("only so many nodes are sampled", Dashcam._samples[-1][5].size() <= Dashcam._max_nodes, Dashcam._samples[-1][5].size())
