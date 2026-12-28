extends Logger
## Collects log lines and errors. Godot calls this from any thread, so it only
## appends to a list behind a mutex. It must never print, or it would call itself.

const MAX_PENDING := 2000
const MAX_CHARS := 4000
const KINDS := ["error", "warn", "script", "shader"]

var _mutex := Mutex.new()
var _pending: Array[Dictionary] = []
var _dropped := 0


func _log_message(message: String, error: bool) -> void:
	var text := message.strip_edges(false, true)
	if text.is_empty():
		return
	_add({"t": Time.get_ticks_msec(), "k": "stderr" if error else "print", "m": text.left(MAX_CHARS)})


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
	var trace: Array[String] = []
	for backtrace in script_backtraces:
		for i in mini(backtrace.get_frame_count(), 32):
			trace.append("%s (%s:%d)" % [backtrace.get_frame_function(i), backtrace.get_frame_file(i), backtrace.get_frame_line(i)])
	var kind: String = KINDS[clampi(error_type, 0, 3)]
	var message := rationale if not rationale.is_empty() else code
	if message.begins_with("Stack underflow! (Engine Bug)"):
		# When a script calls itself forever, the stack is full, so this function can't run for
		# that error. It can for the ones that Godot prints right after it.
		kind = "script"
		message = "Stack overflow. Check for infinite recursion in your script."
	_add({
		"t": Time.get_ticks_msec(),
		"k": kind,
		"m": message.left(MAX_CHARS),
		"at": "%s (%s:%d)" % [function, file, line],
		"bt": trace,
	})


func _add(entry: Dictionary) -> void:
	_mutex.lock()
	if _pending.size() < MAX_PENDING:
		_pending.append(entry)
	else:
		_dropped += 1
	_mutex.unlock()


## Hands over everything that came in since the last call.
func take() -> Array[Dictionary]:
	_mutex.lock()
	var out := _pending
	if not out.is_empty():
		_pending = []
	_mutex.unlock()
	return out


func take_dropped() -> int:
	_mutex.lock()
	var out := _dropped
	_dropped = 0
	_mutex.unlock()
	return out
