class_name NusantaraWorldStreamer
extends Node

## Mengelola World Streaming 5 Distrik Kota Nusantara agar Android tidak memuat seluruh
## detail objek secara bersamaan, menjaga penggunaan RAM dan draw call tetap efisien.

signal district_changed(district_name: String)

const STREAM_IN_RADIUS := 340.0
const STREAM_OUT_RADIUS := 430.0
const MIN_CORE_IN_RADIUS := 140.0

var _chunks: Array[Dictionary] = []
var _player_ref: Node3D = null
var _current_district: String = "DOWNTOWN"
var _check_timer: float = 0.0
var _last_stream_pos: Vector3 = Vector3(1e9, 0.0, 1e9)
var _stream_scale: float = 1.0

func _ready() -> void:
	_stream_scale = _compute_stream_scale(SettingsManager.quality_preset)
	if not SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.connect(_on_graphics_applied)

func _exit_tree() -> void:
	if SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.disconnect(_on_graphics_applied)

func _compute_stream_scale(preset_q: int) -> float:
	match preset_q:
		GraphicsPresets.Quality.LOW:
			return 0.45
		GraphicsPresets.Quality.MEDIUM:
			return 0.72
		GraphicsPresets.Quality.HIGH:
			return 1.0
		GraphicsPresets.Quality.ULTRA:
			return 1.22
		_:
			return 0.72

func _on_graphics_applied(preset_q: int) -> void:
	_stream_scale = _compute_stream_scale(preset_q)
	_last_stream_pos = Vector3(1e9, 0.0, 1e9)
	_update_streaming()

func register_chunk(
	district_name: String,
	node: Node3D,
	center: Vector3,
	stream_in_r: float = STREAM_IN_RADIUS,
	stream_out_r: float = STREAM_OUT_RADIUS,
	is_district_label: bool = true
) -> void:
	_chunks.append({
		"name": district_name,
		"node": node,
		"center": center,
		"in_r": stream_in_r,
		"out_r": maxf(stream_out_r, stream_in_r + 75.0),
		"is_label": is_district_label,
		"active": true,
	})

func set_follow_target(target: Node3D) -> void:
	_player_ref = target
	_last_stream_pos = Vector3(1e9, 0.0, 1e9)
	_update_streaming()

func get_current_district() -> String:
	return _current_district

func _process(delta: float) -> void:
	_check_timer += delta
	if _check_timer >= 0.35:
		_check_timer = 0.0
		_update_streaming()

func _update_streaming() -> void:
	if _player_ref == null or _chunks.is_empty():
		return

	var pos := _player_ref.global_position
	if pos.distance_squared_to(_last_stream_pos) < 16.0:
		return
	_last_stream_pos = pos

	var nearest_name := _current_district
	var nearest_dist_sq := INF

	for chunk in _chunks:
		var c_node: Node3D = chunk["node"]
		if c_node == null or not is_instance_valid(c_node):
			continue
		var c_pos: Vector3 = chunk["center"]
		var dx := pos.x - c_pos.x
		var dz := pos.z - c_pos.z
		var dist_sq := dx * dx + dz * dz

		if bool(chunk.get("is_label", true)) and dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest_name = str(chunk["name"])

		var raw_in := float(chunk.get("in_r", STREAM_IN_RADIUS))
		var raw_out := float(chunk.get("out_r", STREAM_OUT_RADIUS))
		var in_r := maxf(MIN_CORE_IN_RADIUS if raw_in >= 240.0 else 130.0, raw_in * _stream_scale)
		var out_r := maxf(in_r + 65.0, raw_out * _stream_scale)
		var was_active := bool(chunk["active"])
		if was_active and dist_sq > out_r * out_r:
			chunk["active"] = false
			c_node.visible = false
			c_node.process_mode = Node.PROCESS_MODE_DISABLED
		elif not was_active and dist_sq < in_r * in_r:
			chunk["active"] = true
			c_node.visible = true
			c_node.process_mode = Node.PROCESS_MODE_INHERIT

	if nearest_name != _current_district:
		_current_district = nearest_name
		emit_signal("district_changed", _current_district)
