class_name NusantaraEnvironmentController
extends Node

## Mengatur Siklus Siang-Malam 6-Tahap 24 Jam Realtime Indonesia (WIB / UTC+7),
## Sky Shader Atmosfer + Awan + Bintang, Color Grading Filmic ACES, Cahaya Bulan
## & Lampu Jalan Malam, serta Cuaca Realtime Indonesia via Open-Meteo API.

signal time_updated(hour_24: float, weather_name: String)

enum WeatherType {
	CLEAR = 0,
	CLOUDY = 1,
	RAIN = 2,
	STORM = 3,
	FOG = 4,
}

@export var world_env: WorldEnvironment
@export var sun_light: DirectionalLight3D
@export var bounce_light: DirectionalLight3D
@export var time_speed_hours_per_sec: float = 0.012
@export var realtime_clock_enabled: bool = true
@export var realtime_weather_enabled: bool = true

var current_hour: float = 9.5
var current_day_index: int = 0
var current_weather: int = WeatherType.CLEAR
var current_temperature_c: float = 29.0
var current_humidity_pct: int = 72
var current_wind_kmh: float = 8.0
var current_weather_code: int = -1
var current_weather_detail: String = "Cerah"
var has_live_weather: bool = false
var current_date_dict: Dictionary = {}
var _materials: NusantaraPBRMaterials = null
var _ocean_mat: ShaderMaterial = null
var _rain_particles: GPUParticles3D = null
var _rain_process_mat: ParticleProcessMaterial = null
var _sky_shader_mat: ShaderMaterial = null
var _env: Environment = null
var _follow_target: Node3D = null
var _street_pool_lights: Array[OmniLight3D] = []
var _weather_timer: float = 180.0
var _weather_refresh_timer: float = 0.0
var _weather_updated_unix: int = 0
var _weather_http: HTTPRequest = null
var _weather_in_flight: bool = false
var _manual_time_override: bool = false
var _manual_weather_override: bool = false
var _light_timer: float = 0.0
var _lightning_timer: float = 6.0
var _lightning_flash: float = 0.0

const WORLD_TIME_SAVE_PATH := "user://world_time.cfg"
const DAY_NAMES := ["SENIN", "SELASA", "RABU", "KAMIS", "JUMAT", "SABTU", "MINGGU"]
const WEEKDAY_NAMES_ID := ["MINGGU", "SENIN", "SELASA", "RABU", "KAMIS", "JUMAT", "SABTU"]
const WEEKDAY_SHORT_ID := ["MIN", "SEN", "SEL", "RAB", "KAM", "JUM", "SAB"]
const MONTH_NAMES_ID := ["", "JAN", "FEB", "MAR", "APR", "MEI", "JUN", "JUL", "AGU", "SEP", "OKT", "NOV", "DES"]
const INDONESIA_TZ_OFFSET_SEC := 7 * 3600 # WIB (Asia/Jakarta, UTC+7)
const INDONESIA_TZ_LABEL := "WIB"
const WEATHER_REFRESH_INTERVAL_SEC := 600.0 # Refresh cuaca tiap 10 menit
const WEATHER_RETRY_INTERVAL_SEC := 60.0 # Coba ulang tiap 60 detik jika offline
const OPEN_METEO_URL := "https://api.open-meteo.com/v1/forecast?latitude=-6.2088&longitude=106.8456&current=weather_code,temperature_2m,relative_humidity_2m,wind_speed_10m,is_day&timezone=Asia%2FJakarta"

var _save_timer: float = 0.0
var _active_biome: String = "city"
var _last_city_glow: float = -1.0
var _last_sky_night: float = -1.0
var _last_sky_gold: float = -1.0
var _last_sky_over: float = -1.0
var _last_sky_storm: float = -1.0
var _last_sky_cov: float = -1.0
var _last_lightning_pushed: float = -1.0
var _last_clock_minute_emitted: int = -1
var _last_weather_emitted: int = -1
var _last_pool_pos: Vector3 = Vector3(1e9, 0.0, 1e9)
var _last_rain_pos: Vector3 = Vector3(1e9, 0.0, 1e9)
var _last_weather_detail_emitted: String = ""

func set_biome_fog_tint(biome: String) -> void:
	if _active_biome == biome:
		return
	_active_biome = biome
	_update_lighting()

