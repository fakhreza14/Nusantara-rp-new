extends Node

## Pengelola Voice Chat Proximity & Radio untuk Nusantara Life RP (Godot 4.3).
## - Menangkap suara mikrofon asli via AudioStreamMicrophone + AudioEffectCapture (bus mute agar bebas echo).
## - Mengompres audio ke G.711 mu-law 8-bit @ 16 kHz mono (~16 KB/detik, aman untuk ENet mobile/Android).
## - Mendukung mode jarak suara: Normal (22 m), Bisik (6 m), Teriak (50 m), dan Radio (Global).
## - Memutar suara pemain lain secara 3D spatial mengikuti posisi karakter mereka di dunia.

signal mic_state_changed(is_enabled: bool, is_speaking: bool)
signal talk_channel_changed(channel: int, is_enabled: bool, is_speaking: bool)
signal mic_level_changed(level: float)
signal voice_range_changed(range_mode: int, label: String)
signal peer_speaking_changed(peer_id: int, is_speaking: bool)
signal voice_feedback(message: String)

enum RangeMode {
	NORMAL = 0,
	WHISPER = 1,
	SHOUT = 2,
	RADIO = 3,
}

enum TalkChannel {
	NONE = 0,
	MIC = 1,
	RADIO = 2,
}

const RECORD_BUS_NAME := "VoiceRecord"
const VOICE_SAMPLE_RATE := 16000
const CHUNK_SAMPLES := 640 # 40 ms @ 16 kHz
const NOISE_GATE_RMS := 0.012
const SPEAK_HOLD_SEC := 0.28
const PEER_TIMEOUT_SEC := 0.38
const MAX_PACKET_BYTES := 1024

const RANGE_NAMES: Array[String] = ["NORMAL", "BISIK", "TERIAK", "RADIO"]
const RANGE_DISTANCES: Array[float] = [22.0, 6.0, 50.0, 0.0] # 0.0 = global radio

var mic_enabled: bool = false
var is_speaking: bool = false
var mic_level: float = 0.0
var range_mode: int = RangeMode.NORMAL
var active_channel: int = TalkChannel.NONE
var voice_volume: float = 1.0

var _mic_held: bool = false
var _radio_held: bool = false
var _is_headless: bool = false
var _capture_ready: bool = false
var _record_bus_idx: int = -1
var _capture_effect: AudioEffectCapture = null
var _mic_player: AudioStreamPlayer = null
var _waiting_android_perm: bool = false
var _perm_wait_timer: float = 0.0

var _resample_acc: float = 0.0
var _pending_mulaw: PackedByteArray = PackedByteArray()
var _speak_hold_timer: float = 0.0
var _last_reported_speaking: bool = false
var _level_emit_timer: float = 0.0

var _local_player_ref: Node3D = null
var _remote_lookup_owner: Node = null
var _peer_streams: Dictionary = {} # peer_id -> {player3d, player_radio, pb3d, pb_radio, timer, speaking, parent_node}

func _ready() -> void:
	_is_headless = DisplayServer.get_name().contains("headless")
	if _is_headless:
		return
	if not NetworkManager.voice_packet_received.is_connected(_on_voice_packet_received):
		NetworkManager.voice_packet_received.connect(_on_voice_packet_received)
	if not NetworkManager.peer_removed.is_connected(_on_peer_removed):
		NetworkManager.peer_removed.connect(_on_peer_removed)

func _exit_tree() -> void:
	if NetworkManager.voice_packet_received.is_connected(_on_voice_packet_received):
		NetworkManager.voice_packet_received.disconnect(_on_voice_packet_received)
	if NetworkManager.peer_removed.is_connected(_on_peer_removed):
		NetworkManager.peer_removed.disconnect(_on_peer_removed)
	set_mic_enabled(false)
	_cleanup_all_peer_streams()

func register_world_context(local_player: Node3D, runtime_owner: Node) -> void:
	_local_player_ref = local_player
	_remote_lookup_owner = runtime_owner

func clear_world_context() -> void:
	_local_player_ref = null
	_remote_lookup_owner = null
	_cleanup_all_peer_streams()

func get_range_label(mode: int = -1) -> String:
	var m := range_mode if mode < 0 else clampi(mode, 0, RANGE_NAMES.size() - 1)
	return RANGE_NAMES[m]

func get_range_distance(mode: int = -1) -> float:
	var m := range_mode if mode < 0 else clampi(mode, 0, RANGE_DISTANCES.size() - 1)
	return RANGE_DISTANCES[m]

func has_radio() -> bool:
	return InventoryManager != null and InventoryManager.get_item_qty("radio") > 0

