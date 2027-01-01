extends Node

## Pengelola state utama aplikasi, transisi scene, sesi akun lokal (pra-Phase 6),
## dan penanganan tombol Back native Android.

signal profile_updated(profile: PlayerProfile)
signal slots_updated(slots: Array, active_index: int)
signal session_changed(is_logged_in: bool)
signal server_selected(server_data: Dictionary)
signal android_back_pressed

enum GameState {
	BOOT,
	LOADING,
	MAIN_MENU,
	IN_WORLD,
}

const PROFILE_SAVE_PATH := "user://player_profile.cfg"
const SLOTS_SAVE_PATH := "user://character_slots.cfg"
const ACCOUNTS_SAVE_PATH := "user://local_accounts.cfg"
const LOADING_SCENE_PATH := "res://scenes/boot/loading_screen.tscn"
const MAIN_MENU_SCENE_PATH := "res://scenes/main_menu/main_menu.tscn"
const WORLD_SCENE_PATH := "res://scenes/world/nusantara_world.tscn"
const ADMIN_USERNAME := "admin"
const DEFAULT_ADMIN_PASS_HASH := "ac9689e2272427085e35b9d3e3e8bed88cb3434828b43b86fc0596cad4c6e270"

var current_state: int = GameState.BOOT
var next_scene_path: String = MAIN_MENU_SCENE_PATH
var loading_tip_override: String = ""

var current_profile: PlayerProfile = null
var character_slots: Array[PlayerProfile] = []
var active_slot_index: int = 0
var is_logged_in: bool = false
var selected_server: Dictionary = {}

func _ready() -> void:
	get_tree().set_auto_accept_quit(false)
	selected_server = ServerConfig.get_default_server()
	_ensure_admin_account()
	_load_last_session()

func _ensure_admin_account() -> void:
	var cfg := ConfigFile.new()
	cfg.load(ACCOUNTS_SAVE_PATH)
	if not cfg.has_section(ADMIN_USERNAME):
		cfg.set_value(ADMIN_USERNAME, "password_hash", DEFAULT_ADMIN_PASS_HASH)
		cfg.set_value(ADMIN_USERNAME, "character_name", "Admin Nusantara")
		cfg.set_value(ADMIN_USERNAME, "account_id", "ADMIN_NUSANTARA_001")
		cfg.set_value(ADMIN_USERNAME, "is_admin", true)
		cfg.save(ACCOUNTS_SAVE_PATH)
	elif not bool(cfg.get_value(ADMIN_USERNAME, "is_admin", false)):
		cfg.set_value(ADMIN_USERNAME, "is_admin", true)
		cfg.save(ACCOUNTS_SAVE_PATH)

func is_admin_session() -> bool:
	return is_logged_in and current_profile != null and current_profile.is_admin and current_profile.username.to_lower() == ADMIN_USERNAME

func change_admin_password(new_password: String) -> Dictionary:
	if not is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	if new_password.length() < 6:
		return {"ok": false, "error": "Password admin minimal 6 karakter."}
	var cfg := ConfigFile.new()
	cfg.load(ACCOUNTS_SAVE_PATH)
	cfg.set_value(ADMIN_USERNAME, "password_hash", new_password.sha256_text())
	cfg.set_value(ADMIN_USERNAME, "is_admin", true)
	var err := cfg.save(ACCOUNTS_SAVE_PATH)
	if err != OK:
		return {"ok": false, "error": "Gagal menyimpan password admin baru."}
	return {"ok": true, "error": ""}

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		emit_signal("android_back_pressed")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_profile()
		get_tree().quit()

func load_scene_async(target_path: String, custom_tip: String = "") -> bool:
	var safe_path := target_path.strip_edges()
	if safe_path.is_empty():
		push_error("GameManager: target_path kosong.")
		return false
	if not ResourceLoader.exists(safe_path):
		push_error("GameManager: scene tidak ditemukan di '%s'." % safe_path)
		return false
	next_scene_path = safe_path
	loading_tip_override = custom_tip
	current_state = GameState.LOADING
	var tree := get_tree()
	if tree == null:
		current_state = GameState.MAIN_MENU
		return false
	tree.paused = false
	var err := tree.change_scene_to_file(LOADING_SCENE_PATH)
	if err != OK:
		push_warning("GameManager: gagal membuka loading screen (%d), memuat scene langsung." % err)
		var direct_err := tree.change_scene_to_file(safe_path)
		if direct_err != OK:
			push_error("GameManager: gagal membuka scene '%s' (err %d)." % [safe_path, direct_err])
			current_state = GameState.MAIN_MENU
			return false
	return true

func login_as_guest() -> void:
	current_profile = PlayerProfile.create_guest()
	character_slots = [current_profile]
	active_slot_index = 0
	is_logged_in = true
	save_profile()
	emit_signal("session_changed", true)
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)

func register_local_account(username: String, password: String, character_name: String) -> Dictionary:
	var clean_user := username.strip_edges()
	var clean_char := character_name.strip_edges()
	if clean_user.length() < 3:
		return {"ok": false, "error": "Username minimal 3 karakter."}
	if clean_user.to_lower() == ADMIN_USERNAME:
		return {"ok": false, "error": "Username ini dicadangkan untuk sistem."}
	if password.length() < 4:
		return {"ok": false, "error": "Password minimal 4 karakter."}
	if clean_char.length() < 3:
		clean_char = clean_user

	var cfg := ConfigFile.new()
	cfg.load(ACCOUNTS_SAVE_PATH)
	if cfg.has_section(clean_user):
		return {"ok": false, "error": "Username sudah terdaftar di perangkat ini."}

	var pass_hash := password.sha256_text()
	cfg.set_value(clean_user, "password_hash", pass_hash)
	cfg.set_value(clean_user, "character_name", clean_char)
	cfg.set_value(clean_user, "account_id", "ID_%s_%d" % [clean_user.to_upper(), Time.get_unix_time_from_system()])
	cfg.set_value(clean_user, "is_admin", false)
	var err := cfg.save(ACCOUNTS_SAVE_PATH)
	if err != OK:
		return {"ok": false, "error": "Gagal menyimpan akun ke penyimpanan Android."}

	current_profile = PlayerProfile.new()
	current_profile.account_id = str(cfg.get_value(clean_user, "account_id"))
	current_profile.username = clean_user
	current_profile.is_guest = false
	current_profile.is_admin = false
	current_profile.character_name = clean_char
	current_profile.slot_id = "slot_0"
	WardrobeCatalog.ensure_default_owned(current_profile)
	character_slots = [current_profile]
	active_slot_index = 0
	is_logged_in = true
	save_profile()
	emit_signal("session_changed", true)
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return {"ok": true, "error": ""}