func setup(mats: NusantaraPBRMaterials, follow: Node3D) -> void:
	_materials = mats
	_follow_target = follow
	if world_env != null and world_env.environment != null:
		_env = world_env.environment
		if _env.sky != null and _env.sky.sky_material is ShaderMaterial:
			_sky_shader_mat = _env.sky.sky_material as ShaderMaterial
	load_world_time()
	if realtime_clock_enabled and not _manual_time_override:
		_sync_realtime_clock()
	_create_rain_particles()
	_create_street_pool_lights()
	_setup_weather_http()
	_apply_settings_quality()
	if not SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.connect(_on_graphics_applied)
	_apply_weather(current_weather)
	_last_clock_minute_emitted = floori(current_hour * 60.0)
	_last_weather_emitted = current_weather
	_last_weather_detail_emitted = current_weather_detail
	emit_signal("time_updated", current_hour, get_weather_label())
	if realtime_weather_enabled and not _manual_weather_override:
		fetch_real_indonesia_weather()

func _exit_tree() -> void:
	save_world_time()
	if SettingsManager.graphics_applied.is_connected(_on_graphics_applied):
		SettingsManager.graphics_applied.disconnect(_on_graphics_applied)
	if _weather_http != null and is_instance_valid(_weather_http):
		_weather_http.queue_free()
		_weather_http = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_world_time()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if realtime_clock_enabled and not _manual_time_override:
			_sync_realtime_clock()
			_update_lighting()
			emit_signal("time_updated", current_hour, get_weather_label())
		if realtime_weather_enabled and not _manual_weather_override:
			var age_sec := int(Time.get_unix_time_from_system()) - _weather_updated_unix
			if _weather_updated_unix <= 0 or age_sec >= int(WEATHER_REFRESH_INTERVAL_SEC):
				fetch_real_indonesia_weather()

func save_world_time() -> void:
	var cfg := ConfigFile.new()
	if not realtime_clock_enabled or _manual_time_override:
		cfg.set_value("world_clock", "hour", current_hour)
		cfg.set_value("world_clock", "day_index", current_day_index)
	cfg.set_value("world_clock", "weather", current_weather)
	cfg.set_value("world_clock", "weather_detail", current_weather_detail)
	cfg.set_value("world_clock", "weather_code", current_weather_code)
	cfg.set_value("world_clock", "temp_c", current_temperature_c)
	cfg.set_value("world_clock", "humidity_pct", current_humidity_pct)
	cfg.set_value("world_clock", "wind_kmh", current_wind_kmh)
	cfg.set_value("world_clock", "weather_updated_unix", _weather_updated_unix)
	cfg.set_value("world_clock", "has_live_weather", has_live_weather)
	cfg.set_value("world_clock", "weather_timer", _weather_timer)
	cfg.save(WORLD_TIME_SAVE_PATH)

func load_world_time() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(WORLD_TIME_SAVE_PATH) != OK:
		return
	if not realtime_clock_enabled:
		current_hour = clampf(float(cfg.get_value("world_clock", "hour", current_hour)), 0.0, 23.999)
		current_day_index = posmod(int(cfg.get_value("world_clock", "day_index", current_day_index)), DAY_NAMES.size())
	current_weather = clampi(int(cfg.get_value("world_clock", "weather", current_weather)), WeatherType.CLEAR, WeatherType.FOG)
	current_weather_detail = str(cfg.get_value("world_clock", "weather_detail", _default_weather_label(current_weather)))
	if current_weather_detail.strip_edges().is_empty():
		current_weather_detail = _default_weather_label(current_weather)
	current_weather_code = int(cfg.get_value("world_clock", "weather_code", -1))
	current_temperature_c = clampf(float(cfg.get_value("world_clock", "temp_c", 29.0)), 10.0, 48.0)
	current_humidity_pct = clampi(int(cfg.get_value("world_clock", "humidity_pct", 72)), 0, 100)
	current_wind_kmh = maxf(0.0, float(cfg.get_value("world_clock", "wind_kmh", 8.0)))
	_weather_updated_unix = int(cfg.get_value("world_clock", "weather_updated_unix", 0))
	has_live_weather = bool(cfg.get_value("world_clock", "has_live_weather", false))
	_weather_timer = clampf(float(cfg.get_value("world_clock", "weather_timer", _weather_timer)), 15.0, 240.0)

func set_ocean_material(ocean_mat: ShaderMaterial) -> void:
	_ocean_mat = ocean_mat
	_update_lighting()

func set_follow_target(follow: Node3D) -> void:
	_follow_target = follow

