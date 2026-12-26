extends Node

## Pengelola Pembaruan Otomatis OTA (Over-The-Air) untuk Nusantara Life RP (Godot 4.3).
## - Memeriksa file version.json dari GitHub Releases (tag ota-latest) saat loading pertama.
## - Jika ada pembaruan lebih baru, mengunduh patch .pck sesuai platform (Android / Windows)
##   langsung ke user://updates/game_patch.pck dan memuatnya tanpa perlu uninstall/reinstall APK.
## - Jika sudah versi terbaru / offline / tidak ada update, langsung selesai agar pemain masuk ke lobi.

signal update_status_changed(text: String, progress_pct: float, show_bar: bool)
signal update_progress_changed(progress_pct: float, downloaded_bytes: int, total_bytes: int)
signal update_finished(did_update: bool, reason: String)

enum UpdateState {
	IDLE,
	CHECKING,
	DOWNLOADING,
	APPLYING,
	DONE,
}

const CONFIG_RES_PATH := "res://update_config.json"
const VERSION_RES_PATH := "res://version.json"
const UPDATE_DIR := "user://updates"
const PATCH_FILE_PATH := "user://updates/game_patch.pck"
const PATCH_TMP_PATH := "user://updates/game_patch.pck.tmp"
const USER_VERSION_PATH := "user://updates/version.json"

const CHECK_TIMEOUT_SEC := 6.5
const DOWNLOAD_STALL_TIMEOUT_SEC := 25.0
const MIN_PCK_SIZE_BYTES := 1024
const PCK_MAGIC := [0x47, 0x44, 0x50, 0x43] # "GDPC"

var current_build: int = 1
var current_version: String = "2.2.1"
var manifest_url: String = ""
var patch_loaded_from_disk: bool = false
var update_state: int = UpdateState.IDLE
var last_notes: String = ""

var _is_headless: bool = false
var _http: HTTPRequest = null
var _remote_manifest: Dictionary = {}
var _target_pck_url: String = ""
var _target_pck_size: int = 0
var _stall_timer: float = 0.0
var _last_downloaded_bytes: int = -1
var _progress_emit_timer: float = 0.0
var _finished_emitted: bool = false

func _ready() -> void:
	_is_headless = DisplayServer.get_name().contains("headless")
	_ensure_update_dir()
	_load_config()
	_load_and_apply_cached_patch()

func get_version_label() -> String:
	return "v%s (Build %d)" % [current_version, current_build]

func is_busy() -> bool:
	return update_state == UpdateState.CHECKING or update_state == UpdateState.DOWNLOADING or update_state == UpdateState.APPLYING

func check_and_update() -> void:
	if is_busy():
		return
	_finished_emitted = false

	if _is_headless:
		_finish_update(false, "headless")
		return

	if manifest_url.is_empty():
		emit_signal("update_status_changed", "Menyiapkan lobi...", 100.0, false)
		_finish_update(false, "no_manifest")
		return

	_ensure_http_node()
	_http.cancel_request()
	_http.download_file = ""
	_http.timeout = CHECK_TIMEOUT_SEC
	_http.max_redirects = 10

	var sep := "&" if manifest_url.contains("?") else "?"
	var url := "%s%st=%d" % [manifest_url, sep, int(Time.get_unix_time_from_system())]
	var headers := PackedStringArray([
		"Cache-Control: no-cache",
		"User-Agent: NusantaraLifeRP-Updater/1.0",
	])

	update_state = UpdateState.CHECKING
	emit_signal("update_status_changed", "Memeriksa pembaruan aplikasi...", 0.0, true)

	var err := _http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		emit_signal("update_status_changed", "Melewati cek update (offline).", 100.0, false)
		_finish_update(false, "request_error_%d" % err)

func _process(delta: float) -> void:
	if update_state != UpdateState.DOWNLOADING or _http == null:
		return

	var dl := _http.get_downloaded_bytes()
	var total := _http.get_body_size()
	if total <= 0 and _target_pck_size > 0:
		total = _target_pck_size

	if dl > _last_downloaded_bytes:
		_last_downloaded_bytes = dl
		_stall_timer = 0.0
	else:
		_stall_timer += delta
		if _stall_timer >= DOWNLOAD_STALL_TIMEOUT_SEC:
			_http.cancel_request()
			_cleanup_tmp_patch()
			emit_signal("update_status_changed", "Koneksi terputus saat mengunduh. Melanjutkan versi saat ini...", 100.0, false)
			_finish_update(false, "download_stall")
			return

	_progress_emit_timer += delta
	if _progress_emit_timer >= 0.08:
		_progress_emit_timer = 0.0
		var pct := 0.0
		var text := "Mengunduh pembaruan... %s" % format_bytes(dl)
		if total > 0:
			pct = clampf((float(dl) / float(total)) * 100.0, 0.0, 99.0)
			text = "Mengunduh pembaruan v%s... %s / %s" % [
				str(_remote_manifest.get("version", "?")),
				format_bytes(dl),
				format_bytes(total),
			]
		emit_signal("update_status_changed", text, pct, true)
		emit_signal("update_progress_changed", pct, dl, total)