func login_local_account(username: String, password: String) -> Dictionary:
	_ensure_admin_account()
	var clean_user := username.strip_edges()
	if clean_user.to_lower() == ADMIN_USERNAME:
		clean_user = ADMIN_USERNAME
	if clean_user.is_empty() or password.is_empty():
		return {"ok": false, "error": "Username dan password wajib diisi."}

	var cfg := ConfigFile.new()
	var err := cfg.load(ACCOUNTS_SAVE_PATH)
	if err != OK:
		return {"ok": false, "error": "Akun tidak ditemukan. Silakan Register atau masuk sebagai Guest."}
	var matched_user := _find_section_case_insensitive(cfg, clean_user)
	if matched_user.is_empty():
		return {"ok": false, "error": "Akun tidak ditemukan. Silakan Register atau masuk sebagai Guest."}
	clean_user = matched_user

	var stored_hash: String = str(cfg.get_value(clean_user, "password_hash", ""))
	if stored_hash != password.sha256_text():
		return {"ok": false, "error": "Password salah."}

	var auth_account_id: String = str(cfg.get_value(clean_user, "account_id", "ID_" + clean_user))
	current_profile = PlayerProfile.new()
	current_profile.account_id = auth_account_id
	current_profile.username = clean_user
	current_profile.is_guest = false
	current_profile.character_name = str(cfg.get_value(clean_user, "character_name", clean_user))
	_load_character_appearance_for_user(clean_user)
	var saved_has_cp := current_profile.has_checkpoint
	var saved_cp_pos := current_profile.checkpoint_pos
	var saved_cp_yaw := current_profile.checkpoint_yaw
	_load_slots_for_user(clean_user)
	if not current_profile.has_checkpoint and saved_has_cp:
		current_profile.has_checkpoint = true
		current_profile.checkpoint_pos = saved_cp_pos
		current_profile.checkpoint_yaw = saved_cp_yaw
	if current_profile.account_id.is_empty():
		current_profile.account_id = auth_account_id
	var admin_flag: bool = (clean_user.to_lower() == ADMIN_USERNAME and bool(cfg.get_value(clean_user, "is_admin", false)))
	current_profile.is_admin = admin_flag
	if admin_flag:
		current_profile.has_ktp = true
		if current_profile.ktp_nik.is_empty():
			current_profile.ktp_nik = "3174000000000001"
		if current_profile.ktp_address.is_empty():
			current_profile.ktp_address = "Balaikota Nusantara"
		if current_profile.ktp_birth_place.is_empty():
			current_profile.ktp_birth_place = "Nusantara"
		if current_profile.ktp_birth_date.is_empty():
			current_profile.ktp_birth_date = "01-01-1995"
		for job_id: String in ["police", "medical", "mechanic"]:
			if not current_profile.approved_jobs.has(job_id):
				current_profile.approved_jobs.append(job_id)

	WardrobeCatalog.ensure_default_owned(current_profile)
	is_logged_in = true
	save_profile()
	emit_signal("session_changed", true)
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return {"ok": true, "error": ""}

func logout() -> void:
	save_profile()
	current_profile = null
	character_slots.clear()
	active_slot_index = 0
	is_logged_in = false
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_SAVE_PATH) == OK:
		cfg.set_value("session", "auto_login", false)
		cfg.set_value("session", "manual_logout", true)
		cfg.save(PROFILE_SAVE_PATH)
	emit_signal("session_changed", false)
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", null)

func update_character_appearance(char_name: String, gender: String, skin_idx: int, shirt_idx: int, pants_idx: int, hair_idx: int, from_clothing_shop: bool = false) -> void:
	if current_profile == null:
		return
	if current_profile.appearance_locked and not from_clothing_shop:
		return
	var trimmed := char_name.strip_edges()
	if trimmed.length() >= 3:
		current_profile.character_name = trimmed
	current_profile.gender = gender
	current_profile.skin_tone_index = skin_idx
	current_profile.shirt_color_index = shirt_idx
	current_profile.pants_color_index = pants_idx
	current_profile.hair_style_index = hair_idx
	_sync_current_into_slots()
	save_profile()
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)

func update_character_wardrobe(data: Dictionary, from_clothing_shop: bool = false) -> bool:
	if current_profile == null:
		login_as_guest()
	if current_profile.appearance_locked and not from_clothing_shop:
		return false
	if not from_clothing_shop:
		if data.has("character_name"):
			var trimmed := str(data["character_name"]).strip_edges()
			if trimmed.length() >= 2:
				current_profile.character_name = trimmed
		if data.has("gender"):
			current_profile.gender = str(data["gender"])
		if data.has("skin_tone_index"):
			current_profile.skin_tone_index = int(data["skin_tone_index"])
	if data.has("hair_style_index"):
		current_profile.hair_style_index = int(data["hair_style_index"])
	if data.has("hair_color_index"):
		current_profile.hair_color_index = int(data["hair_color_index"])
	if data.has("shirt_style_index"):
		current_profile.shirt_style_index = int(data["shirt_style_index"])
	if data.has("shirt_color_index"):
		current_profile.shirt_color_index = int(data["shirt_color_index"])
	if data.has("pants_style_index"):
		current_profile.pants_style_index = int(data["pants_style_index"])
	if data.has("pants_color_index"):
		current_profile.pants_color_index = int(data["pants_color_index"])
	if data.has("shoe_style_index"):
		current_profile.shoe_style_index = int(data["shoe_style_index"])
	if data.has("shoe_color_index"):
		current_profile.shoe_color_index = int(data["shoe_color_index"])
	if data.has("glasses_index"):
		current_profile.glasses_index = int(data["glasses_index"])
	if data.has("hat_index"):
		current_profile.hat_index = int(data["hat_index"])
	if data.has("bag_index"):
		current_profile.bag_index = int(data["bag_index"])
	WardrobeCatalog.ensure_default_owned(current_profile)
	_sync_current_into_slots()
	save_profile()
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return true

func get_character_slots() -> Array[PlayerProfile]:
	if character_slots.is_empty() and current_profile != null:
		character_slots = [current_profile]
		active_slot_index = 0
	return character_slots