func _setup_weather_http() -> void:
	if _weather_http != null and is_instance_valid(_weather_http):
		return
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	_weather_http = HTTPRequest.new()
	_weather_http.name = "IndonesiaWeatherHTTP"
	_weather_http.use_threads = false
	_weather_http.timeout = 7.0
	_weather_http.max_redirects = 3
	add_child(_weather_http)
	_weather_http.request_completed.connect(_on_weather_http_completed)

func fetch_real_indonesia_weather() -> void:
	if not realtime_weather_enabled or _manual_weather_override:
		return
	if DisplayServer.get_name().to_lower().contains("headless"):
		return
	if _weather_http == null or not is_instance_valid(_weather_http):
		_setup_weather_http()
	if _weather_http == null or not _weather_http.is_inside_tree():
		return
	if _weather_in_flight:
		return
	_weather_in_flight = true
	_weather_refresh_timer = WEATHER_REFRESH_INTERVAL_SEC
	var err := _weather_http.request(OPEN_METEO_URL)
	if err != OK:
		_weather_in_flight = false
		_weather_refresh_timer = WEATHER_RETRY_INTERVAL_SEC

func _on_weather_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	_weather_in_flight = false
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300 or body.is_empty():
		_weather_refresh_timer = WEATHER_RETRY_INTERVAL_SEC
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		_weather_refresh_timer = WEATHER_RETRY_INTERVAL_SEC
		return
	var root: Dictionary = parsed as Dictionary
	var current_v: Variant = root.get("current", {})
	if not (current_v is Dictionary):
		_weather_refresh_timer = WEATHER_RETRY_INTERVAL_SEC
		return
	var cur: Dictionary = current_v as Dictionary
	if not cur.has("weather_code"):
		_weather_refresh_timer = WEATHER_RETRY_INTERVAL_SEC
		return
	var w_code: int = int(cur.get("weather_code", 0))
	var mapped: Dictionary = map_wmo_weather_code(w_code)
	var w_type: int = int(mapped.get("type", WeatherType.CLEAR))
	current_weather_code = w_code
	current_weather_detail = str(mapped.get("label", _default_weather_label(w_type)))
	if cur.has("temperature_2m"):
		current_temperature_c = clampf(float(cur.get("temperature_2m", current_temperature_c)), 10.0, 48.0)
	if cur.has("relative_humidity_2m"):
		current_humidity_pct = clampi(int(cur.get("relative_humidity_2m", current_humidity_pct)), 0, 100)
	if cur.has("wind_speed_10m"):
		current_wind_kmh = maxf(0.0, float(cur.get("wind_speed_10m", current_wind_kmh)))
	has_live_weather = true
	_weather_updated_unix = int(Time.get_unix_time_from_system())
	_weather_refresh_timer = WEATHER_REFRESH_INTERVAL_SEC
	if not _manual_weather_override:
		_apply_weather(w_type)
		_last_weather_emitted = current_weather
		_last_weather_detail_emitted = current_weather_detail
		emit_signal("time_updated", current_hour, get_weather_label())
	save_world_time()

static func map_wmo_weather_code(code: int) -> Dictionary:
	match code:
		0:
			return {"type": WeatherType.CLEAR, "label": "Cerah"}
		1:
			return {"type": WeatherType.CLEAR, "label": "Cerah Berawan"}
		2:
			return {"type": WeatherType.CLOUDY, "label": "Berawan"}
		3:
			return {"type": WeatherType.CLOUDY, "label": "Mendung"}
		45, 48:
			return {"type": WeatherType.FOG, "label": "Kabut"}
		51, 53, 55, 56, 57:
			return {"type": WeatherType.RAIN, "label": "Gerimis"}
		61, 63, 66, 80, 81:
			return {"type": WeatherType.RAIN, "label": "Hujan Tropis"}
		65, 67, 82:
			return {"type": WeatherType.RAIN, "label": "Hujan Lebat"}
		95, 96, 99:
			return {"type": WeatherType.STORM, "label": "Badai Petir"}
		_:
			if code >= 71 and code <= 77:
				return {"type": WeatherType.RAIN, "label": "Hujan Dingin"}
			return {"type": WeatherType.CLOUDY, "label": "Berawan"}

func get_indonesia_datetime() -> Dictionary:
	var unix_id: int = int(Time.get_unix_time_from_system()) + INDONESIA_TZ_OFFSET_SEC
	return Time.get_datetime_dict_from_unix_time(unix_id)

