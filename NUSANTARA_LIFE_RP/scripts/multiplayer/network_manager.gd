extends Node

## Pengelola Jaringan Online-Only & Auto-Reconnect Nusantara Life RP (Godot 4.3).
## - Wajib online: tidak mengizinkan bermain offline.
## - Saat masuk tanpa internet: auto-reconnect terus-menerus hingga terhubung.
## - Saat sinyal tiba-tiba hilang di dalam game: menahan gameplay dengan overlay reconnect
##   tanpa keluar dari game / tanpa menghapus posisi karakter, lalu otomatis lanjut saat sinyal kembali.
## - Juga mendukung ENetMultiplayerPeer Host/Client untuk sinkronisasi pemain/kendaraan, chat RP, & suara.

signal connection_state_changed(is_online: bool, status_text: String)
signal reconnect_state_changed(is_blocking: bool, title: String, subtitle: String, attempt: int, retry_sec: float, recovered: bool)
signal peer_spawned(peer_id: int, profile_dict: Dictionary)
signal peer_removed(peer_id: int)
signal peer_transform_received(peer_id: int, pos: Vector3, rot_y: float, anim_name: String, in_vehicle: bool, veh_type: int)
signal chat_received(sender_name: String, message: String)
signal shared_document_received(doc_kind: String, doc_data: Dictionary, visibility: String, sender_name: String)
signal voice_packet_received(sender_id: int, mulaw_data: PackedByteArray, range_mode: int, sender_pos: Vector3)
signal medical_distress_received(sender_id: int, sender_name: String, pos: Vector3, reason: String)
signal medical_revive_received(healer_name: String)
signal ping_updated(ping_ms: int, source: String)
signal online_players_changed

enum ConnectionPhase {
	CHECKING_INITIAL,
	ONLINE,
	RECONNECTING,
	RECOVERED,
}

const DEFAULT_PORT := 7777
const MAX_CLIENTS := 32
const MAX_PLAYERS := 128
const CONNECTION_OVERLAY_SCRIPT := "res://scripts/ui/connection_overlay.gd"

const PROBE_URLS: Array[String] = [
	"https://clients3.google.com/generate_204",
	"https://www.gstatic.com/generate_204",
	"https://connectivitycheck.gstatic.com/generate_204",
	"https://cp.cloudflare.com/generate_204",
	"http://connectivitycheck.gstatic.com/generate_204",
]
const PROBE_TIMEOUT_SEC := 3.8
const PROBE_WATCHDOG_SEC := 6.5
const HEARTBEAT_INTERVAL_SEC := 5.0
const CONFIRM_FAIL_DELAY_SEC := 1.0
const RETRY_BASE_DELAY_SEC := 2.0
const RETRY_MAX_DELAY_SEC := 3.5
const RECOVERED_FLASH_SEC := 1.05
const SERVER_PING_INTERVAL_SEC := 2.0

var peer: ENetMultiplayerPeer = null
var remote_players: Dictionary = {} # peer_id -> profile_dict
var status_message: String = "Menghubungkan ke server online..."

var is_internet_online: bool = false
var connection_phase: int = ConnectionPhase.CHECKING_INITIAL
var reconnect_attempt: int = 0
var next_retry_in: float = 0.0
var last_ping_ms: int = -1
var server_ping_ms: int = -1
var ping_source: String = "internet"
var offline_elapsed_sec: float = 0.0

var _is_headless: bool = false
var _probe_http: HTTPRequest = null
var _probe_in_flight: bool = false
var _probe_url_idx: int = 0
var _probe_start_msec: int = 0
var _probe_watchdog_timer: float = 0.0
var _heartbeat_timer: float = 0.0
var _confirm_fail_pending: bool = false
var _confirm_fail_timer: float = 0.0
var _recovered_timer: float = 0.0
var _was_ever_online: bool = false
var _overlay_ui: CanvasLayer = null

var _last_enet_host: String = ""
var _last_enet_port: int = DEFAULT_PORT
var _auto_reconnect_enet: bool = false
var _enet_disconnecting_intentionally: bool = false
var _enet_reconnect_pending: bool = false
var _enet_retry_timer: float = 0.0
var _last_ui_emit_sec: float = -1.0
var _server_ping_timer: float = 0.0
var _local_player_id: int = -1
var _peer_random_ids: Dictionary = {} # peer_id -> unique random player_id (100..999)
var _id_rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_is_headless = DisplayServer.get_name().contains("headless")

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

	if _is_headless:
		is_internet_online = true
		connection_phase = ConnectionPhase.ONLINE
		status_message = "Online (Dedicated Server)"
		return

	_id_rng.randomize()
	_local_player_id = _allocate_unique_player_id(1)
	_ensure_probe_http()
	_mount_connection_overlay()
	_start_internet_probe()

func is_online() -> bool:
	return peer != null and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func is_online_ready() -> bool:
	if _is_headless:
		return true
	return is_internet_online and not _enet_reconnect_pending

func is_blocking_reconnect() -> bool:
	if _is_headless:
		return false
	if connection_phase == ConnectionPhase.RECONNECTING:
		return true
	if _enet_reconnect_pending:
		return true
	if connection_phase == ConnectionPhase.CHECKING_INITIAL and not is_internet_online:
		# Di luar BOOT & LOADING (mis. sudah masuk lobi/dunia), blok penuh jika status masih cek awal
		if GameManager != null and GameManager.current_state != GameManager.GameState.BOOT and GameManager.current_state != GameManager.GameState.LOADING:
			return true
	return false

