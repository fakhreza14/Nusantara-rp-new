class_name NusantaraVehicleAudio
extends Node3D

## Sistem audio 3D realistis untuk 7 jenis kendaraan Nusantara Life RP.
## Menggunakan rekaman asli CC0 (res://assets/audio/vehicles/*.wav) dengan loader
## ganda (ResourceLoader + parser RIFF/PCM langsung) sehingga aman di Editor maupun APK/PCK.

const AUDIO_DIR := "res://assets/audio/vehicles/"
const LOOP_ENGINE := true
const ONESHOT := false

static var _stream_cache: Dictionary = {}

var _engine_player: AudioStreamPlayer3D = null
var _horn_player: AudioStreamPlayer3D = null
var _sfx_player: AudioStreamPlayer3D = null
var _crash_player: AudioStreamPlayer3D = null

var _profile: Dictionary = {}
var _active: bool = false
var _fade_weight: float = 0.0
var _cur_pitch: float = 1.0
var _cur_vol_db: float = -40.0
var _last_gear: String = "N"
var _shift_dip: float = 0.0
var _sputter_phase: float = 0.0
var _horn_cooldown: float = 0.0
var _air_brake_cooldown: float = 0.0
var _was_braking_hard: bool = false
var _target_bus: String = "Master"

func setup(v_type: int) -> void:
	_profile = _get_profile(v_type)
	_target_bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"

	if _engine_player == null:
		_engine_player = _make_player3d("EngineLoop3D", float(_profile["max_distance"]), float(_profile["unit_size"]), -40.0)
		_engine_player.stream = _load_wav(AUDIO_DIR + str(_profile["engine_file"]), LOOP_ENGINE)

	if _horn_player == null:
		_horn_player = _make_player3d("Horn3D", float(_profile["max_distance"]) + 18.0, 9.5, -2.0)
		_horn_player.stream = _load_wav(AUDIO_DIR + str(_profile["horn_file"]), ONESHOT)

	if _sfx_player == null:
		_sfx_player = _make_player3d("VehicleSfx3D", 32.0, 6.0, -4.0)

	if _crash_player == null:
		_crash_player = _make_player3d("Crash3D", 55.0, 8.5, -1.0)
		_crash_player.stream = _load_wav(AUDIO_DIR + "crash_impact.wav", ONESHOT)

	_cur_pitch = float(_profile["idle_pitch"])
	_cur_vol_db = -48.0
	_fade_weight = 0.0