func _sync_realtime_clock() -> void:
	var dt := get_indonesia_datetime()
	current_date_dict = dt
	var hh := int(dt.get("hour", 12))
	var mm := int(dt.get("minute", 0))
	var ss := int(dt.get("second", 0))
	var wd := int(dt.get("weekday", 1))
	current_hour = clampf(float(hh) + (float(mm) / 60.0) + (float(ss) / 3600.0), 0.0, 23.9999)
	current_day_index = posmod(wd - 1, DAY_NAMES.size())

func set_realtime_mode(enabled: bool) -> void:
	realtime_clock_enabled = enabled
	realtime_weather_enabled = enabled
	_manual_time_override = false
	_manual_weather_override = false
	if enabled:
		_sync_realtime_clock()
		_update_lighting()
		emit_signal("time_updated", current_hour, get_weather_label())
		fetch_real_indonesia_weather()

func is_manual_override_active() -> bool:
	return _manual_time_override or _manual_weather_override

func is_live_weather_active() -> bool:
	return has_live_weather and not _manual_weather_override

func set_weather(w_type: int, manual_override: bool = false) -> void:
	if manual_override:
		_manual_weather_override = true
	var clamped := clampi(w_type, WeatherType.CLEAR, WeatherType.FOG)
	current_weather_detail = _default_weather_label(clamped)
	_apply_weather(clamped)
	_last_weather_emitted = current_weather
	_last_weather_detail_emitted = current_weather_detail
	emit_signal("time_updated", current_hour, get_weather_label())

func _apply_weather(w_type: int) -> void:
	current_weather = clampi(w_type, WeatherType.CLEAR, WeatherType.FOG)
	var is_wet := (current_weather == WeatherType.RAIN or current_weather == WeatherType.STORM)
	var puddle_str := 1.0 if current_weather == WeatherType.STORM else 0.78
	if _materials != null:
		_materials.set_rain_wetness(is_wet, puddle_str)
		_materials.set_storm_wind(1.85 if current_weather == WeatherType.STORM else (1.28 if current_weather == WeatherType.RAIN else 1.0))

	if _rain_particles != null:
		_rain_particles.emitting = is_wet
		_sync_rain_density()

	if _rain_process_mat != null:
		_rain_process_mat.direction = Vector3(0.24, -1.0, 0.10) if current_weather == WeatherType.STORM else Vector3(0.05, -1.0, 0.0)
		_rain_process_mat.initial_velocity_min = 30.0 if current_weather == WeatherType.STORM else 24.0
		_rain_process_mat.initial_velocity_max = 38.0 if current_weather == WeatherType.STORM else 30.0

	_update_lighting()

func set_time_hour(hour_val: float, manual_override: bool = false) -> void:
	if manual_override:
		_manual_time_override = true
	current_hour = fmod(hour_val, 24.0)
	if current_hour < 0.0:
		current_hour += 24.0
	_update_lighting()
	emit_signal("time_updated", current_hour, get_weather_label())

func get_day_name() -> String:
	if current_date_dict.has("weekday") and realtime_clock_enabled and not _manual_time_override:
		var wd := posmod(int(current_date_dict.get("weekday", 1)), WEEKDAY_NAMES_ID.size())
		return str(WEEKDAY_NAMES_ID[wd])
	return str(DAY_NAMES[posmod(current_day_index, DAY_NAMES.size())])

func get_day_short_name() -> String:
	var dt := current_date_dict if current_date_dict.has("weekday") else get_indonesia_datetime()
	var wd := posmod(int(dt.get("weekday", 1)), WEEKDAY_SHORT_ID.size())
	return str(WEEKDAY_SHORT_ID[wd])

func get_date_short_text() -> String:
	var dt := current_date_dict if current_date_dict.has("day") else get_indonesia_datetime()
	return "%02d/%02d/%04d" % [int(dt.get("day", 1)), int(dt.get("month", 1)), int(dt.get("year", 2027))]

func get_date_full_text() -> String:
	var dt := current_date_dict if current_date_dict.has("day") else get_indonesia_datetime()
	var wd := posmod(int(dt.get("weekday", 1)), WEEKDAY_NAMES_ID.size())
	var mo := clampi(int(dt.get("month", 1)), 1, 12)
	return "%s, %02d %s %04d" % [str(WEEKDAY_NAMES_ID[wd]), int(dt.get("day", 1)), str(MONTH_NAMES_ID[mo]), int(dt.get("year", 2027))]

func get_temperature_text() -> String:
	return "%d°C" % roundi(current_temperature_c)

func get_timezone_label() -> String:
	return INDONESIA_TZ_LABEL