func cycle_range_mode() -> int:
	# Jarak bicara khusus untuk mic proximity (NORMAL / BISIK / TERIAK); Radio terpisah lewat item HT
	var next_mode := (range_mode + 1) % 3
	set_range_mode(next_mode)
	return range_mode

func set_range_mode(mode: int) -> void:
	range_mode = clampi(mode, 0, 2)
	var lbl := get_range_label(range_mode)
	var dist := get_range_distance(range_mode)
	emit_signal("voice_range_changed", range_mode, lbl)
	emit_signal("voice_feedback", "Jarak Bicara: %s (%dm)" % [lbl, int(dist)])

func set_voice_volume(linear_val: float) -> void:
	voice_volume = clampf(linear_val, 0.0, 1.5)

func toggle_mic() -> bool:
	set_mic_held(not _mic_held)
	return mic_enabled

func set_mic_held(held: bool) -> void:
	_mic_held = held
	_apply_talk_channels()

func set_radio_held(held: bool) -> void:
	if held and not has_radio():
		_radio_held = false
		_apply_talk_channels()
		emit_signal("voice_feedback", "Beli Radio Komunikasi (HT) di Toko Market dulu!")
		return
	_radio_held = held
	_apply_talk_channels()

func set_mic_enabled(enabled: bool) -> void:
	if not enabled:
		_mic_held = false
		_radio_held = false
		_apply_talk_channels()
	else:
		_mic_held = true
		_apply_talk_channels()

func _apply_talk_channels() -> void:
	if _is_headless:
		return
	if _radio_held and not has_radio():
		_radio_held = false
	var desired_channel := TalkChannel.NONE
	if _radio_held:
		desired_channel = TalkChannel.RADIO
	elif _mic_held:
		desired_channel = TalkChannel.MIC

	var want_enable := (desired_channel != TalkChannel.NONE)
	if not want_enable:
		active_channel = TalkChannel.NONE
		mic_enabled = false
		_waiting_android_perm = false
		_perm_wait_timer = 0.0
		is_speaking = false
		mic_level = 0.0
		_speak_hold_timer = 0.0
		_pending_mulaw.clear()
		if _mic_player != null and _mic_player.playing:
			_mic_player.stop()
		if _capture_effect != null:
			_capture_effect.clear_buffer()
		_last_reported_speaking = false
		emit_signal("mic_state_changed", false, false)
		emit_signal("talk_channel_changed", active_channel, false, false)
		emit_signal("mic_level_changed", 0.0)
		return

	if not _has_record_permission():
		_waiting_android_perm = true
		_perm_wait_timer = 12.0
		OS.request_permissions()
		emit_signal("voice_feedback", "Izinkan akses Mikrofon di HP untuk mengobrol.")
		emit_signal("mic_state_changed", false, false)
		emit_signal("talk_channel_changed", TalkChannel.NONE, false, false)
		return

	if not _ensure_capture_pipeline():
		emit_signal("voice_feedback", "Mikrofon tidak tersedia di perangkat ini.")
		emit_signal("mic_state_changed", false, false)
		emit_signal("talk_channel_changed", TalkChannel.NONE, false, false)
		return

	active_channel = desired_channel
	var was_enabled := mic_enabled
	mic_enabled = true
	_waiting_android_perm = false
	if not was_enabled:
		_capture_effect.clear_buffer()
		_pending_mulaw.clear()
	if not _mic_player.playing:
		_mic_player.play()
	emit_signal("mic_state_changed", true, is_speaking)
	emit_signal("talk_channel_changed", active_channel, true, is_speaking)

func is_peer_speaking(peer_id: int) -> bool:
	if not _peer_streams.has(peer_id):
		return false
	return bool((_peer_streams[peer_id] as Dictionary).get("speaking", false))

func _has_record_permission() -> bool:
	if OS.get_name() != "Android":
		return true
	var granted: PackedStringArray = OS.get_granted_permissions()
	for perm: String in granted:
		if perm.to_upper().contains("RECORD_AUDIO"):
			return true
	return false