func get_connection_status_text() -> String:
	return status_message

func get_ping_ms() -> int:
	if is_online():
		if not multiplayer.is_server() and server_ping_ms > 0:
			return server_ping_ms
		if multiplayer.is_server():
			return last_ping_ms if last_ping_ms > 0 else 1
	return last_ping_ms

func get_ping_label_text() -> String:
	var p := get_ping_ms()
	if p <= 0:
		return "-- ms"
	return "%d ms" % p

func get_ping_color() -> Color:
	var p := get_ping_ms()
	if p <= 0:
		return Color(0.64, 0.70, 0.80, 1.0)
	if p <= 80:
		return Color(0.14, 0.86, 0.52, 1.0)
	if p <= 160:
		return Color(0.98, 0.72, 0.16, 1.0)
	return Color(0.96, 0.34, 0.34, 1.0)

func _emit_ping_updated() -> void:
	if is_online() and not multiplayer.is_server() and server_ping_ms > 0:
		ping_source = "server"
	elif is_online() and multiplayer.is_server():
		ping_source = "host"
	else:
		ping_source = "internet"
	emit_signal("ping_updated", get_ping_ms(), ping_source)

func _allocate_unique_player_id(peer_id: int) -> int:
	if _peer_random_ids.has(peer_id):
		return int(_peer_random_ids[peer_id])
	var used: Dictionary = {}
	for existing_pid_v: Variant in _peer_random_ids.keys():
		used[int(_peer_random_ids[existing_pid_v])] = true
	for r_pid_v: Variant in remote_players.keys():
		var r_dict: Dictionary = remote_players[r_pid_v] as Dictionary
		var existing_id := int(r_dict.get("player_id", -1))
		if existing_id >= 100:
			used[existing_id] = true
	if _local_player_id >= 100 and peer_id != (multiplayer.get_unique_id() if is_online() else 1):
		used[_local_player_id] = true
	var candidate := 100
	for _attempt: int in range(64):
		var pick := _id_rng.randi_range(100, 999)
		if not used.has(pick):
			candidate = pick
			_peer_random_ids[peer_id] = candidate
			return candidate
	# Fallback deterministik jika hampir penuh — tetap dijamin unik tanpa tabrakan
	for linear_id: int in range(100, 1000):
		if not used.has(linear_id):
			_peer_random_ids[peer_id] = linear_id
			return linear_id
	var overflow_id := 1000
	while used.has(overflow_id):
		overflow_id += 1
	_peer_random_ids[peer_id] = overflow_id
	return overflow_id

func get_local_player_id() -> int:
	if _local_player_id < 100:
		_id_rng.randomize()
		var my_pid := multiplayer.get_unique_id() if is_online() else 1
		_local_player_id = _allocate_unique_player_id(my_pid)
	return _local_player_id

func get_online_player_count() -> int:
	var count := 0 if _is_headless else 1
	var my_pid := multiplayer.get_unique_id() if is_online() else 1
	for pid_v: Variant in remote_players.keys():
		if not _is_headless and is_online() and int(pid_v) == my_pid:
			continue
		count += 1
	return count

func get_max_players() -> int:
	return MAX_PLAYERS

func _extract_display_id(peer_id: int, account_id: String = "") -> int:
	if _peer_random_ids.has(peer_id):
		return int(_peer_random_ids[peer_id])
	if remote_players.has(peer_id):
		var rd := remote_players[peer_id] as Dictionary
		var assigned := int(rd.get("player_id", -1))
		if assigned >= 100:
			return assigned
	if peer_id == (multiplayer.get_unique_id() if is_online() else 1):
		return get_local_player_id()
	if peer_id > 0:
		return peer_id
	if not account_id.is_empty():
		var digits := ""
		for i: int in range(account_id.length()):
			var ch := account_id.substr(i, 1)
			if ch >= "0" and ch <= "9":
				digits += ch
		if not digits.is_empty():
			return maxi(1, int(digits.right(4)))
	return get_local_player_id()

func get_online_players_list() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var my_pid: int = 1
	if is_online():
		my_pid = multiplayer.get_unique_id()
	var include_self: bool = not _is_headless
	if include_self:
		var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
		var my_acc := GameManager.current_profile.account_id if GameManager.current_profile != null else ""
		var self_id := _extract_display_id(my_pid if is_online() else 0, my_acc) if not is_online() else my_pid
		result.append({
			"peer_id": my_pid,
			"display_id": self_id,
			"account_id": my_acc,
			"name": my_name,
			"ping_ms": get_ping_ms(),
			"is_self": true,
			"is_police": RoleplayManager.is_police_officer(),
			"is_medical": RoleplayManager.is_medical_on_duty(),
		})
	for pid_v: Variant in remote_players.keys():
		var pid := int(pid_v)
		if include_self and is_online() and pid == my_pid:
			continue
		var pd: Dictionary = remote_players[pid_v] as Dictionary
		var p_acc := str(pd.get("account_id", ""))
		result.append({
			"peer_id": pid,
			"display_id": _extract_display_id(pid, p_acc),
			"account_id": p_acc,
			"name": str(pd.get("name", "Warga_%d" % pid)),
			"ping_ms": int(pd.get("ping_ms", -1)),
			"is_self": false,
			"is_police": bool(pd.get("is_police", false)),
			"is_medical": bool(pd.get("is_medical", false)),
		})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["display_id"]) < int(b["display_id"])
	)
	return result

