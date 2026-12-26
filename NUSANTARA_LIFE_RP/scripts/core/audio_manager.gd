extends Node

## Mengelola level volume Master, Musik, dan SFX serta menyimpan ke user://settings.cfg.
## Menyediakan generator suara klik UI prosedural ringan sehingga tidak bergantung file audio eksternal di Phase 1.

const SETTINGS_PATH := "user://settings.cfg"

var master_volume: float = 0.85
var music_volume: float = 0.70
var sfx_volume: float = 0.90

var _ui_player: AudioStreamPlayer = null

func _ready() -> void:
	load_audio_settings()
	apply_audio_settings()
	_setup_procedural_ui_click()

func load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", 0.85))
	music_volume = float(cfg.get_value("audio", "music_volume", 0.70))
	sfx_volume = float(cfg.get_value("audio", "sfx_volume", 0.90))

func save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("audio", "music_volume", music_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.save(SETTINGS_PATH)

func set_master_volume(val: float) -> void:
	master_volume = clampf(val, 0.0, 1.0)
	apply_audio_settings()
	save_audio_settings()

func set_music_volume(val: float) -> void:
	music_volume = clampf(val, 0.0, 1.0)
	apply_audio_settings()
	save_audio_settings()

func set_sfx_volume(val: float) -> void:
	sfx_volume = clampf(val, 0.0, 1.0)
	apply_audio_settings()
	save_audio_settings()

func apply_audio_settings() -> void:
	_set_bus_linear("Master", master_volume)
	_set_bus_linear("Music", music_volume)
	_set_bus_linear("SFX", sfx_volume)

func _set_bus_linear(bus_name: String, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	AudioServer.set_bus_mute(idx, linear_val <= 0.001)
	if linear_val > 0.001:
		AudioServer.set_bus_volume_db(idx, linear_to_db(linear_val))

func _setup_procedural_ui_click() -> void:
	_ui_player = AudioStreamPlayer.new()
	_ui_player.name = "ProceduralUIClick"
	add_child(_ui_player)

	# Membuat AudioStreamWAV pendek 45ms secara prosedural agar aman di Android tanpa aset eksternal
	var sample_rate := 22050
	var duration := 0.045
	var num_samples := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(num_samples * 2)

	for i in range(num_samples):
		var t := float(i) / float(sample_rate)
		var env := exp(-t * 95.0)
		var wave := sin(2.0 * PI * 760.0 * t) * env * 0.35
		var pcm := int(clampf(wave, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, pcm)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = sample_rate
	wav.stereo = false
	wav.data = data
	_ui_player.stream = wav

func play_ui_click() -> void:
	if _ui_player == null or sfx_volume <= 0.01 or master_volume <= 0.01:
		return
	_ui_player.volume_db = linear_to_db(sfx_volume * master_volume)
	_ui_player.play()