func _ensure_capture_pipeline() -> bool:
	if _capture_ready and _capture_effect != null and _mic_player != null:
		return true
	_record_bus_idx = AudioServer.get_bus_index(RECORD_BUS_NAME)
	if _record_bus_idx == -1:
		_record_bus_idx = AudioServer.bus_count
		AudioServer.add_bus(_record_bus_idx)
		AudioServer.set_bus_name(_record_bus_idx, RECORD_BUS_NAME)
	AudioServer.set_bus_mute(_record_bus_idx, true)

	_capture_effect = null
	var eff_cnt := AudioServer.get_bus_effect_count(_record_bus_idx)
	for ei in range(eff_cnt):
		var eff := AudioServer.get_bus_effect(_record_bus_idx, ei)
		if eff is AudioEffectCapture:
			_capture_effect = eff as AudioEffectCapture
			break
	if _capture_effect == null:
		_capture_effect = AudioEffectCapture.new()
		_capture_effect.buffer_length = 0.25
		AudioServer.add_bus_effect(_record_bus_idx, _capture_effect)

	if _mic_player == null:
		_mic_player = AudioStreamPlayer.new()
		_mic_player.name = "VoiceMicInput"
		_mic_player.bus = RECORD_BUS_NAME
		_mic_player.autoplay = false
		_mic_player.stream = AudioStreamMicrophone.new()
		add_child(_mic_player)

	_capture_ready = (_capture_effect != null and _mic_player != null and _mic_player.stream != null)
	return _capture_ready

func _process(delta: float) -> void:
	if _is_headless:
		return

	if _waiting_android_perm:
		_perm_wait_timer -= delta
		if _has_record_permission():
			_waiting_android_perm = false
			_apply_talk_channels()
		elif _perm_wait_timer <= 0.0:
			_waiting_android_perm = false
			emit_signal("voice_feedback", "Izin mikrofon ditolak. Aktifkan di Pengaturan HP.")

	if mic_enabled and _capture_ready and _capture_effect != null:
		_process_mic_capture(delta)

	_tick_peer_streams(delta)

func _process_mic_capture(delta: float) -> void:
	var avail := _capture_effect.get_frames_available()
	if avail > 0:
		var frames: PackedVector2Array = _capture_effect.get_buffer(avail)
		var mix_rate := maxf(8000.0, float(AudioServer.get_mix_rate()))
		var step := mix_rate / float(VOICE_SAMPLE_RATE)
		var sq_sum := 0.0
		var count := frames.size()
		var idx_f := _resample_acc
		var n_out := 0

		while idx_f < float(count):
			var i0 := int(idx_f)
			var i1 := mini(i0 + 1, count - 1)
			var frac := idx_f - float(i0)
			var s0 := (frames[i0].x + frames[i0].y) * 0.5
			var s1 := (frames[i1].x + frames[i1].y) * 0.5
			var sample := clampf(lerpf(s0, s1, frac) * 1.35, -1.0, 1.0)
			sq_sum += sample * sample
			_pending_mulaw.append(_linear_to_mulaw(sample))
			n_out += 1
			idx_f += step
		_resample_acc = idx_f - float(count)

		var rms := sqrt(sq_sum / float(maxi(n_out, 1)))
		var norm_lvl := clampf(rms / 0.22, 0.0, 1.0)
		mic_level = lerpf(mic_level, norm_lvl, clampf(delta * 18.0, 0.0, 1.0))

		if rms >= NOISE_GATE_RMS:
			_speak_hold_timer = SPEAK_HOLD_SEC
		elif _speak_hold_timer > 0.0:
			_speak_hold_timer = maxf(0.0, _speak_hold_timer - delta)

		is_speaking = (_speak_hold_timer > 0.0)
		if is_speaking:
			var sender_pos := Vector3.ZERO
			if _local_player_ref != null and is_instance_valid(_local_player_ref):
				sender_pos = _local_player_ref.global_position
			var tx_mode: int = RangeMode.RADIO if active_channel == TalkChannel.RADIO else range_mode
			while _pending_mulaw.size() >= CHUNK_SAMPLES:
				var pkt := _pending_mulaw.slice(0, CHUNK_SAMPLES)
				_pending_mulaw = _pending_mulaw.slice(CHUNK_SAMPLES)
				if NetworkManager.is_online():
					NetworkManager.send_voice_packet(pkt, tx_mode, sender_pos)
		else:
			# Jangan kirim hening; jaga sedikit sisa buffer agar awal kata tidak terpotong
			if _pending_mulaw.size() > CHUNK_SAMPLES:
				_pending_mulaw = _pending_mulaw.slice(_pending_mulaw.size() - CHUNK_SAMPLES)
	else:
		mic_level = lerpf(mic_level, 0.0, clampf(delta * 12.0, 0.0, 1.0))
		if _speak_hold_timer > 0.0:
			_speak_hold_timer = maxf(0.0, _speak_hold_timer - delta)
		is_speaking = (_speak_hold_timer > 0.0)

	if is_speaking != _last_reported_speaking:
		_last_reported_speaking = is_speaking
		emit_signal("mic_state_changed", mic_enabled, is_speaking)
		emit_signal("talk_channel_changed", active_channel, mic_enabled, is_speaking)

	_level_emit_timer += delta
	if _level_emit_timer >= 0.06:
		_level_emit_timer = 0.0
		emit_signal("mic_level_changed", mic_level if mic_enabled else 0.0)