func _send_server_ping() -> void:
	if not is_online() or multiplayer.is_server():
		return
	rpc_ping.rpc_id(1, Time.get_ticks_msec())

func retry_reconnect_now() -> void:
	if _is_headless:
		return
	next_retry_in = 0.0
	_confirm_fail_pending = false
	if _enet_reconnect_pending and not _last_enet_host.is_empty():
		_attempt_enet_reconnect()
	if _probe_in_flight and _probe_watchdog_timer >= 2.0 and _probe_http != null and is_instance_valid(_probe_http):
		_probe_http.cancel_request()
		_probe_in_flight = false
		_probe_watchdog_timer = 0.0
	if not _probe_in_flight:
		reconnect_attempt = maxi(1, reconnect_attempt + 1)
		_start_internet_probe()
	_emit_reconnect_ui(true)

func _ensure_probe_http() -> void:
	if _probe_http != null and is_instance_valid(_probe_http):
		return
	_probe_http = HTTPRequest.new()
	_probe_http.name = "OnlineHeartbeatHTTP"
	_probe_http.process_mode = Node.PROCESS_MODE_ALWAYS
	_probe_http.use_threads = false
	_probe_http.timeout = PROBE_TIMEOUT_SEC
	_probe_http.max_redirects = 2
	_probe_http.request_completed.connect(_on_probe_completed)
	add_child(_probe_http)

func ensure_ping_refresh() -> void:
	if _is_headless:
		return
	if is_online() and not multiplayer.is_server():
		_send_server_ping()
	elif not _probe_in_flight:
		_start_internet_probe()

func _mount_connection_overlay() -> void:
	if _overlay_ui != null and is_instance_valid(_overlay_ui):
		return
	if not ResourceLoader.exists(CONNECTION_OVERLAY_SCRIPT):
		return
	var scr: Script = load(CONNECTION_OVERLAY_SCRIPT) as Script
	if scr == null:
		return
	var inst: Node = scr.new()
	if inst is CanvasLayer:
		_overlay_ui = inst as CanvasLayer
		add_child(_overlay_ui)

func _start_internet_probe() -> void:
	if _is_headless or _probe_in_flight:
		return
	_ensure_probe_http()
	var url := PROBE_URLS[_probe_url_idx % PROBE_URLS.size()]
	_probe_url_idx = (_probe_url_idx + 1) % PROBE_URLS.size()
	var sep := "&" if url.contains("?") else "?"
	var final_url := "%s%st=%d" % [url, sep, Time.get_ticks_msec()]
	var headers := PackedStringArray([
		"Cache-Control: no-cache, no-store",
		"Pragma: no-cache",
	])
	_probe_in_flight = true
	_probe_watchdog_timer = 0.0
	_probe_start_msec = Time.get_ticks_msec()
	var err := _probe_http.request(final_url, headers, HTTPClient.METHOD_GET)
	if err != OK:
		_probe_in_flight = false
		_probe_watchdog_timer = 0.0
		_handle_probe_failure("request_err_%d" % err)

