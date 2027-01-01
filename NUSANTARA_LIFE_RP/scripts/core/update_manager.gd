extends Node

## Pengelola Pembaruan Otomatis OTA (Over-The-Air) untuk Nusantara Life RP (Godot 4.3).
## - Memeriksa file version.json dari GitHub Releases (tag ota-latest) saat loading pertama.
## - Jika ada pembaruan lebih baru, mengunduh patch .pck sesuai platform (Android / Windows)
##   langsung ke user://updates/game_patch.pck dan memuatnya tanpa perlu uninstall/reinstall APK.
## - Jika sudah versi terbaru / offline / tidak ada update, langsung selesai agar pemain masuk ke lobi.

signal update_status_changed(text: String, progress_pct: float, show_bar: bool)
signal update_progress_changed(progress_pct: float, downloaded_bytes: int, total_bytes: int)
signal update_finished(did_update: bool, reason: String)
signal update_state_changed(state: int, is_background: bool)
signal background_download_started(remote_ver: String, total_bytes: int)
signal update_ready_to_restart(new_version: String, notes: String)
signal update_failed_bg(reason: String)

enum UpdateState {
	IDLE,
	CHECKING,
	DOWNLOADING,
	APPLYING,
	READY_TO_APPLY,
	DONE,
}

const CONFIG_RES_PATH := "res://update_config.json"
const VERSION_RES_PATH := "res://version.json"
const UPDATE_DIR := "user://updates"
const PATCH_FILE_PATH := "user://updates/game_patch.pck"
const PATCH_TMP_PATH := "user://updates/game_patch.pck.tmp"
const USER_VERSION_PATH := "user://updates/version.json"
const UPDATE_BADGE_SCRIPT := "res://scripts/ui/update_badge_hud.gd"

const CHECK_TIMEOUT_SEC := 6.5
const CHECK_WATCHDOG_SEC := 9.0
const DOWNLOAD_STALL_TIMEOUT_SEC := 25.0
const BACKGROUND_CHECK_INTERVAL_SEC := 90.0
const RETRY_DELAY_SEC := 45.0
const MIN_PCK_SIZE_BYTES := 1024
const PCK_MAGIC := [0x47, 0x44, 0x50, 0x43] # "GDPC"

var current_build: int = 1
var current_version: String = "2.2.1"
var remote_version: String = ""
var remote_build_found: int = 0
var manifest_url: String = ""
var patch_loaded_from_disk: bool = false
var update_state: int = UpdateState.IDLE
var last_notes: String = ""
var last_progress_pct: float = 0.0
var last_downloaded_bytes: int = 0
var last_total_bytes: int = 0
var download_speed_bps: float = 0.0

var _is_headless: bool = false
var _http: HTTPRequest = null
var _badge_hud: CanvasLayer = null
var _remote_manifest: Dictionary = {}
var _target_pck_url: String = ""
var _target_pck_size: int = 0
var _stall_timer: float = 0.0
var _last_downloaded_bytes: int = -1
var _progress_emit_timer: float = 0.0
var _speed_sample_bytes: int = 0
var _speed_sample_timer: float = 0.0
var _finished_emitted: bool = false
var _is_background_mode: bool = false
var _last_check_silent: bool = false
var _next_poll_timer: float = -1.0
var _pending_restart: bool = false
var _pending_patch_to_load: bool = false
var _check_watchdog_timer: float = 0.0

func _ready() -> void:
	_is_headless = DisplayServer.get_name().contains("headless")
	_ensure_update_dir()
	_load_config()
	_load_and_apply_cached_patch()
	if not _is_headless:
		_mount_badge_hud()

func get_version_label() -> String:
	return "v%s (Build %d)" % [current_version, current_build]

func is_busy() -> bool:
	return update_state == UpdateState.CHECKING or update_state == UpdateState.DOWNLOADING or update_state == UpdateState.APPLYING

func is_last_check_silent() -> bool:
	return _last_check_silent

func has_pending_restart() -> bool:
	return _pending_restart

func _set_state(new_state: int) -> void:
	update_state = new_state
	emit_signal("update_state_changed", update_state, _is_background_mode)