func switch_character_slot(slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= character_slots.size():
		return false
	active_slot_index = slot_idx
	current_profile = character_slots[slot_idx]
	save_profile()
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return true

func create_character_slot(char_name: String = "", gender: String = "Pria", skin_idx: int = 1) -> bool:
	if current_profile == null:
		login_as_guest()
	if character_slots.size() >= WardrobeCatalog.MAX_CHARACTER_SLOTS:
		return false
	var next_idx := character_slots.size()
	var np := PlayerProfile.new()
	np.account_id = current_profile.account_id
	np.username = current_profile.username
	np.is_guest = current_profile.is_guest
	np.slot_id = "slot_%d" % next_idx
	var clean_name := char_name.strip_edges()
	np.character_name = clean_name if clean_name.length() >= 2 else ("Karakter %d" % (next_idx + 1))
	np.skin_tone_index = clampi(skin_idx, 0, WardrobeCatalog.SKIN_TONES.size() - 1)
	WardrobeCatalog.apply_starter_outfit_for_gender(np, gender)
	np.appearance_locked = true
	character_slots.append(np)
	active_slot_index = next_idx
	current_profile = np
	save_profile()
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return true

func delete_character_slot(slot_idx: int) -> bool:
	if character_slots.size() <= 1:
		return false
	if slot_idx < 0 or slot_idx >= character_slots.size():
		return false
	character_slots.remove_at(slot_idx)
	for i in range(character_slots.size()):
		character_slots[i].slot_id = "slot_%d" % i
	active_slot_index = clampi(active_slot_index, 0, character_slots.size() - 1)
	current_profile = character_slots[active_slot_index]
	save_profile()
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return true

func _sync_current_into_slots() -> void:
	if current_profile == null:
		return
	if character_slots.is_empty():
		current_profile.slot_id = "slot_0"
		character_slots = [current_profile]
		active_slot_index = 0
		return
	active_slot_index = clampi(active_slot_index, 0, character_slots.size() - 1)
	character_slots[active_slot_index] = current_profile

func select_server(server_data: Dictionary) -> void:
	selected_server = server_data
	save_profile()
	emit_signal("server_selected", selected_server)

func save_profile() -> void:
	if current_profile == null:
		return
	var cfg := ConfigFile.new()
	cfg.load(PROFILE_SAVE_PATH)
	cfg.set_value("session", "auto_login", is_logged_in)
	if is_logged_in:
		cfg.set_value("session", "manual_logout", false)
	cfg.set_value("session", "last_username", current_profile.username)
	cfg.set_value("session", "is_guest", current_profile.is_guest)
	cfg.set_value("session", "selected_server_id", selected_server.get("id", "id_jkt_01"))

	var sec := "profile_" + current_profile.username
	cfg.set_value(sec, "account_id", current_profile.account_id)
	cfg.set_value(sec, "character_name", current_profile.character_name)
	cfg.set_value(sec, "gender", current_profile.gender)
	cfg.set_value(sec, "skin_tone_index", current_profile.skin_tone_index)
	cfg.set_value(sec, "shirt_color_index", current_profile.shirt_color_index)
	cfg.set_value(sec, "pants_color_index", current_profile.pants_color_index)
	cfg.set_value(sec, "hair_style_index", current_profile.hair_style_index)
	cfg.set_value(sec, "hair_color_index", current_profile.hair_color_index)
	cfg.set_value(sec, "shirt_style_index", current_profile.shirt_style_index)
	cfg.set_value(sec, "pants_style_index", current_profile.pants_style_index)
	cfg.set_value(sec, "shoe_style_index", current_profile.shoe_style_index)
	cfg.set_value(sec, "shoe_color_index", current_profile.shoe_color_index)
	cfg.set_value(sec, "glasses_index", current_profile.glasses_index)
	cfg.set_value(sec, "hat_index", current_profile.hat_index)
	cfg.set_value(sec, "bag_index", current_profile.bag_index)
	cfg.set_value(sec, "cash", current_profile.cash)
	cfg.set_value(sec, "dirty_money", maxi(0, current_profile.dirty_money))
	cfg.set_value(sec, "bank_balance", current_profile.bank_balance)
	cfg.set_value(sec, "job_title", current_profile.job_title)
	cfg.set_value(sec, "family_name", current_profile.family_name if not current_profile.family_name.strip_edges().is_empty() else "Non-Family")
	cfg.set_value(sec, "level", current_profile.level)
	cfg.set_value(sec, "health", current_profile.health)
	cfg.set_value(sec, "armor", current_profile.armor)
	cfg.set_value(sec, "hunger", current_profile.hunger)
	cfg.set_value(sec, "thirst", current_profile.thirst)
	# Jangan timpa checkpoint valid di disk dengan has_checkpoint=false saat login/simpan profil biasa.
	var cp_sec_existing := _find_section_case_insensitive(cfg, "checkpoint_" + current_profile.username)
	var prof_sec_existing := _find_section_case_insensitive(cfg, sec)
	if not current_profile.has_checkpoint:
		if not cp_sec_existing.is_empty() and bool(cfg.get_value(cp_sec_existing, "valid", false)):
			current_profile.has_checkpoint = true
			current_profile.checkpoint_pos = Vector3(
				float(cfg.get_value(cp_sec_existing, "x", 0.0)),
				float(cfg.get_value(cp_sec_existing, "y", 0.0)),
				float(cfg.get_value(cp_sec_existing, "z", 0.0))
			)
			current_profile.checkpoint_yaw = float(cfg.get_value(cp_sec_existing, "yaw", 0.0))
		elif not prof_sec_existing.is_empty() and bool(cfg.get_value(prof_sec_existing, "has_checkpoint", false)):
			current_profile.has_checkpoint = true
			current_profile.checkpoint_pos = Vector3(
				float(cfg.get_value(prof_sec_existing, "checkpoint_pos_x", 0.0)),
				float(cfg.get_value(prof_sec_existing, "checkpoint_pos_y", 0.0)),
				float(cfg.get_value(prof_sec_existing, "checkpoint_pos_z", 0.0))
			)
			current_profile.checkpoint_yaw = float(cfg.get_value(prof_sec_existing, "checkpoint_yaw", 0.0))
	cfg.set_value(sec, "has_checkpoint", current_profile.has_checkpoint)
	cfg.set_value(sec, "checkpoint_pos_x", current_profile.checkpoint_pos.x)
	cfg.set_value(sec, "checkpoint_pos_y", current_profile.checkpoint_pos.y)
	cfg.set_value(sec, "checkpoint_pos_z", current_profile.checkpoint_pos.z)
	cfg.set_value(sec, "checkpoint_yaw", current_profile.checkpoint_yaw)
	cfg.set_value(sec, "is_admin", current_profile.is_admin)
	cfg.set_value(sec, "has_ktp", current_profile.has_ktp)
	cfg.set_value(sec, "ktp_nik", current_profile.ktp_nik)
	cfg.set_value(sec, "ktp_birth_place", current_profile.ktp_birth_place)
	cfg.set_value(sec, "ktp_birth_date", current_profile.ktp_birth_date)
	cfg.set_value(sec, "ktp_address", current_profile.ktp_address)
	cfg.set_value(sec, "approved_jobs", current_profile.approved_jobs)
	cfg.set_value(sec, "pending_jobs", current_profile.pending_jobs)
	cfg.set_value(sec, "has_sim", current_profile.has_sim)
	cfg.set_value(sec, "sim_number", current_profile.sim_number)
	cfg.set_value(sec, "sim_types", current_profile.sim_types)
	cfg.set_value(sec, "sim_issued_by", current_profile.sim_issued_by)
	cfg.set_value(sec, "sim_issued_at", current_profile.sim_issued_at)
	cfg.set_value(sec, "sim_expires_at", current_profile.sim_expires_at)
	cfg.set_value(sec, "sim_pending", current_profile.sim_pending)
	cfg.set_value(sec, "sim_pending_types", current_profile.sim_pending_types)
	WardrobeCatalog.ensure_default_owned(current_profile)
	cfg.set_value(sec, "owned_wardrobe", current_profile.owned_wardrobe)
	cfg.save(PROFILE_SAVE_PATH)
	_save_slots_for_user(current_profile.username)

func _save_slots_for_user(username: String) -> void:
	_sync_current_into_slots()
	var scfg := ConfigFile.new()
	scfg.load(SLOTS_SAVE_PATH)
	var arr: Array = []
	for p: PlayerProfile in character_slots:
		arr.append(p.to_dict())
	var sec := "slots_" + username
	scfg.set_value(sec, "active_index", active_slot_index)
	scfg.set_value(sec, "items_json", JSON.stringify(arr))
	scfg.save(SLOTS_SAVE_PATH)

func _find_section_case_insensitive(cfg: ConfigFile, target: String) -> String:
	if cfg.has_section(target):
		return target
	var target_l := target.to_lower()
	for sec_name: String in cfg.get_sections():
		if sec_name.to_lower() == target_l:
			return sec_name
	return ""

func _load_slots_for_user(username: String) -> void:
	character_slots.clear()
	var scfg := ConfigFile.new()
	var found_sec := ""
	if scfg.load(SLOTS_SAVE_PATH) == OK:
		found_sec = _find_section_case_insensitive(scfg, "slots_" + username)
		if not found_sec.is_empty():
			var raw_json := str(scfg.get_value(found_sec, "items_json", "[]"))
			var parsed: Variant = JSON.parse_string(raw_json)
			if parsed is Array:
				for entry: Variant in (parsed as Array):
					if entry is Dictionary:
						var p := PlayerProfile.new()
						p.from_dict(entry as Dictionary)
						if p.username.is_empty():
							p.username = username
						WardrobeCatalog.ensure_default_owned(p)
						character_slots.append(p)
			elif parsed is Dictionary:
				var p_single := PlayerProfile.new()
				p_single.from_dict(parsed as Dictionary)
				if p_single.username.is_empty():
					p_single.username = username
				WardrobeCatalog.ensure_default_owned(p_single)
				character_slots.append(p_single)
			active_slot_index = clampi(int(scfg.get_value(found_sec, "active_index", 0)), 0, maxi(0, character_slots.size() - 1))
	if character_slots.is_empty():
		if current_profile == null:
			current_profile = PlayerProfile.new()
			current_profile.username = username
			_load_character_appearance_for_user(username)
		WardrobeCatalog.ensure_default_owned(current_profile)
		current_profile.slot_id = "slot_0"
		character_slots = [current_profile]
		active_slot_index = 0
	else:
		current_profile = character_slots[active_slot_index]

func discover_all_saved_slots() -> Array[Dictionary]:
	## Memindai seluruh karakter yang pernah tersimpan di perangkat (character_slots.cfg,
	## player_profile.cfg, dan local_accounts.cfg) agar tabel slot lobi tidak pernah kosong
	## bila karakter lama benar-benar ada di penyimpanan lokal.
	var results: Array[Dictionary] = []
	var seen_users: Dictionary = {}

	var scfg := ConfigFile.new()
	var has_slots := (scfg.load(SLOTS_SAVE_PATH) == OK)
	var pcfg := ConfigFile.new()
	var has_prof := (pcfg.load(PROFILE_SAVE_PATH) == OK)
	var acfg := ConfigFile.new()
	var has_acc := (acfg.load(ACCOUNTS_SAVE_PATH) == OK)

	var last_user := str(pcfg.get_value("session", "last_username", "")).strip_edges().to_lower() if has_prof else ""

	# 1. Prioritaskan semua karakter dari user://character_slots.cfg
	if has_slots:
		var slot_secs: PackedStringArray = scfg.get_sections()
		for sec_name: String in slot_secs:
			if not sec_name.begins_with("slots_") or sec_name.length() <= 6:
				continue
			var uname := sec_name.substr(6).strip_edges()
			if uname.is_empty():
				continue
			var raw_json := str(scfg.get_value(sec_name, "items_json", "[]"))
			var parsed: Variant = JSON.parse_string(raw_json)
			var arr: Array = []
			if parsed is Array:
				arr = parsed as Array
			elif parsed is Dictionary:
				arr = [parsed]
			var active_idx := clampi(int(scfg.get_value(sec_name, "active_index", 0)), 0, maxi(0, arr.size() - 1))
			var added_any := false
			for si in range(arr.size()):
				var entry: Variant = arr[si]
				if not (entry is Dictionary):
					continue
				var prof := PlayerProfile.new()
				prof.from_dict(entry as Dictionary)
				if prof.username.is_empty():
					prof.username = uname
				WardrobeCatalog.ensure_default_owned(prof)
				results.append({
					"username": prof.username,
					"slot_index": si,
					"is_active_for_user": (si == active_idx),
					"is_last_user": (prof.username.to_lower() == last_user),
					"profile": prof,
				})
				added_any = true
			if added_any:
				seen_users[uname.to_lower()] = true

	# 2. Tambah karakter legacy dari user://player_profile.cfg yang belum punya slots_*
	if has_prof:
		for sec_name: String in pcfg.get_sections():
			if not sec_name.begins_with("profile_") or sec_name.length() <= 8:
				continue
			var uname := sec_name.substr(8).strip_edges()
			if uname.is_empty() or seen_users.has(uname.to_lower()):
				continue
			var prof := PlayerProfile.new()
			prof.username = uname
			prof.account_id = str(pcfg.get_value(sec_name, "account_id", "ID_" + uname))
			prof.character_name = str(pcfg.get_value(sec_name, "character_name", uname))
			prof.gender = str(pcfg.get_value(sec_name, "gender", "Pria"))
			prof.skin_tone_index = int(pcfg.get_value(sec_name, "skin_tone_index", 1))
			prof.shirt_color_index = int(pcfg.get_value(sec_name, "shirt_color_index", 0))
			prof.pants_color_index = int(pcfg.get_value(sec_name, "pants_color_index", 0))
			prof.hair_style_index = int(pcfg.get_value(sec_name, "hair_style_index", 0))
			prof.cash = int(pcfg.get_value(sec_name, "cash", 500000))
			prof.dirty_money = maxi(0, int(pcfg.get_value(sec_name, "dirty_money", 0)))
			prof.bank_balance = int(pcfg.get_value(sec_name, "bank_balance", 2500000))
			prof.job_title = str(pcfg.get_value(sec_name, "job_title", "Warga Baru"))
			var disc_fam := str(pcfg.get_value(sec_name, "family_name", "Non-Family")).strip_edges()
			prof.family_name = disc_fam if not disc_fam.is_empty() else "Non-Family"
			prof.level = int(pcfg.get_value(sec_name, "level", 1))
			prof.is_guest = uname.to_lower().begins_with("tamu_")
			prof.is_admin = (uname.to_lower() == ADMIN_USERNAME and bool(pcfg.get_value(sec_name, "is_admin", false)))
			WardrobeCatalog.ensure_default_owned(prof)
			seen_users[uname.to_lower()] = true
			results.append({
				"username": uname,
				"slot_index": 0,
				"is_active_for_user": true,
				"is_last_user": (uname.to_lower() == last_user),
				"profile": prof,
			})

	# 3. Jika belum ada slot/profile sama sekali, cek akun warga terdaftar di local_accounts.cfg
	if results.is_empty() and has_acc:
		for acc_name: String in acfg.get_sections():
			if acc_name.to_lower() == ADMIN_USERNAME:
				continue
			var prof := PlayerProfile.new()
			prof.username = acc_name
			prof.account_id = str(acfg.get_value(acc_name, "account_id", "ID_" + acc_name))
			prof.character_name = str(acfg.get_value(acc_name, "character_name", acc_name))
			prof.is_guest = false
			prof.is_admin = false
			WardrobeCatalog.ensure_default_owned(prof)
			results.append({
				"username": acc_name,
				"slot_index": 0,
				"is_active_for_user": true,
				"is_last_user": (acc_name.to_lower() == last_user),
				"profile": prof,
			})

	# Urutkan: karakter dari last_username di depan, lalu akun terdaftar, lalu guest
	results.sort_custom(func(a_v: Variant, b_v: Variant) -> bool:
		var a: Dictionary = a_v as Dictionary
		var b: Dictionary = b_v as Dictionary
		var a_last := bool(a.get("is_last_user", false))
		var b_last := bool(b.get("is_last_user", false))
		if a_last != b_last:
			return a_last
		var pa := a.get("profile") as PlayerProfile
		var pb := b.get("profile") as PlayerProfile
		var a_guest := pa.is_guest if pa != null else true
		var b_guest := pb.is_guest if pb != null else true
		if a_guest != b_guest:
			return not a_guest
		return int(a.get("slot_index", 0)) < int(b.get("slot_index", 0))
	)
	return results

func activate_discovered_character(entry: Dictionary) -> bool:
	var uname := str(entry.get("username", "")).strip_edges()
	var slot_idx := int(entry.get("slot_index", 0))
	if uname.is_empty():
		return false
	var pcfg := ConfigFile.new()
	var has_p := (pcfg.load(PROFILE_SAVE_PATH) == OK)
	current_profile = PlayerProfile.new()
	current_profile.username = uname
	current_profile.is_guest = uname.to_lower().begins_with("tamu_")
	if has_p and str(pcfg.get_value("session", "last_username", "")).to_lower() == uname.to_lower():
		current_profile.is_guest = bool(pcfg.get_value("session", "is_guest", current_profile.is_guest))
	_load_character_appearance_for_user(uname)
	_load_slots_for_user(uname)
	if slot_idx >= 0 and slot_idx < character_slots.size():
		active_slot_index = slot_idx
		current_profile = character_slots[slot_idx]
	current_profile.is_admin = (uname.to_lower() == ADMIN_USERNAME and not current_profile.is_guest)
	is_logged_in = true
	save_profile()
	emit_signal("session_changed", true)
	emit_signal("slots_updated", character_slots, active_slot_index)
	emit_signal("profile_updated", current_profile)
	return true

func _detect_saved_username(pcfg: ConfigFile) -> String:
	var last_user := str(pcfg.get_value("session", "last_username", "")).strip_edges()
	var scfg := ConfigFile.new()
	var has_slots := (scfg.load(SLOTS_SAVE_PATH) == OK)
	if not last_user.is_empty():
		var has_last_slot := has_slots and not _find_section_case_insensitive(scfg, "slots_" + last_user).is_empty()
		var has_last_prof := not _find_section_case_insensitive(pcfg, "profile_" + last_user).is_empty()
		if has_last_slot or has_last_prof:
			return last_user
	# Prioritaskan akun non-guest yang punya slot karakter
	if has_slots:
		var first_slot_user := ""
		for sec_name: String in scfg.get_sections():
			if sec_name.begins_with("slots_") and sec_name.length() > 6:
				var u := sec_name.substr(6).strip_edges()
				if u.is_empty():
					continue
				if first_slot_user.is_empty():
					first_slot_user = u
				if not u.to_lower().begins_with("tamu_"):
					return u
		if not first_slot_user.is_empty():
			return first_slot_user
	var first_prof_user := ""
	for sec_name: String in pcfg.get_sections():
		if sec_name.begins_with("profile_") and sec_name.length() > 8:
			var u := sec_name.substr(8).strip_edges()
			if u.is_empty():
				continue
			if first_prof_user.is_empty():
				first_prof_user = u
			if not u.to_lower().begins_with("tamu_"):
				return u
	if not first_prof_user.is_empty():
		return first_prof_user
	return last_user

func _load_last_session() -> void:
	var cfg := ConfigFile.new()
	var has_profile_cfg := (cfg.load(PROFILE_SAVE_PATH) == OK)
	if has_profile_cfg:
		var saved_srv_id: String = str(cfg.get_value("session", "selected_server_id", "id_jkt_01"))
		selected_server = ServerConfig.get_server_by_id(saved_srv_id)

	var manual_logout: bool = bool(cfg.get_value("session", "manual_logout", false)) if has_profile_cfg else false
	var auto_login: bool = bool(cfg.get_value("session", "auto_login", false)) if has_profile_cfg else false
	if manual_logout and not auto_login:
		return

	var last_user := _detect_saved_username(cfg)
	if last_user.is_empty():
		return

	current_profile = PlayerProfile.new()
	current_profile.username = last_user
	current_profile.is_guest = bool(cfg.get_value("session", "is_guest", last_user.to_lower().begins_with("tamu_"))) if has_profile_cfg else last_user.to_lower().begins_with("tamu_")
	_load_character_appearance_for_user(last_user)
	_load_slots_for_user(last_user)
	current_profile.is_admin = (last_user.to_lower() == ADMIN_USERNAME and not current_profile.is_guest)
	is_logged_in = true

func _load_character_appearance_for_user(username: String) -> void:
	if current_profile == null:
		return
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_SAVE_PATH) != OK:
		return
	var sec := _find_section_case_insensitive(cfg, "profile_" + username)
	if sec.is_empty():
		return
	current_profile.account_id = str(cfg.get_value(sec, "account_id", current_profile.account_id))
	current_profile.character_name = str(cfg.get_value(sec, "character_name", current_profile.character_name))
	current_profile.gender = str(cfg.get_value(sec, "gender", "Pria"))
	current_profile.skin_tone_index = int(cfg.get_value(sec, "skin_tone_index", 1))
	current_profile.shirt_color_index = int(cfg.get_value(sec, "shirt_color_index", 0))
	current_profile.pants_color_index = int(cfg.get_value(sec, "pants_color_index", 0))
	current_profile.hair_style_index = int(cfg.get_value(sec, "hair_style_index", 0))
	current_profile.hair_color_index = int(cfg.get_value(sec, "hair_color_index", 0))
	current_profile.shirt_style_index = int(cfg.get_value(sec, "shirt_style_index", 0))
	current_profile.pants_style_index = int(cfg.get_value(sec, "pants_style_index", 0))
	current_profile.shoe_style_index = int(cfg.get_value(sec, "shoe_style_index", 0))
	current_profile.shoe_color_index = int(cfg.get_value(sec, "shoe_color_index", 0))
	current_profile.glasses_index = int(cfg.get_value(sec, "glasses_index", 0))
	current_profile.hat_index = int(cfg.get_value(sec, "hat_index", 0))
	current_profile.bag_index = int(cfg.get_value(sec, "bag_index", 0))
	current_profile.cash = int(cfg.get_value(sec, "cash", 500000))
	current_profile.dirty_money = maxi(0, int(cfg.get_value(sec, "dirty_money", 0)))
	current_profile.bank_balance = int(cfg.get_value(sec, "bank_balance", 2500000))
	current_profile.job_title = str(cfg.get_value(sec, "job_title", "Warga Baru"))
	var loaded_fam := str(cfg.get_value(sec, "family_name", "Non-Family")).strip_edges()
	current_profile.family_name = loaded_fam if not loaded_fam.is_empty() else "Non-Family"
	current_profile.level = int(cfg.get_value(sec, "level", 1))
	current_profile.health = float(cfg.get_value(sec, "health", 100.0))
	current_profile.armor = float(cfg.get_value(sec, "armor", 100.0))
	current_profile.hunger = float(cfg.get_value(sec, "hunger", 100.0))
	current_profile.thirst = float(cfg.get_value(sec, "thirst", 100.0))
	current_profile.has_checkpoint = bool(cfg.get_value(sec, "has_checkpoint", false))
	current_profile.checkpoint_pos = Vector3(
		float(cfg.get_value(sec, "checkpoint_pos_x", 0.0)),
		float(cfg.get_value(sec, "checkpoint_pos_y", 0.0)),
		float(cfg.get_value(sec, "checkpoint_pos_z", 0.0))
	)
	current_profile.checkpoint_yaw = float(cfg.get_value(sec, "checkpoint_yaw", 0.0))
	current_profile.is_admin = (username.to_lower() == ADMIN_USERNAME and bool(cfg.get_value(sec, "is_admin", false)))
	current_profile.has_ktp = bool(cfg.get_value(sec, "has_ktp", false))
	current_profile.ktp_nik = str(cfg.get_value(sec, "ktp_nik", ""))
	current_profile.ktp_birth_place = str(cfg.get_value(sec, "ktp_birth_place", ""))
	current_profile.ktp_birth_date = str(cfg.get_value(sec, "ktp_birth_date", ""))
	current_profile.ktp_address = str(cfg.get_value(sec, "ktp_address", ""))
	current_profile.approved_jobs.clear()
	var aj: Variant = cfg.get_value(sec, "approved_jobs", [])
	if aj is Array:
		for entry: Variant in aj:
			current_profile.approved_jobs.append(str(entry))
	current_profile.pending_jobs.clear()
	var pj: Variant = cfg.get_value(sec, "pending_jobs", [])
	if pj is Array:
		for entry: Variant in pj:
			current_profile.pending_jobs.append(str(entry))
	current_profile.has_sim = bool(cfg.get_value(sec, "has_sim", false))
	current_profile.sim_number = str(cfg.get_value(sec, "sim_number", ""))
	current_profile.sim_types = str(cfg.get_value(sec, "sim_types", ""))
	current_profile.sim_issued_by = str(cfg.get_value(sec, "sim_issued_by", ""))
	current_profile.sim_issued_at = str(cfg.get_value(sec, "sim_issued_at", ""))
	current_profile.sim_expires_at = str(cfg.get_value(sec, "sim_expires_at", ""))
	current_profile.sim_pending = bool(cfg.get_value(sec, "sim_pending", false))
	current_profile.sim_pending_types = str(cfg.get_value(sec, "sim_pending_types", ""))
	current_profile.owned_wardrobe.clear()
	var ow: Variant = cfg.get_value(sec, "owned_wardrobe", [])
	if ow is Array:
		for entry: Variant in ow:
			var k := str(entry)
			if not k.is_empty() and not current_profile.owned_wardrobe.has(k):
				current_profile.owned_wardrobe.append(k)
	WardrobeCatalog.ensure_default_owned(current_profile)