func get_weather_summary_text() -> String:
	if has_live_weather and not _manual_weather_override:
		return "%s • %d°C" % [get_weather_label().to_upper(), roundi(current_temperature_c)]
	return get_weather_label().to_upper()

func _process(delta: float) -> void:
	if not (realtime_clock_enabled and not _manual_time_override):
		var prev_hour := current_hour
		current_hour += time_speed_hours_per_sec * delta
		if current_hour >= 24.0:
			current_hour = fmod(current_hour, 24.0)
			current_day_index = (current_day_index + 1) % DAY_NAMES.size()
		elif prev_hour > current_hour:
			current_day_index = (current_day_index + 1) % DAY_NAMES.size()

	if realtime_weather_enabled and not _manual_weather_override:
		_weather_refresh_timer -= delta
		if _weather_refresh_timer <= 0.0 and not _weather_in_flight:
			fetch_real_indonesia_weather()
	else:
		_weather_timer -= delta
		if _weather_timer <= 0.0:
			_weather_timer = randf_range(140.0, 240.0)
			if not _manual_weather_override:
				set_weather(randi() % 5, false)

	if current_weather == WeatherType.STORM:
		_lightning_timer -= delta
		if _lightning_timer <= 0.0:
			_lightning_timer = randf_range(4.2, 11.5)
			_lightning_flash = randf_range(1.1, 1.75)

	if _lightning_flash > 0.005:
		_lightning_flash = maxf(0.0, _lightning_flash - delta * 4.8)
		if _sky_shader_mat != null and absf(_lightning_flash - _last_lightning_pushed) > 0.02:
			_last_lightning_pushed = _lightning_flash
			_sky_shader_mat.set_shader_parameter("lightning_flash", _lightning_flash)
	elif _last_lightning_pushed > 0.0:
		_last_lightning_pushed = 0.0
		if _sky_shader_mat != null:
			_sky_shader_mat.set_shader_parameter("lightning_flash", 0.0)

	if _rain_particles != null and _rain_particles.is_inside_tree() and _follow_target != null and _rain_particles.emitting:
		var rp := _follow_target.global_position
		if rp.distance_squared_to(_last_rain_pos) > 0.25:
			_last_rain_pos = rp
			_rain_particles.global_position = rp + Vector3(0, 14.0, 0)

	_update_street_pool_lights()

	_save_timer += delta
	if _save_timer >= 60.0:
		_save_timer = 0.0
		save_world_time()

	_light_timer += delta
	if _light_timer >= 0.50:
		_light_timer = 0.0
		if realtime_clock_enabled and not _manual_time_override:
			_sync_realtime_clock()
		_update_lighting()
		var cur_min := floori(current_hour * 60.0)
		if cur_min != _last_clock_minute_emitted or current_weather != _last_weather_emitted or current_weather_detail != _last_weather_detail_emitted:
			_last_clock_minute_emitted = cur_min
			_last_weather_emitted = current_weather
			_last_weather_detail_emitted = current_weather_detail
			emit_signal("time_updated", current_hour, get_weather_label())

func _default_weather_label(w_type: int) -> String:
	match w_type:
		WeatherType.CLOUDY:
			return "Berawan"
		WeatherType.RAIN:
			return "Hujan Tropis"
		WeatherType.STORM:
			return "Badai Petir"
		WeatherType.FOG:
			return "Kabut"
		_:
			return "Cerah"

func get_weather_label() -> String:
	if not current_weather_detail.strip_edges().is_empty():
		return current_weather_detail
	return _default_weather_label(current_weather)

func get_time_stage_label() -> String:
	if current_hour >= 5.0 and current_hour < 7.0:
		return "Fajar"
	if current_hour >= 7.0 and current_hour < 11.0:
		return "Pagi"
	if current_hour >= 11.0 and current_hour < 15.5:
		return "Siang"
	if current_hour >= 15.5 and current_hour < 18.5:
		return "Sore"
	if current_hour >= 18.5 and current_hour < 20.0:
		return "Senja"
	return "Malam"