func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if update_state == UpdateState.CHECKING:
		_handle_manifest_response(result, response_code, body)
	elif update_state == UpdateState.DOWNLOADING:
		_handle_patch_downloaded(result, response_code)

func _handle_manifest_response(result: int, response_code: int, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		emit_signal("update_status_changed", "Mode offline / tidak ada pembaruan.", 100.0, false)
		_finish_update(false, "http_%d_%d" % [result, response_code])
		return

	var text := body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_finish_update(false, "invalid_manifest")
		return

	_remote_manifest = parsed as Dictionary
	var remote_build := int(_remote_manifest.get("build", 0))
	var remote_ver := str(_remote_manifest.get("version", ""))
	last_notes = str(_remote_manifest.get("notes", ""))

	if remote_build <= current_build:
		emit_signal("update_status_changed", "Aplikasi sudah versi terbaru (%s)." % get_version_label(), 100.0, false)
		_finish_update(false, "up_to_date")
		return

	var is_android := (OS.get_name() == "Android")
	if is_android:
		_target_pck_url = str(_remote_manifest.get("android_pck_url", _remote_manifest.get("pck_url", ""))).strip_edges()
		_target_pck_size = int(_remote_manifest.get("android_pck_size", 0))
	else:
		_target_pck_url = str(_remote_manifest.get("windows_pck_url", _remote_manifest.get("pck_url", ""))).strip_edges()
		_target_pck_size = int(_remote_manifest.get("windows_pck_size", 0))

	if _target_pck_url.is_empty() or not (_target_pck_url.begins_with("https://") or _target_pck_url.begins_with("http://")):
		_finish_update(false, "no_patch_url")
		return

	_start_patch_download(remote_ver, remote_build)

func _start_patch_download(remote_ver: String, remote_build: int) -> void:
	_ensure_update_dir()
	_cleanup_tmp_patch()

	update_state = UpdateState.DOWNLOADING
	_stall_timer = 0.0
	_last_downloaded_bytes = 0
	_progress_emit_timer = 0.0

	_http.download_file = PATCH_TMP_PATH
	_http.timeout = 0.0
	_http.max_redirects = 10

	var sep := "&" if _target_pck_url.contains("?") else "?"
	var url := "%s%sb=%d" % [_target_pck_url, sep, remote_build]
	var headers := PackedStringArray([
		"Cache-Control: no-cache",
		"User-Agent: NusantaraLifeRP-Updater/1.0",
	])

	var status_msg := "Pembaruan v%s ditemukan! Mengunduh..." % remote_ver
	if not last_notes.is_empty():
		var short_note := last_notes.strip_edges()
		if short_note.length() > 64:
			short_note = short_note.substr(0, 61) + "..."
		status_msg = "Update v%s: %s" % [remote_ver, short_note]
	emit_signal("update_status_changed", status_msg, 0.0, true)

	var err := _http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_cleanup_tmp_patch()
		emit_signal("update_status_changed", "Gagal mengunduh update. Melanjutkan game...", 100.0, false)
		_finish_update(false, "dl_request_error_%d" % err)

func _handle_patch_downloaded(result: int, response_code: int) -> void:
	_http.download_file = ""
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_cleanup_tmp_patch()
		emit_signal("update_status_changed", "Unduhan gagal (HTTP %d). Melanjutkan versi saat ini..." % response_code, 100.0, false)
		_finish_update(false, "dl_http_%d_%d" % [result, response_code])
		return

	update_state = UpdateState.APPLYING
	emit_signal("update_status_changed", "Memverifikasi & memasang pembaruan...", 99.0, true)

	if not _is_valid_pck_file(PATCH_TMP_PATH, _target_pck_size):
		_cleanup_tmp_patch()
		emit_signal("update_status_changed", "File pembaruan tidak valid. Melanjutkan versi saat ini...", 100.0, false)
		_finish_update(false, "invalid_pck")
		return

	var abs_patch := ProjectSettings.globalize_path(PATCH_FILE_PATH)
	var abs_tmp := ProjectSettings.globalize_path(PATCH_TMP_PATH)
	if FileAccess.file_exists(PATCH_FILE_PATH):
		DirAccess.remove_absolute(abs_patch)
	var ren_err := DirAccess.rename_absolute(abs_tmp, abs_patch)
	if ren_err != OK:
		_cleanup_tmp_patch()
		emit_signal("update_status_changed", "Gagal menyimpan file pembaruan.", 100.0, false)
		_finish_update(false, "rename_err_%d" % ren_err)
		return

	var new_build := int(_remote_manifest.get("build", current_build))
	var new_version := str(_remote_manifest.get("version", current_version))
	var saved_meta := {
		"build": new_build,
		"version": new_version,
		"notes": last_notes,
		"updated_at": str(_remote_manifest.get("updated_at", "")),
	}
	var wf := FileAccess.open(USER_VERSION_PATH, FileAccess.WRITE)
	if wf != null:
		wf.store_string(JSON.stringify(saved_meta, "  "))
		wf.close()

	var ok_load := ProjectSettings.load_resource_pack(PATCH_FILE_PATH, true)
	if not ok_load:
		emit_signal("update_status_changed", "Gagal memuat paket pembaruan.", 100.0, false)
		_finish_update(false, "pack_load_failed")
		return

	current_build = new_build
	current_version = new_version
	patch_loaded_from_disk = true
	emit_signal("update_progress_changed", 100.0, _last_downloaded_bytes, _last_downloaded_bytes)
	emit_signal("update_status_changed", "Pembaruan v%s berhasil dipasang! Membuka lobi..." % current_version, 100.0, true)
	_finish_update(true, "updated")

func _finish_update(did_update: bool, reason: String) -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	update_state = UpdateState.DONE
	emit_signal("update_finished", did_update, reason)

func _load_config() -> void:
	manifest_url = ""
	var cfg_data := _read_json_file(CONFIG_RES_PATH)
	if not cfg_data.is_empty():
		var raw_url := str(cfg_data.get("manifest_url", "")).strip_edges()
		if raw_url.begins_with("https://") or raw_url.begins_with("http://"):
			manifest_url = raw_url

func _load_and_apply_cached_patch() -> void:
	var embedded := _read_json_file(VERSION_RES_PATH)
	var embedded_build := int(embedded.get("build", 1))
	var embedded_ver := str(embedded.get("version", "2.2.1"))
	current_build = embedded_build
	current_version = embedded_ver

	if _is_headless:
		return

	var user_meta := _read_json_file(USER_VERSION_PATH)
	var user_build := int(user_meta.get("build", 0))
	var user_ver := str(user_meta.get("version", ""))

	if FileAccess.file_exists(PATCH_FILE_PATH) and user_build > embedded_build:
		if _is_valid_pck_file(PATCH_FILE_PATH, 0):
			if ProjectSettings.load_resource_pack(PATCH_FILE_PATH, true):
				current_build = user_build
				if not user_ver.is_empty():
					current_version = user_ver
				patch_loaded_from_disk = true
				return
		_remove_cached_patch()
	elif user_build > 0 and embedded_build >= user_build:
		# APK/EXE baru sudah lebih tinggi dari cache patch lama -> bersihkan agar tidak menimpa build baru.
		_remove_cached_patch()

func _read_json_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt := f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		return parsed as Dictionary
	return {}

func _is_valid_pck_file(path: String, expected_size: int) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var sz := f.get_length()
	if sz < MIN_PCK_SIZE_BYTES:
		f.close()
		return false
	if expected_size > 0 and sz != expected_size:
		f.close()
		return false
	var magic := f.get_buffer(4)
	f.close()
	if magic.size() < 4:
		return false
	for i in range(4):
		if int(magic[i]) != int(PCK_MAGIC[i]):
			return false
	return true

func _ensure_update_dir() -> void:
	var abs_dir := ProjectSettings.globalize_path(UPDATE_DIR)
	if not DirAccess.dir_exists_absolute(abs_dir):
		DirAccess.make_dir_recursive_absolute(abs_dir)

func _ensure_http_node() -> void:
	if _http != null and is_instance_valid(_http):
		return
	_http = HTTPRequest.new()
	_http.name = "UpdateHTTPRequest"
	_http.use_threads = true
	_http.request_completed.connect(_on_http_completed)
	add_child(_http)

func _cleanup_tmp_patch() -> void:
	if FileAccess.file_exists(PATCH_TMP_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH_TMP_PATH))

func _remove_cached_patch() -> void:
	if FileAccess.file_exists(PATCH_FILE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PATCH_FILE_PATH))
	if FileAccess.file_exists(USER_VERSION_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(USER_VERSION_PATH))

func format_bytes(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	var kb := float(bytes) / 1024.0
	if kb < 1024.0:
		return "%.1f KB" % kb
	return "%.2f MB" % (kb / 1024.0)