func _on_probe_completed(result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	_probe_in_flight = false
	_probe_watchdog_timer = 0.0
	var rtt := maxi(1, Time.get_ticks_msec() - _probe_start_msec)
	var ok := (result == HTTPRequest.RESULT_SUCCESS and response_code >= 200 and response_code < 400)
	if ok:
		last_ping_ms = rtt
		_emit_ping_updated()
		_handle_probe_success()
	else:
		_handle_probe_failure("http_%d_%d" % [result, response_code])

func _handle_probe_success() -> void:
	_confirm_fail_pending = false
	_confirm_fail_timer = 0.0
	var was_offline := (not is_internet_online) or (connection_phase == ConnectionPhase.RECONNECTING)
	is_internet_online = true
	offline_elapsed_sec = 0.0
	_heartbeat_timer = HEARTBEAT_INTERVAL_SEC

	if _enet_reconnect_pending:
		# Internet kembali, tapi sesi ENet masih menunggu reconnect selesai
		status_message = "Internet kembali — menyambungkan ulang ke room..."
		_enet_retry_timer = minf(_enet_retry_timer, 0.25)
		_emit_reconnect_ui(true)
		return

	if was_offline and _was_ever_online:
		reconnect_attempt = 0
		next_retry_in = 0.0
		connection_phase = ConnectionPhase.RECOVERED
		_recovered_timer = RECOVERED_FLASH_SEC
		status_message = "Terhubung Kembali (%d ms)" % last_ping_ms
		emit_signal("connection_state_changed", true, status_message)
		_emit_reconnect_ui(true)
	else:
		_was_ever_online = true
		reconnect_attempt = 0
		next_retry_in = 0.0
		connection_phase = ConnectionPhase.ONLINE
		status_message = ("Server MP Terhubung (%d ms)" % last_ping_ms) if is_online() else ("Internet Online (%d ms) • Server MP belum tersambung" % last_ping_ms)
		emit_signal("connection_state_changed", true, status_message)
		_emit_reconnect_ui(true)

func _handle_probe_failure(_reason: String) -> void:
	# Saat sebelumnya sudah online, lakukan 1 cek konfirmasi cepat (1.0 detik) agar tidak false-positive blip
	if is_internet_online and not _confirm_fail_pending and connection_phase == ConnectionPhase.ONLINE:
		_confirm_fail_pending = true
		_confirm_fail_timer = CONFIRM_FAIL_DELAY_SEC
		return

	_confirm_fail_pending = false
	var newly_dropped := is_internet_online or (connection_phase != ConnectionPhase.RECONNECTING)
	is_internet_online = false
	connection_phase = ConnectionPhase.RECONNECTING
	reconnect_attempt += 1
	next_retry_in = minf(RETRY_MAX_DELAY_SEC, RETRY_BASE_DELAY_SEC + float(mini(reconnect_attempt - 1, 3)) * 0.5)
	status_message = "Sinyal terputus — mencoba hubungkan ulang..."

	if newly_dropped:
		_save_safety_checkpoint()
		emit_signal("connection_state_changed", false, status_message)
	_emit_reconnect_ui(true)

func _save_safety_checkpoint() -> void:
	if GameManager == null:
		return
	var tree := get_tree()
	if tree == null or tree.current_scene == null:
		return
	var rt := tree.current_scene.find_child("WorldRuntime", true, false)
	if rt != null and rt.has_method("is_checkpoint_restored") and not bool(rt.call("is_checkpoint_restored")):
		return
	var p := tree.current_scene.find_child("PlayerCharacter", true, false) as PlayerController
	if p != null and is_instance_valid(p):
		var veh := p.get_current_vehicle()
		var save_pos: Vector3 = veh.global_position if (veh != null and is_instance_valid(veh)) else p.global_position
		var save_yaw: float = veh.global_rotation.y if (veh != null and is_instance_valid(veh)) else (p.visual_root.rotation.y if p.visual_root != null else 0.0)
		GameManager.save_checkpoint(save_pos, save_yaw, false)

func _process(delta: float) -> void:
	if _is_headless:
		return

	if is_online() and not multiplayer.is_server():
		_server_ping_timer -= delta
		if _server_ping_timer <= 0.0:
			_server_ping_timer = SERVER_PING_INTERVAL_SEC
			_send_server_ping()

	if _probe_in_flight:
		_probe_watchdog_timer += delta
		if _probe_watchdog_timer >= PROBE_WATCHDOG_SEC:
			_probe_watchdog_timer = 0.0
			_probe_in_flight = false
			if _probe_http != null and is_instance_valid(_probe_http):
				_probe_http.cancel_request()
			_handle_probe_failure("probe_watchdog_timeout")

	if connection_phase == ConnectionPhase.RECOVERED:
		_recovered_timer -= delta
		if _recovered_timer <= 0.0:
			connection_phase = ConnectionPhase.ONLINE
			_emit_reconnect_ui(true)
		return

	if _confirm_fail_pending:
		_confirm_fail_timer -= delta
		if _confirm_fail_timer <= 0.0 and not _probe_in_flight:
			_start_internet_probe()
		return

	if connection_phase == ConnectionPhase.ONLINE and not _enet_reconnect_pending:
		_heartbeat_timer -= delta
		if _heartbeat_timer <= 0.0 and not _probe_in_flight:
			_heartbeat_timer = HEARTBEAT_INTERVAL_SEC
			_start_internet_probe()
		return

	if connection_phase == ConnectionPhase.RECONNECTING or _enet_reconnect_pending:
		offline_elapsed_sec += delta
		if not _probe_in_flight and connection_phase == ConnectionPhase.RECONNECTING:
			next_retry_in = maxf(0.0, next_retry_in - delta)
			if next_retry_in <= 0.0:
				_start_internet_probe()
		if _enet_reconnect_pending and is_internet_online:
			_enet_retry_timer = maxf(0.0, _enet_retry_timer - delta)
			if _enet_retry_timer <= 0.0:
				_attempt_enet_reconnect()
		if absf(offline_elapsed_sec - _last_ui_emit_sec) >= 0.2:
			_last_ui_emit_sec = offline_elapsed_sec
			_emit_reconnect_ui(false)

func _emit_reconnect_ui(_force: bool) -> void:
	var in_world := (GameManager != null and GameManager.current_state == GameManager.GameState.IN_WORLD)
	var recovered := (connection_phase == ConnectionPhase.RECOVERED)
	var blocking := is_blocking_reconnect()

	var title := "MENGHUBUNGKAN KE SERVER"
	var sub := "Memeriksa koneksi internet online Nusantara Life RP..."
	if recovered:
		title = "TERHUBUNG KEMBALI!"
		sub = "Sinyal stabil (%d ms). Melanjutkan permainan Anda..." % maxi(1, last_ping_ms)
	elif _enet_reconnect_pending and is_internet_online:
		title = "MENYAMBUNGKAN ULANG KE ROOM"
		sub = "Sesi multiplayer terputus. Tetap di dalam game tanpa keluar — posisi karakter Anda aman."
	elif in_world and blocking:
		title = "SINYAL TERPUTUS"
		sub = "Tetap di dalam game. Menghubungkan ulang otomatis tanpa keluar & posisi karakter Anda aman."
	elif blocking:
		title = "KONEKSI INTERNET DIPERLUKAN"
		sub = "Tidak ada sinyal saat masuk. Auto-reconnect sedang berjalan — game ini khusus online."

	emit_signal("reconnect_state_changed", blocking or recovered, title, sub, reconnect_attempt, next_retry_in, recovered)

func _attempt_enet_reconnect() -> void:
	if _last_enet_host.is_empty():
		_enet_reconnect_pending = false
		return
	reconnect_attempt += 1
	_enet_retry_timer = minf(RETRY_MAX_DELAY_SEC, RETRY_BASE_DELAY_SEC + 0.5)
	_close_peer_only()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(_last_enet_host, _last_enet_port)
	if err != OK:
		peer = null
		status_message = "Menyambung ulang ke %s:%d gagal..." % [_last_enet_host, _last_enet_port]
		_emit_reconnect_ui(true)
		return
	multiplayer.multiplayer_peer = peer
	status_message = "Menyambung ulang ke %s:%d..." % [_last_enet_host, _last_enet_port]
	_emit_reconnect_ui(true)

func host_server(port: int = DEFAULT_PORT) -> Dictionary:
	disconnect_session(true)
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		peer = null
		status_message = "Gagal membuat server di port %d (kode %d)" % [port, err]
		emit_signal("connection_state_changed", is_online_ready(), status_message)
		return {"ok": false, "error": status_message}

	_auto_reconnect_enet = false
	_enet_reconnect_pending = false
	multiplayer.multiplayer_peer = peer
	status_message = "Server Aktif (Host Port %d)" % port
	emit_signal("connection_state_changed", true, status_message)
	return {"ok": true, "error": ""}

func join_server(host_ip: String, port: int = DEFAULT_PORT) -> Dictionary:
	var clean_ip := host_ip.strip_edges()
	if clean_ip.is_empty():
		return {"ok": false, "error": "Alamat IP server wajib diisi."}

	disconnect_session(true)
	_last_enet_host = clean_ip
	_last_enet_port = port
	_auto_reconnect_enet = true
	_enet_reconnect_pending = false

	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(clean_ip, port)
	if err != OK:
		peer = null
		status_message = "Gagal menghubungi %s:%d" % [clean_ip, port]
		emit_signal("connection_state_changed", is_online_ready(), status_message)
		return {"ok": false, "error": status_message}

	multiplayer.multiplayer_peer = peer
	status_message = "Menghubungkan ke %s:%d..." % [clean_ip, port]
	emit_signal("connection_state_changed", is_online_ready(), status_message)
	return {"ok": true, "error": ""}

func _close_peer_only() -> void:
	for pid in remote_players.keys():
		emit_signal("peer_removed", int(pid))
	remote_players.clear()
	server_ping_ms = -1
	_server_ping_timer = 0.0
	ping_source = "internet"
	if peer != null:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	_emit_ping_updated()

func disconnect_session(intentional: bool = true) -> void:
	if intentional:
		_enet_disconnecting_intentionally = true
		_auto_reconnect_enet = false
		_enet_reconnect_pending = false
		_last_enet_host = ""
	_close_peer_only()
	if is_internet_online:
		status_message = "Online (%d ms)" % maxi(1, last_ping_ms) if last_ping_ms > 0 else "Online"
	else:
		status_message = "Sinyal terputus — menghubungkan ulang..."
	emit_signal("connection_state_changed", is_online_ready(), status_message)
	if intentional:
		_enet_disconnecting_intentionally = false
		_emit_reconnect_ui(true)

func send_local_transform(pos: Vector3, rot_y: float, anim_name: String, in_vehicle: bool, veh_type: int = -1) -> void:
	if not is_online():
		return
	if multiplayer.is_server():
		rpc_broadcast_transform.rpc(1, pos, rot_y, anim_name, in_vehicle, veh_type)
	else:
		rpc_sync_transform.rpc_id(1, pos, rot_y, anim_name, in_vehicle, veh_type)

func send_chat_message(msg: String) -> void:
	var clean := msg.strip_edges()
	if clean.is_empty():
		return
	if not is_online_ready():
		retry_reconnect_now()
		return
	var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
	if not is_online():
		emit_signal("chat_received", my_name, clean)
		return
	if multiplayer.is_server():
		emit_signal("chat_received", my_name, clean)
		rpc_receive_chat.rpc(my_name, clean)
	else:
		rpc_send_chat.rpc_id(1, clean)

func _build_local_profile_dict() -> Dictionary:
	var p := GameManager.current_profile
	var cur_ping := get_ping_ms()
	if p == null:
		return {"name": "Warga", "account_id": "", "player_id": get_local_player_id(), "gender": "Pria", "skin": 1, "shirt": 0, "pants": 0, "hair": 0, "ping_ms": cur_ping}
	return {
		"name": p.character_name,
		"account_id": p.account_id,
		"player_id": get_local_player_id(),
		"gender": p.gender,
		"skin": p.skin_tone_index,
		"shirt": p.shirt_color_index,
		"pants": p.pants_color_index,
		"hair": p.hair_style_index,
		"is_police": RoleplayManager.is_police_officer(),
		"is_medical": RoleplayManager.is_medical_on_duty(),
		"ping_ms": cur_ping,
	}

func _on_connected_to_server() -> void:
	_enet_reconnect_pending = false
	reconnect_attempt = 0
	next_retry_in = 0.0
	status_message = "Terhubung ke Server (%s)" % _last_enet_host
	connection_phase = ConnectionPhase.RECOVERED if _was_ever_online else ConnectionPhase.ONLINE
	_was_ever_online = true
	if connection_phase == ConnectionPhase.RECOVERED:
		_recovered_timer = RECOVERED_FLASH_SEC
	emit_signal("connection_state_changed", true, status_message)
	_emit_reconnect_ui(true)
	_server_ping_timer = SERVER_PING_INTERVAL_SEC
	_send_server_ping()
	rpc_register_player.rpc_id(1, _build_local_profile_dict())

func _on_connection_failed() -> void:
	if _enet_disconnecting_intentionally:
		return
	_close_peer_only()
	if _auto_reconnect_enet and not _last_enet_host.is_empty():
		_enet_reconnect_pending = true
		_enet_retry_timer = RETRY_BASE_DELAY_SEC
		status_message = "Koneksi room gagal — mencoba ulang otomatis..."
		_save_safety_checkpoint()
		emit_signal("connection_state_changed", false, status_message)
		_emit_reconnect_ui(true)
	else:
		status_message = "Koneksi Server Gagal"
		emit_signal("connection_state_changed", is_online_ready(), status_message)

func _on_server_disconnected() -> void:
	if _enet_disconnecting_intentionally:
		return
	_close_peer_only()
	if _auto_reconnect_enet and not _last_enet_host.is_empty():
		_enet_reconnect_pending = true
		_enet_retry_timer = 1.2
		reconnect_attempt = 1
		status_message = "Terputus dari room — menyambung ulang tanpa keluar game..."
		_save_safety_checkpoint()
		emit_signal("connection_state_changed", false, status_message)
		_emit_reconnect_ui(true)
	else:
		status_message = "Terputus dari Server"
		emit_signal("connection_state_changed", is_online_ready(), status_message)

func _on_peer_connected(peer_id: int) -> void:
	if multiplayer.is_server():
		# Kirim data host ke klien baru jika host juga bermain
		if not DisplayServer.get_name().contains("headless"):
			rpc_spawn_peer.rpc_id(peer_id, 1, _build_local_profile_dict())
		# Kirim seluruh pemain lain ke klien baru
		for existing_id in remote_players.keys():
			rpc_spawn_peer.rpc_id(peer_id, int(existing_id), remote_players[existing_id])

func _on_peer_disconnected(peer_id: int) -> void:
	remote_players.erase(peer_id)
	_peer_random_ids.erase(peer_id)
	emit_signal("peer_removed", peer_id)
	emit_signal("online_players_changed")
	if multiplayer.is_server():
		rpc_despawn_peer.rpc(peer_id)

@rpc("any_peer", "call_remote", "reliable")
func rpc_register_player(profile_dict: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var assigned_id := _allocate_unique_player_id(sender_id)
	var clean_profile := profile_dict.duplicate()
	clean_profile["player_id"] = assigned_id
	remote_players[sender_id] = clean_profile
	rpc_assign_player_id.rpc_id(sender_id, assigned_id)
	emit_signal("peer_spawned", sender_id, clean_profile)
	emit_signal("online_players_changed")
	rpc_spawn_peer.rpc(sender_id, clean_profile)

@rpc("authority", "call_remote", "reliable")
func rpc_assign_player_id(assigned_id: int) -> void:
	_local_player_id = assigned_id
	if is_online():
		_peer_random_ids[multiplayer.get_unique_id()] = assigned_id
	emit_signal("online_players_changed")

@rpc("authority", "call_remote", "reliable")
func rpc_spawn_peer(peer_id: int, profile_dict: Dictionary) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	var pid_assigned := int(profile_dict.get("player_id", -1))
	if pid_assigned >= 100:
		_peer_random_ids[peer_id] = pid_assigned
	remote_players[peer_id] = profile_dict
	emit_signal("peer_spawned", peer_id, profile_dict)
	emit_signal("online_players_changed")

@rpc("authority", "call_remote", "reliable")
func rpc_despawn_peer(peer_id: int) -> void:
	remote_players.erase(peer_id)
	emit_signal("peer_removed", peer_id)
	emit_signal("online_players_changed")

@rpc("any_peer", "call_remote", "unreliable_ordered")
func rpc_sync_transform(pos: Vector3, rot_y: float, anim_name: String, in_vehicle: bool, veh_type: int = -1) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	emit_signal("peer_transform_received", sender_id, pos, rot_y, anim_name, in_vehicle, veh_type)
	rpc_broadcast_transform.rpc(sender_id, pos, rot_y, anim_name, in_vehicle, veh_type)

@rpc("authority", "call_remote", "unreliable_ordered")
func rpc_broadcast_transform(peer_id: int, pos: Vector3, rot_y: float, anim_name: String, in_vehicle: bool, veh_type: int = -1) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	emit_signal("peer_transform_received", peer_id, pos, rot_y, anim_name, in_vehicle, veh_type)

@rpc("any_peer", "call_remote", "reliable")
func rpc_send_chat(message: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var p_name := str(remote_players.get(sender_id, {}).get("name", "Pemain_%d" % sender_id))
	emit_signal("chat_received", p_name, message)
	rpc_receive_chat.rpc(p_name, message)

@rpc("authority", "call_remote", "reliable")
func rpc_receive_chat(sender_name: String, message: String) -> void:
	emit_signal("chat_received", sender_name, message)

func send_voice_packet(mulaw_data: PackedByteArray, range_mode: int, sender_pos: Vector3) -> void:
	if not is_online() or mulaw_data.is_empty():
		return
	if multiplayer.is_server():
		rpc_broadcast_voice.rpc(1, mulaw_data, range_mode, sender_pos)
	else:
		rpc_send_voice.rpc_id(1, mulaw_data, range_mode, sender_pos)

@rpc("any_peer", "call_remote", "unreliable_ordered")
func rpc_send_voice(mulaw_data: PackedByteArray, range_mode: int, sender_pos: Vector3) -> void:
	if not multiplayer.is_server() or mulaw_data.is_empty() or mulaw_data.size() > 1024:
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var safe_mode := clampi(range_mode, 0, 3)
	if not DisplayServer.get_name().contains("headless"):
		emit_signal("voice_packet_received", sender_id, mulaw_data, safe_mode, sender_pos)
	rpc_broadcast_voice.rpc(sender_id, mulaw_data, safe_mode, sender_pos)

@rpc("authority", "call_remote", "unreliable_ordered")
func rpc_broadcast_voice(sender_id: int, mulaw_data: PackedByteArray, range_mode: int, sender_pos: Vector3) -> void:
	if sender_id == multiplayer.get_unique_id() or mulaw_data.is_empty() or mulaw_data.size() > 1024:
		return
	emit_signal("voice_packet_received", sender_id, mulaw_data, clampi(range_mode, 0, 3), sender_pos)

func broadcast_document(doc_kind: String, doc_data: Dictionary, visibility: String) -> void:
	if not is_online_ready():
		retry_reconnect_now()
		return
	var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
	if not is_online():
		if visibility == "ALL" or RoleplayManager.is_police_officer():
			emit_signal("shared_document_received", doc_kind, doc_data, visibility, my_name)
		return
	if multiplayer.is_server():
		if visibility == "ALL":
			emit_signal("shared_document_received", doc_kind, doc_data, visibility, my_name)
			rpc_receive_document.rpc(doc_kind, doc_data, visibility, my_name)
		elif visibility == "POLICE_ONLY":
			if RoleplayManager.is_police_officer():
				emit_signal("shared_document_received", doc_kind, doc_data, visibility, my_name)
			for pid_v: Variant in remote_players.keys():
				var pid := int(pid_v)
				var pd: Dictionary = remote_players[pid_v] as Dictionary
				if bool(pd.get("is_police", false)):
					rpc_receive_document.rpc_id(pid, doc_kind, doc_data, visibility, my_name)
	else:
		rpc_share_document.rpc_id(1, doc_kind, doc_data, visibility)

@rpc("any_peer", "call_remote", "reliable")
func rpc_share_document(doc_kind: String, doc_data: Dictionary, visibility: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var p_name := str(remote_players.get(sender_id, {}).get("name", "Pemain_%d" % sender_id))
	var safe_vis := "ALL" if doc_kind == "ktp" else "POLICE_ONLY"
	if safe_vis == "ALL":
		emit_signal("shared_document_received", doc_kind, doc_data, safe_vis, p_name)
		rpc_receive_document.rpc(doc_kind, doc_data, safe_vis, p_name)
	else:
		if RoleplayManager.is_police_officer():
			emit_signal("shared_document_received", doc_kind, doc_data, safe_vis, p_name)
		for pid_v: Variant in remote_players.keys():
			var pid := int(pid_v)
			var pd: Dictionary = remote_players[pid_v] as Dictionary
			if bool(pd.get("is_police", false)):
				rpc_receive_document.rpc_id(pid, doc_kind, doc_data, safe_vis, p_name)

@rpc("authority", "call_remote", "reliable")
func rpc_receive_document(doc_kind: String, doc_data: Dictionary, visibility: String, sender_name: String) -> void:
	if visibility == "POLICE_ONLY" and not RoleplayManager.is_police_officer():
		return
	emit_signal("shared_document_received", doc_kind, doc_data, visibility, sender_name)

func sync_police_status() -> void:
	if not is_online():
		return
	var pol_flag := RoleplayManager.is_police_officer()
	if multiplayer.is_server():
		if remote_players.has(1) and remote_players[1] is Dictionary:
			var d1 := remote_players[1] as Dictionary
			d1["is_police"] = pol_flag
			remote_players[1] = d1
	else:
		rpc_sync_police_status.rpc_id(1, pol_flag)

@rpc("any_peer", "call_remote", "reliable")
func rpc_sync_police_status(is_pol: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if remote_players.has(sender_id) and remote_players[sender_id] is Dictionary:
		var pd := remote_players[sender_id] as Dictionary
		pd["is_police"] = is_pol
		remote_players[sender_id] = pd

func sync_medical_status() -> void:
	if not is_online():
		return
	var med_flag := RoleplayManager.is_medical_on_duty()
	if multiplayer.is_server():
		if remote_players.has(1) and remote_players[1] is Dictionary:
			var d1 := remote_players[1] as Dictionary
			d1["is_medical"] = med_flag
			remote_players[1] = d1
	else:
		rpc_sync_medical_status.rpc_id(1, med_flag)

@rpc("any_peer", "call_remote", "reliable")
func rpc_sync_medical_status(is_med: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if remote_players.has(sender_id) and remote_players[sender_id] is Dictionary:
		var pd := remote_players[sender_id] as Dictionary
		pd["is_medical"] = is_med
		remote_players[sender_id] = pd

func has_online_medical_on_duty() -> bool:
	return count_online_medical_on_duty() > 0

func count_online_medical_on_duty() -> int:
	if not is_online():
		return 0
	var my_id := multiplayer.get_unique_id()
	var cnt := 0
	for pid_v: Variant in remote_players.keys():
		if int(pid_v) == my_id:
			continue
		var pd: Dictionary = remote_players[pid_v] as Dictionary
		if bool(pd.get("is_medical", false)):
			cnt += 1
	return cnt

func send_medical_distress(pos: Vector3, reason: String = "Pingsan") -> int:
	var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
	var med_count := count_online_medical_on_duty()
	if not is_online():
		return 0
	if multiplayer.is_server():
		for pid_v: Variant in remote_players.keys():
			var pid := int(pid_v)
			var pd: Dictionary = remote_players[pid_v] as Dictionary
			if bool(pd.get("is_medical", false)):
				rpc_receive_medical_distress.rpc_id(pid, 1, my_name, pos, reason)
	else:
		rpc_send_medical_distress.rpc_id(1, pos, reason)
	return med_count

@rpc("any_peer", "call_remote", "reliable")
func rpc_send_medical_distress(pos: Vector3, reason: String) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var p_name := str(remote_players.get(sender_id, {}).get("name", "Pemain_%d" % sender_id))
	if RoleplayManager.is_medical_on_duty() and not _is_headless:
		emit_signal("medical_distress_received", sender_id, p_name, pos, reason)
	for pid_v: Variant in remote_players.keys():
		var pid := int(pid_v)
		if pid == sender_id:
			continue
		var pd: Dictionary = remote_players[pid_v] as Dictionary
		if bool(pd.get("is_medical", false)):
			rpc_receive_medical_distress.rpc_id(pid, sender_id, p_name, pos, reason)

@rpc("authority", "call_remote", "reliable")
func rpc_receive_medical_distress(sender_id: int, sender_name: String, pos: Vector3, reason: String) -> void:
	if not RoleplayManager.is_medical_on_duty():
		return
	emit_signal("medical_distress_received", sender_id, sender_name, pos, reason)

func send_medical_revive(target_peer_id: int) -> void:
	if not is_online() or not RoleplayManager.is_medical_on_duty():
		return
	var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Perawat"
	if multiplayer.is_server():
		rpc_receive_medical_revive.rpc_id(target_peer_id, my_name)
	else:
		rpc_send_medical_revive.rpc_id(1, target_peer_id)

@rpc("any_peer", "call_remote", "reliable")
func rpc_send_medical_revive(target_peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	var healer_pd: Dictionary = remote_players.get(sender_id, {}) as Dictionary
	if not bool(healer_pd.get("is_medical", false)):
		return
	var h_name := str(healer_pd.get("name", "Perawat"))
	if target_peer_id == 1 and not _is_headless:
		emit_signal("medical_revive_received", h_name)
	else:
		rpc_receive_medical_revive.rpc_id(target_peer_id, h_name)

@rpc("authority", "call_remote", "reliable")
func rpc_receive_medical_revive(healer_name: String) -> void:
	emit_signal("medical_revive_received", healer_name)

@rpc("any_peer", "call_remote", "unreliable")
func rpc_ping(client_msec: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if sender_id <= 1:
		return
	rpc_pong.rpc_id(sender_id, client_msec)

@rpc("authority", "call_remote", "unreliable")
func rpc_pong(client_msec: int) -> void:
	var rtt := maxi(1, Time.get_ticks_msec() - client_msec)
	server_ping_ms = rtt
	_emit_ping_updated()
	if is_online() and not multiplayer.is_server():
		rpc_report_ping.rpc_id(1, rtt)

@rpc("any_peer", "call_remote", "unreliable")
func rpc_report_ping(ping_ms: int) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if not remote_players.has(sender_id):
		return
	var safe_ping := clampi(ping_ms, 0, 9999)
	(remote_players[sender_id] as Dictionary)["ping_ms"] = safe_ping
	emit_signal("online_players_changed")
	var ping_map: Dictionary = {}
	if not _is_headless:
		ping_map[1] = maxi(1, get_ping_ms())
	for pid_v: Variant in remote_players.keys():
		ping_map[int(pid_v)] = int((remote_players[pid_v] as Dictionary).get("ping_ms", -1))
	rpc_sync_player_pings.rpc(ping_map)

@rpc("authority", "call_remote", "unreliable")
func rpc_sync_player_pings(ping_map: Dictionary) -> void:
	var my_pid := multiplayer.get_unique_id()
	for pid_v: Variant in ping_map.keys():
		var pid := int(pid_v)
		if pid == my_pid:
			continue
		if remote_players.has(pid):
			(remote_players[pid] as Dictionary)["ping_ms"] = int(ping_map[pid_v])
	emit_signal("online_players_changed")