func _update_lighting() -> void:
	var sun_angle := ((current_hour - 6.0) / 24.0) * TAU
	var sun_elev := sin(sun_angle)
	var is_day := sun_elev > -0.04

	var night_factor := clampf((-sun_elev + 0.08) * 3.0, 0.0, 1.0)
	var golden_mix := clampf(1.0 - absf(sun_elev) * 2.4, 0.0, 1.0) * (1.0 - night_factor)
	var overcast_val := 0.0
	var storm_dark := 0.0
	match current_weather:
		WeatherType.CLOUDY:
			overcast_val = 0.54
		WeatherType.RAIN:
			overcast_val = 0.84
		WeatherType.STORM:
			overcast_val = 0.96
			storm_dark = 0.88
		WeatherType.FOG:
			overcast_val = 0.46

	if sun_light != null:
		if is_day:
			# Pastikan matahari selalu menyinari ke bawah dari atas cakrawala
			var day_pitch := -clampf(sun_elev * 1.18 + 0.14, 0.14, 1.32)
			var day_yaw := deg_to_rad(lerpf(-75.0, 65.0, clampf((current_hour - 6.0) / 12.0, 0.0, 1.0)))
			sun_light.rotation = Vector3(day_pitch, day_yaw, 0.0)

			var golden := clampf(1.0 - absf(sun_elev) * 2.1, 0.0, 1.0)
			var day_col := Color(1.0, 0.95, 0.88).lerp(Color(1.0, 0.60, 0.32), golden)
			if current_weather == WeatherType.RAIN or current_weather == WeatherType.STORM:
				day_col = day_col.lerp(Color(0.58, 0.68, 0.78), 0.60)
			elif current_weather == WeatherType.FOG:
				day_col = day_col.lerp(Color(0.84, 0.86, 0.88), 0.45)

			var base_energy := clampf(sun_elev * 1.95, 0.42, 1.75)
			match current_weather:
				WeatherType.CLOUDY:
					base_energy *= 0.72
				WeatherType.RAIN:
					base_energy *= 0.48
				WeatherType.STORM:
					base_energy *= 0.34
				WeatherType.FOG:
					base_energy *= 0.65

			if _lightning_flash > 0.05:
				day_col = day_col.lerp(Color(0.82, 0.90, 1.0), 0.75)
				base_energy += _lightning_flash * 1.35

			sun_light.light_color = day_col
			sun_light.light_energy = base_energy
		else:
			# Cahaya bulan SELALU mengarah turun dari langit (-38 derajat) agar jalan, mobil & pemain tetap terlihat jelas!
			sun_light.rotation = Vector3(deg_to_rad(-38.0), deg_to_rad(-28.0), 0.0)
			var moon_col := Color(0.64, 0.76, 0.98)
			var moon_energy := 0.58
			if current_weather == WeatherType.STORM or current_weather == WeatherType.RAIN:
				moon_energy = 0.44
			if _lightning_flash > 0.05:
				moon_col = Color(0.84, 0.92, 1.0)
				moon_energy += _lightning_flash * 1.45
			sun_light.light_color = moon_col
			sun_light.light_energy = moon_energy

	if bounce_light != null:
		bounce_light.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(145.0), 0.0)
		var bounce_day := Color(0.56, 0.74, 0.98).lerp(Color(0.76, 0.54, 0.44), golden_mix * 0.65)
		var bounce_col := bounce_day.lerp(Color(0.34, 0.48, 0.76), night_factor)
		if current_weather == WeatherType.RAIN or current_weather == WeatherType.STORM:
			bounce_col = bounce_col.lerp(Color(0.42, 0.50, 0.60), 0.48)
		bounce_light.light_color = bounce_col
		var bounce_energy := lerpf(0.34, 0.28, night_factor)
		if current_weather == WeatherType.STORM:
			bounce_energy *= 0.68
		elif current_weather == WeatherType.RAIN:
			bounce_energy *= 0.78
		bounce_light.light_energy = bounce_energy

	if _materials != null:
		var city_glow := maxf(night_factor, storm_dark * 0.42)
		if absf(city_glow - _last_city_glow) > 0.01:
			_last_city_glow = city_glow
			_materials.set_night_windows(city_glow * 0.72)

	if _sky_shader_mat != null:
		if absf(night_factor - _last_sky_night) > 0.008:
			_last_sky_night = night_factor
			_sky_shader_mat.set_shader_parameter("night_blend", night_factor)
		if absf(golden_mix - _last_sky_gold) > 0.008:
			_last_sky_gold = golden_mix
			_sky_shader_mat.set_shader_parameter("golden_blend", golden_mix)
		if absf(overcast_val - _last_sky_over) > 0.008:
			_last_sky_over = overcast_val
			_sky_shader_mat.set_shader_parameter("overcast_blend", overcast_val)
		if absf(storm_dark - _last_sky_storm) > 0.008:
			_last_sky_storm = storm_dark
			_sky_shader_mat.set_shader_parameter("storm_darkness", storm_dark)
		if absf(_lightning_flash - _last_lightning_pushed) > 0.015:
			_last_lightning_pushed = _lightning_flash
			_sky_shader_mat.set_shader_parameter("lightning_flash", _lightning_flash)
		var cov := 0.45
		if current_weather == WeatherType.CLOUDY:
			cov = 0.72
		elif current_weather == WeatherType.RAIN:
			cov = 0.84
		elif current_weather == WeatherType.STORM:
			cov = 0.94
		elif current_weather == WeatherType.FOG:
			cov = 0.56
		if absf(cov - _last_sky_cov) > 0.008:
			_last_sky_cov = cov
			_sky_shader_mat.set_shader_parameter("cloud_coverage", cov)

	var hor_fog := Color(0.58, 0.70, 0.82).lerp(Color(0.86, 0.56, 0.36), golden_mix).lerp(Color(0.11, 0.16, 0.27), night_factor)
	if _active_biome == "desert":
		hor_fog = hor_fog.lerp(Color(0.86, 0.72, 0.50), 0.36 * (1.0 - night_factor * 0.75))
	elif _active_biome == "forest":
		hor_fog = hor_fog.lerp(Color(0.46, 0.64, 0.54), 0.28 * (1.0 - night_factor * 0.7))
	elif _active_biome == "mountain":
		hor_fog = hor_fog.lerp(Color(0.68, 0.79, 0.90), 0.30 * (1.0 - night_factor * 0.7))
	if current_weather != WeatherType.CLEAR:
		var w_fog_col := Color(0.38, 0.44, 0.50) if current_weather != WeatherType.FOG else Color(0.68, 0.73, 0.78)
		if current_weather == WeatherType.STORM:
			w_fog_col = Color(0.24, 0.28, 0.34)
		hor_fog = hor_fog.lerp(w_fog_col.lerp(Color(0.11, 0.15, 0.22), night_factor), 0.65)

	if _env != null:
		_env.ambient_light_sky_contribution = lerpf(0.85, 0.45, night_factor)
		_env.ambient_light_color = Color(0.24, 0.32, 0.48)
		_env.ambient_light_energy = lerpf(0.62, 0.52, night_factor) * (0.85 if current_weather == WeatherType.STORM else 1.0)
		_env.fog_light_color = hor_fog
		var f_dens := 0.00042
		if SettingsManager.quality_preset <= GraphicsPresets.Quality.LOW:
			f_dens = 0.00145
		elif SettingsManager.quality_preset == GraphicsPresets.Quality.MEDIUM:
			f_dens = 0.00088
		match current_weather:
			WeatherType.CLOUDY:
				f_dens = maxf(f_dens, 0.00095)
			WeatherType.RAIN:
				f_dens = maxf(f_dens, 0.0022)
			WeatherType.STORM:
				f_dens = maxf(f_dens, 0.0036)
			WeatherType.FOG:
				f_dens = maxf(f_dens, 0.0054)
		_env.fog_density = f_dens

	if _ocean_mat != null and sun_light != null:
		var s_dir := -sun_light.global_transform.basis.z.normalized()
		if s_dir.y < 0.08:
			s_dir = Vector3(s_dir.x, 0.25, s_dir.z).normalized()
		_ocean_mat.set_shader_parameter("sun_dir", s_dir)
		_ocean_mat.set_shader_parameter("sky_tint", Vector3(hor_fog.r, hor_fog.g, hor_fog.b))

	for i in range(_street_pool_lights.size()):
		var sl := _street_pool_lights[i]
		if is_instance_valid(sl):
			sl.visible = night_factor > 0.05
			sl.light_energy = 1.85 * night_factor