func _mount_badge_hud() -> void:
	if _badge_hud != null and is_instance_valid(_badge_hud):
		return
	if not ResourceLoader.exists(UPDATE_BADGE_SCRIPT):
		return
	var scr: Script = load(UPDATE_BADGE_SCRIPT) as Script
	if scr == null:
		return
	var inst: Node = scr.new()
	if inst is CanvasLayer:
		_badge_hud = inst as CanvasLayer
		add_child(_badge_hud)

func restart_to_apply() -> void:
	var tree := get_tree()
	if tree != null and tree.current_scene != null and GameManager != null:
		var rt := tree.current_scene.find_child("WorldRuntime", true, false)
		var can_save_pos := true
		if rt != null and rt.has_method("is_checkpoint_restored"):
			can_save_pos = bool(rt.call("is_checkpoint_restored"))
		var p := tree.current_scene.find_child("PlayerCharacter", true, false) as PlayerController
		if p != null and is_instance_valid(p):
			if can_save_pos and GameManager.has_method("save_checkpoint"):
				var veh := p.get_current_vehicle() if p.has_method("get_current_vehicle") else null
				var save_pos: Vector3 = veh.global_position if (veh != null and is_instance_valid(veh)) else p.global_position
				var save_yaw: float = veh.global_rotation.y if (veh != null and is_instance_valid(veh)) else (p.visual_root.rotation.y if p.visual_root != null else 0.0)
				GameManager.call("save_checkpoint", save_pos, save_yaw, true)
			elif GameManager.has_method("mark_pending_update_resume"):
				GameManager.call("mark_pending_update_resume")
	var loaded_patch_now := false
	if _pending_patch_to_load and FileAccess.file_exists(PATCH_FILE_PATH):
		if _is_valid_pck_file(PATCH_FILE_PATH, 0) and ProjectSettings.load_resource_pack(PATCH_FILE_PATH, true):
			var meta := _read_json_file(USER_VERSION_PATH)
			var m_build := int(meta.get("build", current_build))
			var m_ver := str(meta.get("version", current_version))
			if m_build > current_build:
				current_build = m_build
			if not m_ver.is_empty():
				current_version = m_ver
			patch_loaded_from_disk = true
			loaded_patch_now = true
		else:
			_remove_cached_patch()
	_pending_patch_to_load = false
	_pending_restart = false
	_finished_emitted = false
	_is_background_mode = false
	_last_check_silent = false
	_check_watchdog_timer = 0.0
	_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
	_set_state(UpdateState.IDLE)
	if loaded_patch_now:
		emit_signal("update_status_changed", "Patch terpasang! Tutup penuh & buka ulang aplikasi jika fitur inti belum berubah.", 100.0, false)
	if GameManager != null:
		GameManager.current_state = GameManager.GameState.BOOT
	if tree != null:
		tree.paused = false
		tree.change_scene_to_file("res://scenes/boot/boot_screen.tscn")

func check_and_update(silent_background: bool = false) -> void:
	if is_busy() or _pending_restart:
		return
	_finished_emitted = false
	_is_background_mode = silent_background
	_last_check_silent = silent_background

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

	_check_watchdog_timer = 0.0
	_set_state(UpdateState.CHECKING)
	if not silent_background:
		emit_signal("update_status_changed", "Memeriksa pembaruan aplikasi...", 0.0, true)

	var err := _http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		if not silent_background:
			emit_signal("update_status_changed", "Menunggu koneksi internet untuk cek update...", 0.0, false)
		_finish_update(false, "request_error_%d" % err)