func get_local_citizen_records() -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var seen: Dictionary = {}
	if current_profile != null:
		seen[current_profile.username] = true
		results.append({
			"username": current_profile.username,
			"character_name": current_profile.character_name,
			"has_ktp": current_profile.has_ktp,
			"ktp_nik": current_profile.ktp_nik,
			"has_sim": current_profile.has_sim,
			"sim_number": current_profile.sim_number,
			"sim_types": current_profile.sim_types,
			"sim_pending": current_profile.sim_pending,
			"sim_pending_types": current_profile.sim_pending_types,
			"sim_issued_by": current_profile.sim_issued_by,
			"is_current": true,
		})
	var pcfg := ConfigFile.new()
	pcfg.load(PROFILE_SAVE_PATH)
	var acfg := ConfigFile.new()
	acfg.load(ACCOUNTS_SAVE_PATH)
	for sec_name: String in acfg.get_sections():
		if seen.has(sec_name):
			continue
		seen[sec_name] = true
		var psec := "profile_" + sec_name
		var c_name := str(pcfg.get_value(psec, "character_name", acfg.get_value(sec_name, "character_name", sec_name)))
		results.append({
			"username": sec_name,
			"character_name": c_name,
			"has_ktp": bool(pcfg.get_value(psec, "has_ktp", false)),
			"ktp_nik": str(pcfg.get_value(psec, "ktp_nik", "")),
			"has_sim": bool(pcfg.get_value(psec, "has_sim", false)),
			"sim_number": str(pcfg.get_value(psec, "sim_number", "")),
			"sim_types": str(pcfg.get_value(psec, "sim_types", "")),
			"sim_pending": bool(pcfg.get_value(psec, "sim_pending", false)),
			"sim_pending_types": str(pcfg.get_value(psec, "sim_pending_types", "")),
			"sim_issued_by": str(pcfg.get_value(psec, "sim_issued_by", "")),
			"is_current": false,
		})
	for psec_name: String in pcfg.get_sections():
		if not psec_name.begins_with("profile_"):
			continue
		var uname := psec_name.substr(8)
		if seen.has(uname) or uname.is_empty():
			continue
		seen[uname] = true
		results.append({
			"username": uname,
			"character_name": str(pcfg.get_value(psec_name, "character_name", uname)),
			"has_ktp": bool(pcfg.get_value(psec_name, "has_ktp", false)),
			"ktp_nik": str(pcfg.get_value(psec_name, "ktp_nik", "")),
			"has_sim": bool(pcfg.get_value(psec_name, "has_sim", false)),
			"sim_number": str(pcfg.get_value(psec_name, "sim_number", "")),
			"sim_types": str(pcfg.get_value(psec_name, "sim_types", "")),
			"sim_pending": bool(pcfg.get_value(psec_name, "sim_pending", false)),
			"sim_pending_types": str(pcfg.get_value(psec_name, "sim_pending_types", "")),
			"sim_issued_by": str(pcfg.get_value(psec_name, "sim_issued_by", "")),
			"is_current": false,
		})
	return results

