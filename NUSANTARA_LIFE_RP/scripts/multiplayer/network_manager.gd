extends Node

## Pengelola Jaringan Client-Server Nyata menggunakan ENetMultiplayerPeer (Godot 4).
## Mendukung Host Server Lokal/Cloud, Join IP:Port, Sinkronisasi Pemain/Kendaraan, dan Chat RP.

signal connection_state_changed(is_online: bool, status_text: String)
signal peer_spawned(peer_id: int, profile_dict: Dictionary)
signal peer_removed(peer_id: int)
signal peer_transform_received(peer_id: int, pos: Vector3, rot_y: float, anim_name: String, in_vehicle: bool, veh_type: int)
signal chat_received(sender_name: String, message: String)
signal shared_document_received(doc_kind: String, doc_data: Dictionary, visibility: String, sender_name: String)
signal voice_packet_received(sender_id: int, mulaw_data: PackedByteArray, range_mode: int, sender_pos: Vector3)

const DEFAULT_PORT := 7777
const MAX_CLIENTS := 32

var peer: ENetMultiplayerPeer = null
var remote_players: Dictionary = {} # peer_id -> profile_dict
var status_message: String = "Offline (Mode Solo)"

func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func is_online() -> bool:
	return peer != null and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED

func host_server(port: int = DEFAULT_PORT) -> Dictionary:
	disconnect_session()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		peer = null
		status_message = "Gagal membuat server di port %d (kode %d)" % [port, err]
		emit_signal("connection_state_changed", false, status_message)
		return {"ok": false, "error": status_message}

	multiplayer.multiplayer_peer = peer
	status_message = "Server Aktif (Host Port %d)" % port
	emit_signal("connection_state_changed", true, status_message)
	return {"ok": true, "error": ""}

func join_server(host_ip: String, port: int = DEFAULT_PORT) -> Dictionary:
	var clean_ip := host_ip.strip_edges()
	if clean_ip.is_empty():
		return {"ok": false, "error": "Alamat IP server wajib diisi."}

	disconnect_session()
	peer = ENetMultiplayerPeer.new()
	var err := peer.create_client(clean_ip, port)
	if err != OK:
		peer = null
		status_message = "Gagal menghubungi %s:%d" % [clean_ip, port]
		emit_signal("connection_state_changed", false, status_message)
		return {"ok": false, "error": status_message}

	multiplayer.multiplayer_peer = peer
	status_message = "Menghubungkan ke %s:%d..." % [clean_ip, port]
	emit_signal("connection_state_changed", false, status_message)
	return {"ok": true, "error": ""}

func disconnect_session() -> void:
	for pid in remote_players.keys():
		emit_signal("peer_removed", int(pid))
	remote_players.clear()
	if peer != null:
		peer.close()
		peer = null
	multiplayer.multiplayer_peer = null
	status_message = "Offline (Mode Solo)"
	emit_signal("connection_state_changed", false, status_message)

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
	var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
	if not is_online():
		emit_signal("chat_received", my_name + " (Lokal)", clean)
		return
	if multiplayer.is_server():
		emit_signal("chat_received", my_name, clean)
		rpc_receive_chat.rpc(my_name, clean)
	else:
		rpc_send_chat.rpc_id(1, clean)

func _build_local_profile_dict() -> Dictionary:
	var p := GameManager.current_profile
	if p == null:
		return {"name": "Warga", "gender": "Pria", "skin": 1, "shirt": 0, "pants": 0, "hair": 0}
	return {
		"name": p.character_name,
		"gender": p.gender,
		"skin": p.skin_tone_index,
		"shirt": p.shirt_color_index,
		"pants": p.pants_color_index,
		"hair": p.hair_style_index,
		"is_police": RoleplayManager.is_police_officer(),
	}

func _on_connected_to_server() -> void:
	status_message = "Terhubung ke Server"
	emit_signal("connection_state_changed", true, status_message)
	rpc_register_player.rpc_id(1, _build_local_profile_dict())

func _on_connection_failed() -> void:
	disconnect_session()
	status_message = "Koneksi Server Gagal"
	emit_signal("connection_state_changed", false, status_message)

func _on_server_disconnected() -> void:
	disconnect_session()
	status_message = "Terputus dari Server"
	emit_signal("connection_state_changed", false, status_message)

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
	emit_signal("peer_removed", peer_id)
	if multiplayer.is_server():
		rpc_despawn_peer.rpc(peer_id)

@rpc("any_peer", "call_remote", "reliable")
func rpc_register_player(profile_dict: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	remote_players[sender_id] = profile_dict
	emit_signal("peer_spawned", sender_id, profile_dict)
	rpc_spawn_peer.rpc(sender_id, profile_dict)

@rpc("authority", "call_remote", "reliable")
func rpc_spawn_peer(peer_id: int, profile_dict: Dictionary) -> void:
	if peer_id == multiplayer.get_unique_id():
		return
	remote_players[peer_id] = profile_dict
	emit_signal("peer_spawned", peer_id, profile_dict)

@rpc("authority", "call_remote", "reliable")
func rpc_despawn_peer(peer_id: int) -> void:
	remote_players.erase(peer_id)
	emit_signal("peer_removed", peer_id)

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
	var my_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Warga"
	if not is_online():
		if visibility == "ALL" or RoleplayManager.is_police_officer():
			emit_signal("shared_document_received", doc_kind, doc_data, visibility, my_name + " (Lokal)")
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
		if remote_players.has(1):
			(remote_players[1] as Dictionary)["is_police"] = pol_flag
	else:
		rpc_sync_police_status.rpc_id(1, pol_flag)

@rpc("any_peer", "call_remote", "reliable")
func rpc_sync_police_status(is_pol: bool) -> void:
	if not multiplayer.is_server():
		return
	var sender_id := multiplayer.get_remote_sender_id()
	if remote_players.has(sender_id):
		var pd := remote_players[sender_id] as Dictionary
		pd["is_police"] = is_pol
		remote_players[sender_id] = pd
