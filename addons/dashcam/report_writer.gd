extends RefCounted
## Turns a recording into the HTML file. Runs on another thread, so it only touches
## the data it is given. Everything from the game goes through [method _clean] and
## ends up as JSON inside a data block, never as HTML.

const Template := preload("viewer_template.gd")
const VERSION := "0.1.0"


static func build(data: Dictionary) -> String:
	var clean := Cleaner.new()
	var start: int = data.now - data.window
	var first: int = data.now
	for list: Array in [data.samples, data.inputs, data.marks, data.shots]:
		if not list.is_empty():
			first = mini(first, list[0][0])
	if not data.log.is_empty():
		first = mini(first, data.log[0].t)
	start = maxi(start, first)

	var report := {
		"v": 1,
		"dashcam": VERSION,
		"reason": clean.text(data.reason),
		"file": data.path.get_file(),
		"savedAt": data.saved_at,
		"length": maxi(1, data.now - start),
		"picturesOn": data.pictures,
		"dropped": data.dropped,
		"info": {},
	}
	for key: String in data.info:
		report.info[key] = clean.text(data.info[key])

	var samples := {"t": [], "fps": [], "ms": [], "mouse": [], "actions": [], "paused": [], "nodes": [], "mem": []}
	var tracks := {}
	for sample: Array in data.samples:
		var i: int = samples.t.size()
		samples.t.append(maxi(0, sample[0] - start))
		samples.fps.append(roundi(sample[1]))
		samples.ms.append(snappedf(sample[2] / 1000.0, 0.1))
		samples.mouse.append([snappedf(sample[3].x, 0.001), snappedf(sample[3].y, 0.001)] if sample[3].is_finite() else [-1, -1])
		samples.actions.append(clean.list(sample[4]))
		samples.paused.append(1 if sample[6] else 0)
		samples.nodes.append(sample[7])
		samples.mem.append(sample[8])
		_add_values(tracks, i, sample[5], data.tracks, clean)
	report.samples = samples
	for track: Dictionary in tracks.values():
		track.props = track.props.filter(func(p: Array) -> bool: return not _is_boring(p))
		if track.to == samples.t.size() - 1:
			track.to = -1
	report.tracks = tracks.values()

	report.scenes = data.scenes.map(func(s: Array) -> Array: return [maxi(0, s[0] - start), clean.text(s[1])])
	report.marks = data.marks.map(func(m: Array) -> Array: return [maxi(0, m[0] - start), clean.text(m[1])])
	report.held = data.held.values().map(func(e: Array) -> Array: return [e[1], clean.text(e[2]), clean.text(e[4])])
	report.inputs = data.inputs.map(func(e: Array) -> Array:
		return [maxi(0, e[0] - start), e[1], clean.text(e[2]), 1 if e[3] else 0, clean.text(e[4])])
	report.log = data.log.map(func(e: Dictionary) -> Dictionary:
		var line := {"t": maxi(0, e.t - start), "k": e.k, "m": clean.text(e.m)}
		if e.has("at"):
			line.at = clean.text(e.at)
			line.bt = clean.list(e.bt)
		return line)
	report.trees = data.trees.map(func(s: Array) -> Array:
		return [maxi(0, s[0] - start), s[1].map(func(row: Array) -> Array:
			return [row[0], clean.text(row[1]), row[2], clean.text(row[3]), row[4]])])
	report.shots = data.shots.map(func(s: Array) -> Array:
		return [maxi(0, s[0] - start), Marshalls.raw_to_base64(s[1]), s[2], s[3]])

	var json := JSON.stringify(report).replace("<", "\\u003c").replace(">", "\\u003e").replace("&", "\\u0026")
	return Template.HTML.replace("/*DASHCAM_DATA*/", json)


## Values are written once and then only when they change.
static func _add_values(tracks: Dictionary, i: int, values: Dictionary, known: Dictionary, clean: Cleaner) -> void:
	for id: int in values:
		if not known.has(id):
			continue
		var info: Array = known[id]
		if not tracks.has(id):
			var props := []
			for property: NodePath in info[2]:
				props.append([clean.text(String(property).trim_prefix(":")), []])
			tracks[id] = {"path": clean.text(info[0]), "cls": info[1], "from": i, "to": i, "props": props}
		var track: Dictionary = tracks[id]
		track.to = i
		var row: Array = values[id]
		for p in mini(row.size(), track.props.size()):
			var value: Variant = _json_value(row[p], clean)
			var changes: Array = track.props[p][1]
			if changes.is_empty() or typeof(changes[-1][1]) != typeof(value) or changes[-1][1] != value:
				changes.append([i, value])


## "visible: true" from beginning to end only takes up space.
static func _is_boring(property: Array) -> bool:
	const DEFAULTS := {"visible": "true", "rotation": "0.0", "velocity": "(0.0, 0.0)", "linear_velocity": "(0.0, 0.0)"}
	return property[1].size() == 1 and str(property[1][0][1]) == DEFAULTS.get(property[0], "?")


static func _json_value(value: Variant, clean: Cleaner) -> Variant:
	match typeof(value):
		TYPE_BOOL:
			return value
		TYPE_INT:
			# JavaScript would change the last digits of a longer number, such as a Steam ID.
			return value if absi(value) <= 9007199254740991 else str(value)
		TYPE_FLOAT:
			if not is_finite(value) or absf(value) >= 1e12:
				return str(value)
			return snappedf(value, 0.001 if absf(value) >= 0.01 else 0.000001)
		TYPE_VECTOR2:
			return "(%s, %s)" % [_num(value.x), _num(value.y)]
		TYPE_VECTOR3:
			return "(%s, %s, %s)" % [_num(value.x), _num(value.y), _num(value.z)]
	return clean.text(str(value))


static func _num(value: float) -> String:
	return str(snappedf(value, 0.01)) if is_finite(value) else str(value)


## Takes the user name out of paths, and characters out that JSON does not allow.
class Cleaner:
	var _homes: Array[RegEx] = []
	# Only at the start of a path, because res://scenes/home/shop.tscn and /root/Home/Door name nobody.
	var _user_path := RegEx.create_from_string("(?i)((?:(?<![a-z])[a-z]:|(?<![\\w:/\\\\.)-])(?:file:|/mnt/[a-z])?)[\\\\/]+(?:users|home|documents and settings)[\\\\/]+)(?!shared\\b|public\\b)[^\\\\/\"'<>|:*?\\s]+")
	var _control := RegEx.create_from_string("\\x1b\\[[0-9;]*[A-Za-z]|[\\x00-\\x08\\x0b\\x0c\\x0e-\\x1f\\x7f]")

	func _init() -> void:
		for variable: String in ["USERPROFILE", "HOME"]:
			var home := OS.get_environment(variable).replace("\\", "/").trim_suffix("/")
			# "/root" names nobody, and it is also how every Godot node path begins.
			if home.length() < 4 or home == "/root":
				continue
			var pattern := ""
			for i in home.length():
				var c := home[i]
				pattern += "[\\\\/]+" if c == "/" else ("\\" + c if c in "\\.^$|()[]{}*+?-" else c)
			# Not followed by a letter: /home/al must not match /home/alice.
			_homes.append(RegEx.create_from_string("(?i)" + pattern + "(?![\\w-])"))

	func text(value: Variant) -> String:
		var out := str(value)
		if "/" in out or "\\" in out:
			for home in _homes:
				out = home.sub(out, "~", true)
			out = _user_path.sub(out, "$1***", true)
		return _control.sub(out, "", true)

	func list(values: Array) -> Array:
		return values.map(func(value: Variant) -> String: return text(value))