func update_user_sim_record(target_username: String, sim_data: Dictionary) -> bool:
	var uname := target_username.strip_edges()
	if uname.is_empty():
		return false
	if current_profile != null and current_profile.username == uname:
		current_profile.has_sim = bool(sim_data.get("has_sim", false))
		current_profile.sim_number = str(sim_data.get("sim_number", ""))
		current_profile.sim_types = str(sim_data.get("sim_types", ""))
		current_profile.sim_issued_by = str(sim_data.get("sim_issued_by", ""))
		current_profile.sim_issued_at = str(sim_data.get("sim_issued_at", ""))
		current_profile.sim_expires_at = str(sim_data.get("sim_expires_at", ""))
		current_profile.sim_pending = bool(sim_data.get("sim_pending", false))
		current_profile.sim_pending_types = str(sim_data.get("sim_pending_types", ""))
		save_profile()
		emit_signal("profile_updated", current_profile)
		return true

	var pcfg := ConfigFile.new()
	pcfg.load(PROFILE_SAVE_PATH)
	var sec := "profile_" + uname
	pcfg.set_value(sec, "has_sim", bool(sim_data.get("has_sim", false)))
	pcfg.set_value(sec, "sim_number", str(sim_data.get("sim_number", "")))
	pcfg.set_value(sec, "sim_types", str(sim_data.get("sim_types", "")))
	pcfg.set_value(sec, "sim_issued_by", str(sim_data.get("sim_issued_by", "")))
	pcfg.set_value(sec, "sim_issued_at", str(sim_data.get("sim_issued_at", "")))
	pcfg.set_value(sec, "sim_expires_at", str(sim_data.get("sim_expires_at", "")))
	pcfg.set_value(sec, "sim_pending", bool(sim_data.get("sim_pending", false)))
	pcfg.set_value(sec, "sim_pending_types", str(sim_data.get("sim_pending_types", "")))
	var ok_p := (pcfg.save(PROFILE_SAVE_PATH) == OK)

	# Sinkronkan juga slot karakter aktif milik akun tersebut bila ada di character_slots.cfg
	var scfg := ConfigFile.new()
	var ssec := "slots_" + uname
	if scfg.load(SLOTS_SAVE_PATH) == OK and scfg.has_section(ssec):
		var raw_json := str(scfg.get_value(ssec, "items_json", "[]"))
		var parsed: Variant = JSON.parse_string(raw_json)
		if parsed is Array and (parsed as Array).size() > 0:
			var arr := parsed as Array
			var idx := clampi(int(scfg.get_value(ssec, "active_index", 0)), 0, arr.size() - 1)
			if arr[idx] is Dictionary:
				var d := arr[idx] as Dictionary
				d["has_sim"] = bool(sim_data.get("has_sim", false))
				d["sim_number"] = str(sim_data.get("sim_number", ""))
				d["sim_types"] = str(sim_data.get("sim_types", ""))
				d["sim_issued_by"] = str(sim_data.get("sim_issued_by", ""))
				d["sim_issued_at"] = str(sim_data.get("sim_issued_at", ""))
				d["sim_expires_at"] = str(sim_data.get("sim_expires_at", ""))
				d["sim_pending"] = bool(sim_data.get("sim_pending", false))
				d["sim_pending_types"] = str(sim_data.get("sim_pending_types", ""))
				arr[idx] = d
				scfg.set_value(ssec, "items_json", JSON.stringify(arr))
				scfg.save(SLOTS_SAVE_PATH)
	return ok_p

