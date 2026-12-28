extends Node
## Plays the demo by itself with real key events, for the tests and the README picture:
##   godot --path . -- --autoplay

const ROUTE := [Vector2(480, 102), Vector2(150, 128), Vector2(150, 300), Vector2(300, 300),
		Vector2(430, 280), Vector2(480, 140), Vector2(820, 140), Vector2(828, 330)]

var _step := 0
var _pause := 0.4
var _down := {}


func _physics_process(delta: float) -> void:
	_pause -= delta
	if _pause > 0.0:
		return
	var player: Node2D = get_parent().get_node("Player")
	var way: Vector2 = Vector2.ZERO if _step >= ROUTE.size() else ROUTE[_step] - player.global_position
	_key(KEY_A, way.x < -9.0)
	_key(KEY_D, way.x > 9.0)
	_key(KEY_W, way.y < -9.0)
	_key(KEY_S, way.y > 9.0)
	_key(KEY_SPACE, _step in [1, 6] and absf(way.x) < 260.0 and absf(way.x) > 200.0)
	if _step < ROUTE.size() and way.length() < 14.0:
		_step += 1
		_pause = 0.18


func _key(key: Key, pressed: bool) -> void:
	if _down.get(key, false) == pressed:
		return
	_down[key] = pressed
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = pressed
	Input.parse_input_event(event)