func _on_voice_packet_received(sender_id: int, mulaw_data: PackedByteArray, pkt_range_mode: int, sender_pos: Vector3) -> void:
	if _is_headless or mulaw_data.is_empty() or mulaw_data.size() > MAX_PACKET_BYTES:
		return
	if voice_volume <= 0.01 or AudioManager.master_volume <= 0.01:
		return
	var is_radio_tx := (pkt_range_mode == RangeMode.RADIO)
	var prox_dist := get_range_distance(RangeMode.NORMAL) if is_radio_tx else get_range_distance(pkt_range_mode)
	var listener_dist := 0.0
	var has_pos := (_local_player_ref != null and is_instance_valid(_local_player_ref))
	if has_pos:
		listener_dist = _local_player_ref.global_position.distance_to(sender_pos)
	var in_prox_range := (not has_pos) or (listener_dist <= prox_dist * 1.15)
	var use_radio_playback := false
	var max_dist := prox_dist

	if is_radio_tx:
		# Pengirim memakai Radio HT: karakter terdekat tetap mendengar 3D proximity meski tanpa radio,
		# sedangkan pemain jauh hanya mendengar bila juga memiliki item Radio Komunikasi (HT).
		if in_prox_range:
			use_radio_playback = false
		elif has_radio():
			use_radio_playback = true
		else:
			return
	else:
		# Pengirim memakai Mic proximity biasa: hanya pendengar dalam radius jarak bicara yang mendengar.
		if not in_prox_range:
			return
		use_radio_playback = false

	var entry := _ensure_peer_stream(sender_id)
	if entry.is_empty():
		return
	entry["timer"] = PEER_TIMEOUT_SEC
	var was_speaking := bool(entry.get("speaking", false))
	entry["speaking"] = true
	if not was_speaking:
		emit_signal("peer_speaking_changed", sender_id, true)

	var use_pb: AudioStreamGeneratorPlayback = null
	if use_radio_playback:
		var pr := entry["player_radio"] as AudioStreamPlayer
		if pr != null:
			pr.volume_db = linear_to_db(clampf(voice_volume * AudioManager.master_volume, 0.01, 1.5))
			if not pr.playing:
				pr.play()
			use_pb = pr.get_stream_playback() as AudioStreamGeneratorPlayback
	else:
		var p3 := entry["player3d"] as AudioStreamPlayer3D
		if p3 != null:
			p3.max_distance = maxf(6.0, max_dist)
			p3.unit_size = clampf(max_dist * 0.35, 2.5, 14.0)
			p3.volume_db = linear_to_db(clampf(voice_volume * AudioManager.master_volume, 0.01, 1.5))
			if entry.get("parent_node") == self:
				p3.global_position = sender_pos + Vector3(0.0, 1.55, 0.0)
			if not p3.playing:
				p3.play()
			use_pb = p3.get_stream_playback() as AudioStreamGeneratorPlayback

	if use_pb == null:
		return
	var avail_frames := use_pb.get_frames_available()
	var n_samples := mini(mulaw_data.size(), avail_frames)
	if n_samples <= 0:
		return
	var buf := PackedVector2Array()
	buf.resize(n_samples)
	for i in range(n_samples):
		var s := _mulaw_to_linear(mulaw_data[i])
		buf[i] = Vector2(s, s)
	use_pb.push_buffer(buf)