func format_rupiah(amount: int) -> String:
	var s: String = str(absi(amount))
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	if amount < 0:
		return "-Rp " + out
	return "Rp " + out

func mark_pending_update_resume() -> void:
	var cfg := ConfigFile.new()
	cfg.load(PROFILE_SAVE_PATH)
	cfg.set_value("session", "post_update_flag", true)
	cfg.set_value("session", "auto_enter_world_after_update", true)
	cfg.set_value("session", "manual_logout", false)
	if current_profile != null and not current_profile.username.is_empty():
		cfg.set_value("session", "last_username", current_profile.username)
		cfg.set_value("session", "last_update_username", current_profile.username)
	cfg.save(PROFILE_SAVE_PATH)

func ensure_session_loaded_for_update() -> bool:
	var cfg := ConfigFile.new()
	var has_cfg := (cfg.load(PROFILE_SAVE_PATH) == OK)
	var target_user := ""
	if has_cfg:
		target_user = str(cfg.get_value("session", "last_update_username", "")).strip_edges()
		if target_user.is_empty():
			target_user = str(cfg.get_value("session", "last_username", "")).strip_edges()
	if current_profile != null and is_logged_in:
		if target_user.is_empty() or current_profile.username.to_lower() == target_user.to_lower():
			return true
	if target_user.is_empty() and has_cfg:
		target_user = _detect_saved_username(cfg)
	if has_cfg and not str(cfg.get_value("session", "last_update_username", "")).is_empty():
		cfg.set_value("session", "last_update_username", "")
		cfg.save(PROFILE_SAVE_PATH)
	if target_user.is_empty():
		return current_profile != null and is_logged_in
	current_profile = PlayerProfile.new()
	current_profile.username = target_user
	current_profile.is_guest = bool(cfg.get_value("session", "is_guest", target_user.to_lower().begins_with("tamu_"))) if has_cfg else target_user.to_lower().begins_with("tamu_")
	_load_character_appearance_for_user(target_user)
	var saved_has_cp := current_profile.has_checkpoint
	var saved_cp_pos := current_profile.checkpoint_pos
	var saved_cp_yaw := current_profile.checkpoint_yaw
	_load_slots_for_user(target_user)
	if not current_profile.has_checkpoint and saved_has_cp:
		current_profile.has_checkpoint = true
		current_profile.checkpoint_pos = saved_cp_pos
		current_profile.checkpoint_yaw = saved_cp_yaw
	current_profile.is_admin = (target_user.to_lower() == ADMIN_USERNAME and not current_profile.is_guest)
	is_logged_in = true
	return true