func _process(delta: float) -> void:
	if _is_headless:
		return

	# Periodic background update polling while player stays in lobby / world
	if not is_busy() and not _pending_restart and not manifest_url.is_empty():
		if GameManager != null and (GameManager.current_state == GameManager.GameState.MAIN_MENU or GameManager.current_state == GameManager.GameState.IN_WORLD):
			if _next_poll_timer < 0.0:
				_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
			else:
				_next_poll_timer -= delta
				if _next_poll_timer <= 0.0:
					_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
					check_and_update(true)

	if update_state == UpdateState.CHECKING:
		_check_watchdog_timer += delta
		if _check_watchdog_timer >= CHECK_WATCHDOG_SEC:
			_check_watchdog_timer = 0.0
			if _http != null:
				_http.cancel_request()
			_next_poll_timer = RETRY_DELAY_SEC
			if not _is_background_mode:
				emit_signal("update_status_changed", "Pemeriksaan update melewati batas waktu. Melanjutkan...", 100.0, false)
			_finish_update(false, "check_timeout")
		return

	if update_state != UpdateState.DOWNLOADING or _http == null:
		return

	var dl := _http.get_downloaded_bytes()
	var total := _http.get_body_size()
	if total <= 0 and _target_pck_size > 0:
		total = _target_pck_size

	last_downloaded_bytes = dl
	last_total_bytes = total

	if dl > _last_downloaded_bytes:
		_last_downloaded_bytes = dl
		_stall_timer = 0.0
	else:
		_stall_timer += delta
		if _stall_timer >= DOWNLOAD_STALL_TIMEOUT_SEC:
			_http.cancel_request()
			_cleanup_tmp_patch()
			download_speed_bps = 0.0
			_next_poll_timer = RETRY_DELAY_SEC
			if _is_background_mode:
				emit_signal("update_failed_bg", "timeout")
			else:
				emit_signal("update_status_changed", "Koneksi terputus saat mengunduh. Melanjutkan versi saat ini...", 100.0, false)
			_finish_update(false, "download_stall")
			return

	_speed_sample_timer += delta
	if _speed_sample_timer >= 0.45:
		var inst_bps := float(maxi(0, dl - _speed_sample_bytes)) / maxf(0.001, _speed_sample_timer)
		download_speed_bps = lerpf(download_speed_bps, inst_bps, 0.45) if download_speed_bps > 0.0 else inst_bps
		_speed_sample_bytes = dl
		_speed_sample_timer = 0.0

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
		last_progress_pct = pct
		emit_signal("update_status_changed", text, pct, true)
		emit_signal("update_progress_changed", pct, dl, total)

func _on_http_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if update_state == UpdateState.CHECKING:
		_handle_manifest_response(result, response_code, body)
	elif update_state == UpdateState.DOWNLOADING:
		_handle_patch_downloaded(result, response_code)

