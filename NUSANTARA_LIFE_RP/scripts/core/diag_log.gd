extends RefCounted

## Logger diagnostik ringan untuk Android APK & Desktop (Godot 4.3).
## - Menyimpan jejak transisi & error di memori (ring buffer maks 90 baris).
## - Meneruskan setiap pesan ke Output Godot / adb logcat.
## - Membaca tail user://logs/godot.log agar pesan error merah Godot bisa dibaca langsung di HP Android.

enum Level {
	INFO,
	WARN,
	ERROR,
}

const MAX_LINES := 90
const GODOT_LOG_PATH := "user://logs/godot.log"
const GODOT_LOG_DIR := "user://logs"

static var _lines: Array[Dictionary] = []
static var _max_level: int = Level.INFO

static func _record(level: int, tag: String, msg: String) -> void:
	var secs: float = float(Time.get_ticks_msec()) / 1000.0
	var lvl_txt := "INFO"
	if level == Level.WARN:
		lvl_txt = "WARN"
	elif level == Level.ERROR:
		lvl_txt = "ERROR"
	if level > _max_level:
		_max_level = level
	var formatted := "[%6.2fs][%s][%s] %s" % [secs, lvl_txt, tag, msg]
	_lines.append({"level": level, "text": formatted})
	while _lines.size() > MAX_LINES:
		_lines.remove_at(0)

	if level == Level.ERROR:
		push_error("[DiagLog][%s] %s" % [tag, msg])
	elif level == Level.WARN:
		push_warning("[DiagLog][%s] %s" % [tag, msg])
	else:
		print(formatted)

static func info(tag: String, msg: String) -> void:
	_record(Level.INFO, tag, msg)

static func warn(tag: String, msg: String) -> void:
	_record(Level.WARN, tag, msg)

static func error(tag: String, msg: String) -> void:
	_record(Level.ERROR, tag, msg)

static func clear() -> void:
	_lines.clear()
	_max_level = Level.INFO

static func get_max_level() -> int:
	return _max_level

static func get_line_count() -> int:
	return _lines.size()

static func get_lines_text() -> String:
	if _lines.is_empty():
		return "(Belum ada jejak transisi tercatat.)"
	var out: PackedStringArray = PackedStringArray()
	for entry: Dictionary in _lines:
		out.append(str(entry.get("text", "")))
	return "\n".join(out)

static func find_latest_godot_log_path() -> String:
	if FileAccess.file_exists(GODOT_LOG_PATH):
		return GODOT_LOG_PATH
	var abs_dir := ProjectSettings.globalize_path(GODOT_LOG_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return ""
	var d := DirAccess.open(GODOT_LOG_DIR)
	if d == null:
		return ""
	var best_name := ""
	d.list_dir_begin()
	var fn := d.get_next()
	while not fn.is_empty():
		if not d.current_is_dir() and fn.ends_with(".log"):
			if fn > best_name:
				best_name = fn
		fn = d.get_next()
	d.list_dir_end()
	if best_name.is_empty():
		return ""
	return GODOT_LOG_DIR.path_join(best_name)

static func read_godot_log_tail(max_lines: int = 85) -> String:
	var path := find_latest_godot_log_path()
	if path.is_empty():
		return "File user://logs/godot.log belum ditemukan.\nPastikan APK di-export ulang setelah file logging diaktifkan, atau buka tab Output di Godot Editor."
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return "Gagal membaca %s (kode %d)." % [path, FileAccess.get_open_error()]
	var raw := f.get_as_text()
	f.close()
	var all_lines: PackedStringArray = raw.split("\n", false)
	if all_lines.is_empty():
		return "(File %s masih kosong.)" % path
	var start_idx := maxi(0, all_lines.size() - max_lines)
	var slice: PackedStringArray = PackedStringArray()
	slice.append("Sumber: %s (%d baris total, menampilkan %d terakhir)" % [path, all_lines.size(), all_lines.size() - start_idx])
	slice.append("---")
	for i in range(start_idx, all_lines.size()):
		slice.append(all_lines[i])
	return "\n".join(slice)

static func godot_log_has_errors() -> bool:
	var path := find_latest_godot_log_path()
	if path.is_empty():
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var raw := f.get_as_text()
	f.close()
	return raw.contains("SCRIPT ERROR") or raw.contains("ERROR:") or raw.contains("Parse Error")

static func build_lobby_snapshot(
	gm: Node,
	nm: Node,
	um: Node,
	discovered_count: int = -1,
	entering_world: bool = false,
	world_path: String = "res://scenes/world/nusantara_world.tscn",
	loading_path: String = "res://scenes/boot/loading_screen.tscn"
) -> String:
	var rows: PackedStringArray = PackedStringArray()
	var ver_info := Engine.get_version_info()
	rows.append("Perangkat: %s | Godot %s | Patch disk: %s" % [
		OS.get_name(),
		str(ver_info.get("string", "?")),
		str(um.get("patch_loaded_from_disk")) if um != null else "?"
	])
	if um != null:
		rows.append("Versi App: v%s (Build %s)" % [str(um.get("current_version")), str(um.get("current_build"))])
	if nm != null:
		rows.append("Jaringan: online_ready=%s | inet=%s | phase=%s | attempt=%s | ping=%sms" % [
			str(nm.call("is_online_ready")),
			str(nm.get("is_internet_online")),
			str(nm.get("connection_phase")),
			str(nm.get("reconnect_attempt")),
			str(nm.get("last_ping_ms"))
		])
		rows.append("Status Net: %s" % str(nm.get("status_message")))
	if gm != null:
		var prof: PlayerProfile = gm.get("current_profile") as PlayerProfile
		var prof_desc := "null"
		if prof != null:
			prof_desc = "%s (user=%s, guest=%s)" % [prof.character_name, prof.username, str(prof.is_guest)]
		var slots_val: Variant = gm.get("character_slots")
		var slots_cnt := (slots_val as Array).size() if slots_val is Array else -1
		rows.append("Sesi: logged_in=%s | state=%s | entering=%s | slot_idx=%s | slots=%d | discovered=%d" % [
			str(gm.get("is_logged_in")),
			str(gm.get("current_state")),
			str(entering_world),
			str(gm.get("active_slot_index")),
			slots_cnt,
			discovered_count
		])
		rows.append("Profil Aktif: %s" % prof_desc)
		rows.append("Scene World: %s (ada=%s)" % [world_path, str(ResourceLoader.exists(world_path))])
		rows.append("Scene Loading: %s (ada=%s)" % [loading_path, str(ResourceLoader.exists(loading_path))])
	rows.append("File user://: slots=%s | profile=%s | accounts=%s | godot.log=%s" % [
		str(FileAccess.file_exists("user://character_slots.cfg")),
		str(FileAccess.file_exists("user://player_profile.cfg")),
		str(FileAccess.file_exists("user://local_accounts.cfg")),
		str(not find_latest_godot_log_path().is_empty())
	])
	return "\n".join(rows)