func _make_player3d(node_name: String, max_dist: float, unit_sz: float, base_db: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.bus = _target_bus
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p.unit_size = unit_sz
	p.max_distance = max_dist
	p.volume_db = base_db
	p.max_db = 3.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	add_child(p)
	return p

static func _get_profile(v_type: int) -> Dictionary:
	match v_type:
		NusantaraVehicleSpecs.VehicleType.SEDAN:
			return {
				"engine_file": "engine_sedan.wav",
				"horn_file": "horn_car.wav",
				"idle_pitch": 0.78,
				"redline_pitch": 2.02,
				"base_db": -9.5,
				"throttle_db": 5.5,
				"horn_pitch": 1.00,
				"horn_db": -1.5,
				"start_pitch": 1.00,
				"unit_size": 6.5,
				"max_distance": 55.0,
				"has_air_brake": false,
			}
		NusantaraVehicleSpecs.VehicleType.MPV:
			return {
				"engine_file": "engine_mpv.wav",
				"horn_file": "horn_car.wav",
				"idle_pitch": 0.76,
				"redline_pitch": 1.84,
				"base_db": -10.5,
				"throttle_db": 5.0,
				"horn_pitch": 0.93,
				"horn_db": -2.0,
				"start_pitch": 0.96,
				"unit_size": 6.2,
				"max_distance": 52.0,
				"has_air_brake": false,
			}
		NusantaraVehicleSpecs.VehicleType.SUV:
			return {
				"engine_file": "engine_suv.wav",
				"horn_file": "horn_sport.wav",
				"idle_pitch": 0.74,
				"redline_pitch": 1.86,
				"base_db": -8.2,
				"throttle_db": 6.0,
				"horn_pitch": 0.88,
				"horn_db": -1.0,
				"start_pitch": 0.88,
				"unit_size": 7.5,
				"max_distance": 62.0,
				"has_air_brake": false,
			}
		NusantaraVehicleSpecs.VehicleType.SPORTS:
			return {
				"engine_file": "engine_sports.wav",
				"horn_file": "horn_sport.wav",
				"idle_pitch": 0.78,
				"redline_pitch": 2.38,
				"base_db": -7.5,
				"throttle_db": 6.8,
				"horn_pitch": 1.06,
				"horn_db": -1.5,
				"start_pitch": 1.08,
				"unit_size": 8.0,
				"max_distance": 74.0,
				"has_air_brake": false,
			}
		NusantaraVehicleSpecs.VehicleType.PICKUP:
			return {
				"engine_file": "engine_pickup.wav",
				"horn_file": "horn_car.wav",
				"idle_pitch": 0.75,
				"redline_pitch": 1.78,
				"base_db": -8.5,
				"throttle_db": 5.8,
				"horn_pitch": 0.85,
				"horn_db": -1.2,
				"start_pitch": 0.86,
				"unit_size": 7.0,
				"max_distance": 60.0,
				"has_air_brake": false,
			}
		NusantaraVehicleSpecs.VehicleType.MOTORCYCLE:
			return {
				"engine_file": "engine_motorcycle.wav",
				"horn_file": "horn_moto.wav",
				"idle_pitch": 0.80,
				"redline_pitch": 2.48,
				"base_db": -9.0,
				"throttle_db": 6.2,
				"horn_pitch": 1.05,
				"horn_db": -1.8,
				"start_pitch": 1.24,
				"unit_size": 6.8,
				"max_distance": 58.0,
				"has_air_brake": false,
			}
		NusantaraVehicleSpecs.VehicleType.BUS:
			return {
				"engine_file": "engine_bus.wav",
				"horn_file": "horn_bus.wav",
				"idle_pitch": 0.72,
				"redline_pitch": 1.66,
				"base_db": -7.0,
				"throttle_db": 6.2,
				"horn_pitch": 0.96,
				"horn_db": 0.5,
				"start_pitch": 0.78,
				"unit_size": 9.0,
				"max_distance": 82.0,
				"has_air_brake": true,
			}
		_:
			return _get_profile(NusantaraVehicleSpecs.VehicleType.SEDAN)

func _sfx_gain_db() -> float:
	if _target_bus == "SFX":
		return 0.0
	var g := maxf(0.0001, AudioManager.sfx_volume * AudioManager.master_volume)
	return linear_to_db(g)

func _is_muted() -> bool:
	return AudioManager.sfx_volume <= 0.01 or AudioManager.master_volume <= 0.01

func start_engine(play_crank: bool = true) -> void:
	_active = true
	_last_gear = "N"
	_shift_dip = 0.0
	_was_braking_hard = false
	if _engine_player != null and _engine_player.stream != null and not _engine_player.playing:
		_engine_player.pitch_scale = float(_profile["idle_pitch"])
		_engine_player.volume_db = -36.0
		_engine_player.play()
	if play_crank:
		_play_one_shot("engine_start.wav", float(_profile["start_pitch"]), -5.5)

func stop_engine(immediate: bool = false) -> void:
	_active = false
	_was_braking_hard = false
	if immediate and _engine_player != null and _engine_player.playing:
		_engine_player.stop()
		_fade_weight = 0.0

func _process(delta: float) -> void:
	if _horn_cooldown > 0.0:
		_horn_cooldown = maxf(0.0, _horn_cooldown - delta)
	if _air_brake_cooldown > 0.0:
		_air_brake_cooldown = maxf(0.0, _air_brake_cooldown - delta)
	if not _active and _engine_player != null and _engine_player.playing:
		_fade_weight = move_toward(_fade_weight, 0.0, delta * 3.8)
		if _fade_weight <= 0.01:
			_engine_player.stop()
			_fade_weight = 0.0
		else:
			_engine_player.volume_db = clampf(_cur_vol_db + linear_to_db(maxf(0.001, _fade_weight)), -60.0, 4.0)

func update_engine(delta: float, rpm_norm: float, throttle: float, brake_input: float, speed_kmh: int, max_kmh: float, gear_label: String, fuel: float, veh_health: float, in_cabin: bool) -> void:
	if _engine_player == null or _engine_player.stream == null:
		return

	var has_fuel := (fuel > 0.01)
	var should_run := _active and has_fuel and not _is_muted()
	_fade_weight = move_toward(_fade_weight, 1.0 if should_run else 0.0, delta * (2.6 if should_run else 3.2))

	if _fade_weight <= 0.01:
		if _engine_player.playing:
			_engine_player.stop()
		return

	if not _engine_player.playing:
		_engine_player.play()

	# Efek jeda RPM singkat saat ganti gigi naik
	if gear_label != _last_gear:
		var old_g := int(_last_gear) if _last_gear.is_valid_int() else 0
		var new_g := int(gear_label) if gear_label.is_valid_int() else 0
		if new_g > old_g and old_g >= 1:
			_shift_dip = 0.14
		_last_gear = gear_label
	_shift_dip = move_toward(_shift_dip, 0.0, delta * 1.1)

	# Efek desis rem angin khas bus saat melepas rem setelah melambat
	if bool(_profile.get("has_air_brake", false)):
		if brake_input > 0.45 and speed_kmh > 14:
			_was_braking_hard = true
		elif _was_braking_hard and brake_input < 0.15:
			_was_braking_hard = false
			if _air_brake_cooldown <= 0.0:
				_air_brake_cooldown = 1.6
				_play_one_shot("air_brake.wav", 1.0, -5.0)

	var spd_ratio := clampf(float(speed_kmh) / maxf(max_kmh, 60.0), 0.0, 1.0)
	var effective_rpm := clampf(rpm_norm * 0.68 + spd_ratio * 0.32 - _shift_dip, 0.08, 1.05)

	# Mesin brebet ringan ketika kondisi kendaraan kritis (<25%)
	var sputter_mul := 1.0
	var sputter_db := 0.0
	if veh_health < 25.0 and throttle > 0.1:
		_sputter_phase += delta * 24.0
		sputter_mul = 0.94 + 0.06 * sin(_sputter_phase)
		sputter_db = -2.2 if sin(_sputter_phase * 0.7) < -0.5 else 0.0

	var target_pitch := lerpf(float(_profile["idle_pitch"]), float(_profile["redline_pitch"]), effective_rpm) * sputter_mul
	_cur_pitch = lerpf(_cur_pitch, target_pitch, clampf(delta * 9.5, 0.0, 1.0))
	_engine_player.pitch_scale = clampf(_cur_pitch, 0.45, 2.8)

	var cabin_damp := -4.2 if in_cabin else 0.0
	var fade_db := linear_to_db(maxf(0.001, _fade_weight))
	var load_factor := clampf(throttle * 0.75 + spd_ratio * 0.35, 0.0, 1.0)
	var target_db := float(_profile["base_db"]) + load_factor * float(_profile["throttle_db"]) + cabin_damp + sputter_db + fade_db + _sfx_gain_db()
	_cur_vol_db = lerpf(_cur_vol_db, target_db, clampf(delta * 10.0, 0.0, 1.0))
	_engine_player.volume_db = clampf(_cur_vol_db, -60.0, 4.0)

func play_horn() -> void:
	if _horn_player == null or _horn_player.stream == null or _horn_cooldown > 0.0 or _is_muted():
		return
	_horn_cooldown = 0.18
	_horn_player.pitch_scale = float(_profile["horn_pitch"])
	_horn_player.volume_db = float(_profile["horn_db"]) + _sfx_gain_db()
	_horn_player.play()

func play_door_close(is_heavy: bool = false) -> void:
	_play_one_shot("door_close.wav", 0.80 if is_heavy else 1.0, -4.5)

func play_crash(impact_dv: float) -> void:
	if _crash_player == null or _crash_player.stream == null or _is_muted():
		return
	var intensity := clampf((impact_dv - 10.0) / 18.0, 0.25, 1.0)
	_crash_player.pitch_scale = lerpf(1.06, 0.84, intensity)
	_crash_player.volume_db = lerpf(-9.5, 0.5, intensity) + _sfx_gain_db()
	_crash_player.play()

func _play_one_shot(filename: String, pitch: float, base_db: float) -> void:
	if _sfx_player == null or _is_muted():
		return
	var st := _load_wav(AUDIO_DIR + filename, ONESHOT)
	if st == null:
		return
	_sfx_player.stream = st
	_sfx_player.pitch_scale = pitch
	_sfx_player.volume_db = base_db + _sfx_gain_db()
	_sfx_player.play()

static func _load_wav(res_path: String, should_loop: bool) -> AudioStream:
	var cache_key := res_path + ("#loop" if should_loop else "#once")
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key] as AudioStream

	var stream: AudioStream = null

	# 1) Coba muat langsung via ResourceLoader bila sudah di-import Godot
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is AudioStreamWAV:
			var wav := (loaded as AudioStreamWAV).duplicate() as AudioStreamWAV
			if should_loop:
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
				var channels := 2 if wav.stereo else 1
				wav.loop_begin = 0
				wav.loop_end = int(wav.data.size() / maxi(1, bytes_per_sample * channels))
			else:
				wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
			stream = wav
		elif loaded is AudioStream:
			stream = loaded as AudioStream

	# 2) Fallback aman: baca byte WAV PCM RIFF mentah langsung (bekerja tanpa file .import)
	if stream == null and FileAccess.file_exists(res_path):
		var raw := FileAccess.get_file_as_bytes(res_path)
		stream = _parse_pcm_wav(raw, should_loop)

	if stream != null:
		_stream_cache[cache_key] = stream
	return stream