func _create_street_pool_lights() -> void:
	# 2 Lampu PJU hangat ringan tanpa shadow agar jalan raya & karakter selalu terang alami saat malam
	var target_parent: Node = get_parent() if get_parent() is Node3D else self
	for i in range(2):
		var omni := OmniLight3D.new()
		omni.name = "CityNightPool_%d" % i
		omni.light_color = Color(1.0, 0.80, 0.52)
		omni.light_energy = 0.0
		omni.omni_range = 28.0
		omni.omni_attenuation = 1.2
		omni.shadow_enabled = false
		omni.visible = false
		target_parent.add_child.call_deferred(omni)
		_street_pool_lights.append(omni)

func _update_street_pool_lights() -> void:
	if _follow_target == null or not is_instance_valid(_follow_target) or _street_pool_lights.size() < 2:
		return
	var l0 := _street_pool_lights[0]
	var l1 := _street_pool_lights[1]
	if not is_instance_valid(l0) or not l0.visible:
		return
	var p := _follow_target.global_position
	if p.distance_squared_to(_last_pool_pos) < 0.25:
		return
	_last_pool_pos = p
	if l0.is_inside_tree():
		l0.global_position = Vector3(p.x - 4.0, p.y + 5.8, p.z - 6.0)
	if is_instance_valid(l1) and l1.is_inside_tree():
		l1.global_position = Vector3(p.x + 6.0, p.y + 5.8, p.z + 10.0)