func _ensure_peer_stream(peer_id: int) -> Dictionary:
	var target_parent: Node3D = null
	if _remote_lookup_owner != null and is_instance_valid(_remote_lookup_owner) and _remote_lookup_owner.has_method("get_remote_player_node"):
		target_parent = _remote_lookup_owner.call("get_remote_player_node", peer_id) as Node3D

	if _peer_streams.has(peer_id):
		var cur: Dictionary = _peer_streams[peer_id] as Dictionary
		var p3_cur := cur.get("player3d") as AudioStreamPlayer3D
		var pr_cur := cur.get("player_radio") as AudioStreamPlayer
		if is_instance_valid(p3_cur) and is_instance_valid(pr_cur):
			var desired: Node = target_parent if target_parent != null else self
			if p3_cur.get_parent() != desired and is_instance_valid(desired):
				if p3_cur.get_parent() != null:
					p3_cur.get_parent().remove_child(p3_cur)
				desired.add_child(p3_cur)
				p3_cur.position = Vector3(0.0, 1.55, 0.0) if target_parent != null else Vector3.ZERO
				cur["parent_node"] = desired
			return cur
		_remove_peer_stream(peer_id)

	var gen3 := AudioStreamGenerator.new()
	gen3.mix_rate = float(VOICE_SAMPLE_RATE)
	gen3.buffer_length = 0.35

	var p3 := AudioStreamPlayer3D.new()
	p3.name = "Voice3D_%d" % peer_id
	p3.stream = gen3
	p3.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	p3.max_distance = 22.0
	p3.unit_size = 7.5
	p3.bus = "Master"
	var parent3: Node = target_parent if target_parent != null else self
	parent3.add_child(p3)
	p3.position = Vector3(0.0, 1.55, 0.0) if target_parent != null else Vector3.ZERO

	var gen_r := AudioStreamGenerator.new()
	gen_r.mix_rate = float(VOICE_SAMPLE_RATE)
	gen_r.buffer_length = 0.35

	var pr := AudioStreamPlayer.new()
	pr.name = "VoiceRadio_%d" % peer_id
	pr.stream = gen_r
	pr.bus = "Master"
	add_child(pr)

	var entry := {
		"player3d": p3,
		"player_radio": pr,
		"timer": 0.0,
		"speaking": false,
		"parent_node": parent3,
	}
	_peer_streams[peer_id] = entry
	return entry

func _tick_peer_streams(delta: float) -> void:
	if _peer_streams.is_empty():
		return
	var stale: Array[int] = []
	for pid_v: Variant in _peer_streams.keys():
		var pid := int(pid_v)
		var entry: Dictionary = _peer_streams[pid_v] as Dictionary
		if bool(entry.get("speaking", false)):
			var t := float(entry.get("timer", 0.0)) - delta
			entry["timer"] = t
			if t <= 0.0:
				entry["speaking"] = false
				var p3 := entry.get("player3d") as AudioStreamPlayer3D
				if is_instance_valid(p3) and p3.playing:
					p3.stop()
				var pr := entry.get("player_radio") as AudioStreamPlayer
				if is_instance_valid(pr) and pr.playing:
					pr.stop()
				emit_signal("peer_speaking_changed", pid, false)
		if not NetworkManager.remote_players.has(pid) and not bool(entry.get("speaking", false)):
			stale.append(pid)
	for pid: int in stale:
		_remove_peer_stream(pid)

func _on_peer_removed(peer_id: int) -> void:
	_remove_peer_stream(peer_id)

func _remove_peer_stream(peer_id: int) -> void:
	if not _peer_streams.has(peer_id):
		return
	var entry: Dictionary = _peer_streams[peer_id] as Dictionary
	var was_speaking := bool(entry.get("speaking", false))
	var p3 := entry.get("player3d") as Node
	if p3 != null and is_instance_valid(p3):
		p3.queue_free()
	var pr := entry.get("player_radio") as Node
	if pr != null and is_instance_valid(pr):
		pr.queue_free()
	_peer_streams.erase(peer_id)
	if was_speaking:
		emit_signal("peer_speaking_changed", peer_id, false)

func _cleanup_all_peer_streams() -> void:
	var ids: Array[int] = []
	for pid_v: Variant in _peer_streams.keys():
		ids.append(int(pid_v))
	for pid: int in ids:
		_remove_peer_stream(pid)

# Kompresi standar ITU-T G.711 mu-law (1 byte per sample @ 16 kHz = 16 KB/detik)
func _linear_to_mulaw(sample: float) -> int:
	var pcm := int(clampf(sample, -1.0, 1.0) * 32767.0)
	var sign_bit := 0
	if pcm < 0:
		sign_bit = 0x80
		pcm = -pcm
	if pcm > 32635:
		pcm = 32635
	pcm += 0x84
	var exponent := 7
	var exp_mask := 0x4000
	while (pcm & exp_mask) == 0 and exponent > 0:
		exponent -= 1
		exp_mask >>= 1
	var mantissa := (pcm >> (exponent + 3)) & 0x0F
	return (~(sign_bit | (exponent << 4) | mantissa)) & 0xFF

func _mulaw_to_linear(u_val: int) -> float:
	var u := (~u_val) & 0xFF
	var sign_bit := u & 0x80
	var exponent := (u >> 4) & 0x07
	var mantissa := u & 0x0F
	var sample := ((mantissa << 3) + 0x84) << exponent
	sample -= 0x84
	if sign_bit != 0:
		sample = -sample
	return clampf(float(sample) / 32768.0, -1.0, 1.0)