func save_checkpoint(pos: Vector3, yaw: float, from_update: bool = false) -> void:
	if not is_finite(pos.x) or not is_finite(pos.y) or not is_finite(pos.z):
		return
	if absf(pos.x) > 4850.0 or absf(pos.z) > 4850.0 or pos.y < -5.0:
		return
	var cfg := ConfigFile.new()
	cfg.load(PROFILE_SAVE_PATH)
	var uname := current_profile.username.strip_edges() if current_profile != null else ""
	if uname.is_empty():
		if from_update:
			uname = str(cfg.get_value("session", "last_update_username", "")).strip_edges()
			if uname.is_empty():
				uname = str(cfg.get_value("session", "last_username", "")).strip_edges()
		if uname.is_empty():
			return
	var sec := "checkpoint_" + uname
	cfg.set_value(sec, "valid", true)
	cfg.set_value(sec, "x", pos.x)
	cfg.set_value(sec, "y", pos.y)
	cfg.set_value(sec, "z", pos.z)
	cfg.set_value(sec, "yaw", yaw)
	if from_update:
		cfg.set_value("session", "post_update_flag", true)
		cfg.set_value("session", "auto_enter_world_after_update", true)
		cfg.set_value("session", "manual_logout", false)
		cfg.set_value("session", "last_update_username", uname)
	if current_profile != null:
		cfg.set_value("session", "last_username", uname)
		current_profile.has_checkpoint = true
		current_profile.checkpoint_pos = pos
		current_profile.checkpoint_yaw = yaw
		var psec := "profile_" + uname
		cfg.set_value(psec, "has_checkpoint", true)
		cfg.set_value(psec, "checkpoint_pos_x", pos.x)
		cfg.set_value(psec, "checkpoint_pos_y", pos.y)
		cfg.set_value(psec, "checkpoint_pos_z", pos.z)
		cfg.set_value(psec, "checkpoint_yaw", yaw)
		cfg.set_value(psec, "hunger", current_profile.hunger)
		cfg.set_value(psec, "thirst", current_profile.thirst)
		cfg.set_value(psec, "health", current_profile.health)
		cfg.set_value(psec, "armor", current_profile.armor)
	cfg.save(PROFILE_SAVE_PATH)
	if current_profile != null and not uname.is_empty():
		_save_slots_for_user(uname)