func _create_rain_particles() -> void:
	_rain_particles = GPUParticles3D.new()
	_rain_particles.name = "TropicalRainParticles"
	_rain_particles.amount = 130
	_rain_particles.lifetime = 0.75
	_rain_particles.emitting = false
	_rain_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_rain_process_mat = ParticleProcessMaterial.new()
	_rain_process_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_rain_process_mat.emission_box_extents = Vector3(22, 1, 22)
	_rain_process_mat.direction = Vector3(0.05, -1, 0)
	_rain_process_mat.spread = 3.5
	_rain_process_mat.initial_velocity_min = 24.0
	_rain_process_mat.initial_velocity_max = 30.0
	_rain_process_mat.gravity = Vector3(0, -18, 0)
	_rain_particles.process_material = _rain_process_mat

	var drop := BoxMesh.new()
	drop.size = Vector3(0.028, 0.72, 0.028)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.albedo_color = Color(0.76, 0.86, 0.96, 0.45)
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = drop_mat
	_rain_particles.draw_pass_1 = drop

	var target_parent: Node = get_parent() if get_parent() is Node3D else self
	target_parent.add_child.call_deferred(_rain_particles)
	_sync_rain_density()

func _sync_rain_density() -> void:
	if _rain_particles == null:
		return
	var q := SettingsManager.quality_preset
	var base_amt := 60
	if q == GraphicsPresets.Quality.MEDIUM:
		base_amt = 130
	elif q == GraphicsPresets.Quality.HIGH:
		base_amt = 240
	elif q >= GraphicsPresets.Quality.ULTRA:
		base_amt = 360
	if current_weather == WeatherType.STORM:
		base_amt = int(float(base_amt) * 1.25)
	_rain_particles.amount = base_amt

func _on_graphics_applied(_q: int) -> void:
	_apply_settings_quality()
	_update_lighting()

func _apply_settings_quality() -> void:
	_sync_rain_density()
	if _env == null:
		return
	var q := SettingsManager.quality_preset
	var preset := GraphicsPresets.get_preset_data(q)
	if _sky_shader_mat != null:
		var sky_q := 0 if q <= GraphicsPresets.Quality.LOW else (1 if q == GraphicsPresets.Quality.MEDIUM else 2)
		_sky_shader_mat.set_shader_parameter("sky_quality", sky_q)
	_env.glow_enabled = bool(preset["glow_enabled"])
	_env.glow_intensity = 0.34 if q <= GraphicsPresets.Quality.MEDIUM else 0.42
	_env.glow_bloom = 0.13 if q <= GraphicsPresets.Quality.MEDIUM else 0.16
	_env.glow_hdr_threshold = 1.08 if q <= GraphicsPresets.Quality.MEDIUM else 1.02
	_env.fog_aerial_perspective = 0.0 if q <= GraphicsPresets.Quality.LOW else (0.14 if q == GraphicsPresets.Quality.MEDIUM else 0.32)
	_env.adjustment_enabled = (q >= GraphicsPresets.Quality.MEDIUM)
	if q == GraphicsPresets.Quality.MEDIUM:
		_env.adjustment_brightness = 1.01
		_env.adjustment_contrast = 1.08
		_env.adjustment_saturation = 1.08
	elif q >= GraphicsPresets.Quality.HIGH:
		_env.adjustment_brightness = 1.02
		_env.adjustment_contrast = 1.14
		_env.adjustment_saturation = 1.09
	if sun_light != null:
		sun_light.shadow_enabled = (q >= GraphicsPresets.Quality.MEDIUM)
		sun_light.directional_shadow_mode = SettingsManager.get_shadow_splits() as DirectionalLight3D.ShadowMode
		sun_light.directional_shadow_blend_splits = (q >= GraphicsPresets.Quality.HIGH)
		sun_light.directional_shadow_max_distance = SettingsManager.get_shadow_distance()