static func _parse_pcm_wav(bytes: PackedByteArray, should_loop: bool) -> AudioStreamWAV:
	if bytes.size() < 44:
		return null
	if bytes.slice(0, 4).get_string_from_ascii() != "RIFF" or bytes.slice(8, 12).get_string_from_ascii() != "WAVE":
		return null

	var offset := 12
	var audio_format := 1
	var channels := 1
	var sample_rate := 22050
	var bits_per_sample := 16
	var pcm_data := PackedByteArray()

	while offset + 8 <= bytes.size():
		var chunk_id := bytes.slice(offset, offset + 4).get_string_from_ascii()
		var chunk_size := bytes.decode_u32(offset + 4)
		offset += 8
		if offset + chunk_size > bytes.size():
			break
		if chunk_id == "fmt " and chunk_size >= 16:
			audio_format = bytes.decode_u16(offset)
			channels = bytes.decode_u16(offset + 2)
			sample_rate = bytes.decode_u32(offset + 4)
			bits_per_sample = bytes.decode_u16(offset + 14)
		elif chunk_id == "data":
			pcm_data = bytes.slice(offset, offset + chunk_size)
			break
		offset += chunk_size
		if (chunk_size & 1) == 1:
			offset += 1

	if audio_format != 1 or pcm_data.is_empty():
		return null

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits_per_sample == 16 else AudioStreamWAV.FORMAT_8_BITS
	wav.stereo = (channels >= 2)
	wav.mix_rate = sample_rate
	wav.data = pcm_data
	if should_loop:
		var bytes_per_sample := maxi(1, int(bits_per_sample / 8))
		var ch := maxi(1, channels)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(pcm_data.size() / (bytes_per_sample * ch))
	else:
		wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	return wav