func get_saved_checkpoint() -> Dictionary:
	var cfg := ConfigFile.new()
	var has_cfg := (cfg.load(PROFILE_SAVE_PATH) == OK)
	var candidates: Array[String] = []
	if current_profile != null:
		var u0 := current_profile.username.strip_edges()
		if not u0.is_empty():
			candidates.append(u0)
	if has_cfg:
		var u_upd := str(cfg.get_value("session", "last_update_username", "")).strip_edges()
		if not u_upd.is_empty() and not candidates.has(u_upd):
			candidates.append(u_upd)
		var u_last := str(cfg.get_value("session", "last_username", "")).strip_edges()
		if not u_last.is_empty() and not candidates.has(u_last):
			candidates.append(u_last)
	if has_cfg:
		for uname: String in candidates:
			var sec := _find_section_case_insensitive(cfg, "checkpoint_" + uname)
			if not sec.is_empty() and bool(cfg.get_value(sec, "valid", false)):
				var px := float(cfg.get_value(sec, "x", 0.0))
				var py := float(cfg.get_value(sec, "y", 0.0))
				var pz := float(cfg.get_value(sec, "z", 0.0))
				var yaw := float(cfg.get_value(sec, "yaw", 0.0))
				if is_finite(px) and is_finite(py) and is_finite(pz) and absf(px) < 4850.0 and absf(pz) < 4850.0 and py > -5.0:
					return {"valid": true, "pos": Vector3(px, py, pz), "yaw": yaw}
			var psec := _find_section_case_insensitive(cfg, "profile_" + uname)
			if not psec.is_empty() and bool(cfg.get_value(psec, "has_checkpoint", false)):
				var ppx := float(cfg.get_value(psec, "checkpoint_pos_x", 0.0))
				var ppy := float(cfg.get_value(psec, "checkpoint_pos_y", 0.0))
				var ppz := float(cfg.get_value(psec, "checkpoint_pos_z", 0.0))
				var pyaw := float(cfg.get_value(psec, "checkpoint_yaw", 0.0))
				if is_finite(ppx) and is_finite(ppy) and is_finite(ppz) and absf(ppx) < 4850.0 and absf(ppz) < 4850.0 and ppy > -5.0:
					return {"valid": true, "pos": Vector3(ppx, ppy, ppz), "yaw": pyaw}
	if current_profile != null and current_profile.has_checkpoint:
		var cp := current_profile.checkpoint_pos
		if is_finite(cp.x) and is_finite(cp.y) and is_finite(cp.z) and absf(cp.x) < 4850.0 and absf(cp.z) < 4850.0 and cp.y > -5.0:
			return {"valid": true, "pos": cp, "yaw": current_profile.checkpoint_yaw}
	var scfg := ConfigFile.new()
	if scfg.load(SLOTS_SAVE_PATH) == OK:
		for uname: String in candidates:
			var ssec := _find_section_case_insensitive(scfg, "slots_" + uname)
			if not ssec.is_empty():
				var parsed: Variant = JSON.parse_string(str(scfg.get_value(ssec, "items_json", "[]")))
				if parsed is Array and (parsed as Array).size() > 0:
					var arr := parsed as Array
					var a_idx := clampi(int(scfg.get_value(ssec, "active_index", 0)), 0, arr.size() - 1)
					var entry: Variant = arr[a_idx]
					if entry is Dictionary:
						var d := entry as Dictionary
						if bool(d.get("has_checkpoint", false)):
							var spx := float(d.get("checkpoint_pos_x", 0.0))
							var spy := float(d.get("checkpoint_pos_y", 0.0))
							var spz := float(d.get("checkpoint_pos_z", 0.0))
							var syaw := float(d.get("checkpoint_yaw", 0.0))
							if is_finite(spx) and is_finite(spy) and is_finite(spz) and absf(spx) < 4850.0 and absf(spz) < 4850.0 and spy > -5.0:
								return {"valid": true, "pos": Vector3(spx, spy, spz), "yaw": syaw}
	return {"valid": false}

func consume_post_update_flag() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_SAVE_PATH) != OK:
		return false
	var flag := bool(cfg.get_value("session", "post_update_flag", false))
	if flag:
		cfg.set_value("session", "post_update_flag", false)
		cfg.save(PROFILE_SAVE_PATH)
	return flag

func consume_auto_enter_world_after_update() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(PROFILE_SAVE_PATH) != OK:
		return false
	var flag := bool(cfg.get_value("session", "auto_enter_world_after_update", false))
	if flag:
		cfg.set_value("session", "auto_enter_world_after_update", false)
		# Biarkan last_update_username dibaca dulu oleh ensure_session_loaded_for_update()!
		cfg.save(PROFILE_SAVE_PATH)
	return flag