func _handle_manifest_response(result: int, response_code: int, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if not _is_background_mode:
			emit_signal("update_status_changed", "Tidak ada pembaruan baru / menunggu server...", 100.0, false)
		_next_poll_timer = RETRY_DELAY_SEC
		_finish_update(false, "http_%d_%d" % [result, response_code])
		return

	var text := body.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
		_finish_update(false, "invalid_manifest")
		return

	_remote_manifest = parsed as Dictionary
	var remote_build := int(_remote_manifest.get("build", 0))
	var remote_ver := str(_remote_manifest.get("version", ""))
	remote_build_found = remote_build
	remote_version = remote_ver
	last_notes = str(_remote_manifest.get("notes", ""))

	if remote_build <= current_build:
		if not _is_background_mode:
			emit_signal("update_status_changed", "Aplikasi sudah versi terbaru (%s)." % get_version_label(), 100.0, false)
		_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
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
		_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
		_finish_update(false, "no_patch_url")
		return

	_start_patch_download(remote_ver, remote_build)

func _start_patch_download(remote_ver: String, remote_build: int) -> void:
	_ensure_update_dir()
	_cleanup_tmp_patch()

	# Always download in the background so players can keep playing uninterrupted.
	_is_background_mode = true
	_stall_timer = 0.0
	_last_downloaded_bytes = 0
	last_downloaded_bytes = 0
	last_total_bytes = _target_pck_size
	last_progress_pct = 0.0
	download_speed_bps = 0.0
	_speed_sample_bytes = 0
	_speed_sample_timer = 0.0
	_progress_emit_timer = 0.0
	_set_state(UpdateState.DOWNLOADING)

	_http.download_file = PATCH_TMP_PATH
	_http.timeout = 0.0
	_http.max_redirects = 10

	var sep := "&" if _target_pck_url.contains("?") else "?"
	var url := "%s%sb=%d" % [_target_pck_url, sep, remote_build]
	var headers := PackedStringArray([
		"Cache-Control: no-cache",
		"User-Agent: NusantaraLifeRP-Updater/1.0",
	])

	var status_msg := "Update v%s ditemukan! Mengunduh di latar belakang..." % remote_ver
	if not last_notes.is_empty():
		var short_note := last_notes.strip_edges()
		if short_note.length() > 64:
			short_note = short_note.substr(0, 61) + "..."
		status_msg = "Update v%s: %s" % [remote_ver, short_note]
	emit_signal("update_status_changed", status_msg, 0.0, true)
	emit_signal("background_download_started", remote_ver, _target_pck_size)

	var err := _http.request(url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_cleanup_tmp_patch()
		_next_poll_timer = RETRY_DELAY_SEC
		emit_signal("update_failed_bg", "req_%d" % err)
		emit_signal("update_status_changed", "Gagal mengunduh update. Melanjutkan game...", 100.0, false)
		_finish_update(false, "dl_request_error_%d" % err)

func _handle_patch_downloaded(result: int, response_code: int) -> void:
	_http.download_file = ""
	download_speed_bps = 0.0
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_cleanup_tmp_patch()
		_next_poll_timer = RETRY_DELAY_SEC
		emit_signal("update_failed_bg", "http_%d" % response_code)
		emit_signal("update_status_changed", "Unduhan gagal (HTTP %d). Melanjutkan versi saat ini..." % response_code, 100.0, false)
		_finish_update(false, "dl_http_%d_%d" % [result, response_code])
		return

	_set_state(UpdateState.APPLYING)
	last_progress_pct = 99.0
	emit_signal("update_status_changed", "Memverifikasi & memasang pembaruan...", 99.0, true)

	if not _is_valid_pck_file(PATCH_TMP_PATH, _target_pck_size):
		_cleanup_tmp_patch()
		_next_poll_timer = RETRY_DELAY_SEC
		emit_signal("update_failed_bg", "invalid_pck")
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
		_next_poll_timer = RETRY_DELAY_SEC
		emit_signal("update_failed_bg", "save_%d" % ren_err)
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

	# If player is already inside lobby / gameplay, DO NOT hot-overwrite active PCK resources mid-scene.
	# Defer load_resource_pack until restart_to_apply() (or next cold boot) to prevent stale/corrupt scenes.
	if GameManager != null and GameManager.current_state != GameManager.GameState.BOOT:
		_pending_patch_to_load = true
		_pending_restart = true
		last_progress_pct = 100.0
		emit_signal("update_progress_changed", 100.0, last_downloaded_bytes, maxi(last_downloaded_bytes, last_total_bytes))
		_set_state(UpdateState.READY_TO_APPLY)
		emit_signal("update_ready_to_restart", new_version, last_notes)
		if not _finished_emitted:
			_finished_emitted = true
			emit_signal("update_finished", true, "updated_ready")
		return

	var ok_load := ProjectSettings.load_resource_pack(PATCH_FILE_PATH, true)
	if not ok_load:
		_remove_cached_patch()
		_next_poll_timer = RETRY_DELAY_SEC
		emit_signal("update_failed_bg", "pack_load")
		emit_signal("update_status_changed", "Gagal memuat paket pembaruan.", 100.0, false)
		_finish_update(false, "pack_load_failed")
		return

	current_build = new_build
	current_version = new_version
	patch_loaded_from_disk = true
	_pending_patch_to_load = false
	last_progress_pct = 100.0
	emit_signal("update_progress_changed", 100.0, last_downloaded_bytes, maxi(last_downloaded_bytes, last_total_bytes))
	emit_signal("update_status_changed", "Pembaruan v%s berhasil dipasang! Membuka lobi..." % current_version, 100.0, true)
	_finish_update(true, "updated")

func _finish_update(did_update: bool, reason: String) -> void:
	if _finished_emitted:
		return
	_finished_emitted = true
	if _next_poll_timer < 0.0:
		_next_poll_timer = BACKGROUND_CHECK_INTERVAL_SEC
	_set_state(UpdateState.DONE)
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
