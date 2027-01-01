extends Node

## Pengelola Sistem Roleplay: KTP Balaikota, Pekerjaan Utama (Polisi, Perawat, Mekanik
## butuh persetujuan Admin), Side Job (Bus, Sweeper, Pengangkut Sampah dengan delay 3 menit),
## Misi Tujuan Aktif, Bank/Tunai, Kunci/Kepemilikan Kendaraan Dealer, Properti, & Kontrol Admin.

signal economy_updated
signal ktp_updated
signal sim_updated
signal document_shared(doc_kind: String, doc_data: Dictionary, visibility: String, sender_name: String)
signal mission_updated(active: bool, title: String, target_pos: Vector3, reward: int)
signal mission_completed(title: String, reward: int)
signal vehicle_purchase_spawn_requested(vehicle_type: int)
signal vehicle_lock_changed(vehicle_type: int, is_locked: bool)
signal admin_all_vehicles_lock_requested(locked: bool)
signal duty_changed(job_id: String, on_duty: bool, uniform_id: String)
signal job_rejected(reason: String)
signal police_task_spawned(task_kind: String, target_pos: Vector3, reward: int, title: String)
signal bus_job_updated(state: Dictionary)
signal bus_job_failed(reason: String)
signal sweeper_job_updated(state: Dictionary)
signal sweeper_job_failed(reason: String)
signal vehicle_insurance_changed
signal vehicle_insurance_claim_spawn_requested(vehicle_type: int, depot_key: String)
signal garkot_storage_changed
signal garkot_vehicle_spawn_requested(vehicle_type: int, saved_hp: float, saved_fuel: float)

const SAVE_PATH := "user://roleplay_assets.cfg"
const SIDE_JOB_COOLDOWN_SEC := 180
const SIDE_JOB_FAIL_COOLDOWN_SEC := 30
const KTP_ADMIN_FEE := 25000
const MAX_INSURANCE_CLAIMS := 3

const MAIN_JOB_IDS: Array[String] = ["police", "medical", "mechanic"]
const SIDE_JOB_IDS: Array[String] = ["bus", "sweeper", "garbage"]
const SIM_TYPES: Array[String] = ["SIM A (Mobil)", "SIM C (Motor)", "SIM A & C (Mobil & Motor)"]

const JOBS: Array[Dictionary] = [
	{
		"id": "police",
		"title": "Polisi Patroli",
		"reward": 95000,
		"desc": "Patroli keamanan, tilang pelanggar lalin, & kejar kriminal. (Butuh Izin Admin)",
		"uniform": "police",
		"category": "main",
		"requires_approval": true,
		"cooldown_sec": 0,
	},
	{
		"id": "medical",
		"title": "Perawat Medis",
		"reward": 90000,
		"desc": "Dinas medis di RS Nusantara & tanggap darurat warga. (Butuh Izin Admin)",
		"uniform": "nurse",
		"category": "main",
		"requires_approval": true,
		"cooldown_sec": 0,
	},
	{
		"id": "mechanic",
		"title": "Mekanik Kota",
		"reward": 85000,
		"desc": "Servis & derek kendaraan warga di jalur kota & bengkel. (Butuh Izin Admin)",
		"uniform": "",
		"category": "main",
		"requires_approval": true,
		"cooldown_sec": 0,
	},
	{
		"id": "bus",
		"title": "Sopir Bus TransNusantara",
		"reward": 65000,
		"desc": "Side Job: Ambil bus di Parkiran Khusus Terminal Utara. 3 Rute (6/8/10 halte) • Upah Rp 65rb–130rb • Berhenti 30 dtk/halte.",
		"uniform": "",
		"category": "side",
		"requires_approval": false,
		"cooldown_sec": SIDE_JOB_COOLDOWN_SEC,
	},
	{
		"id": "sweeper",
		"title": "Petugas Sweeper",
		"reward": 45000,
		"desc": "Side Job: Ambil Sweeper di Depo Utara. 3 Rute (6/8/10 titik jalan) • Upah Rp 45rb–95rb • Tanpa halte & tanpa tunggu.",
		"uniform": "",
		"category": "side",
		"requires_approval": false,
		"cooldown_sec": SIDE_JOB_COOLDOWN_SEC,
	},
	{
		"id": "garbage",
		"title": "Pengangkut Sampah",
		"reward": 70000,
		"desc": "Side Job: Angkut sampah warga ke area industri timur. (Delay 3 mnt)",
		"uniform": "",
		"category": "side",
		"requires_approval": false,
		"cooldown_sec": SIDE_JOB_COOLDOWN_SEC,
	},
]

# Nilai "type" sesuai enum NusantaraVehicleSpecs.VehicleType:
# 0=SEDAN, 1=MPV, 2=SUV, 3=SPORTS, 4=PICKUP, 5=MOTORCYCLE, 6=BUS
const VEHICLE_CATALOG: Array[Dictionary] = [
	{"type": 5, "name": "Motor Street 250", "price": 150000},
	{"type": 0, "name": "Sedan Garuda S1", "price": 450000},
	{"type": 4, "name": "Pickup Niaga Jaya", "price": 550000},
	{"type": 1, "name": "MPV Nusantara Keluarga", "price": 650000},
	{"type": 2, "name": "SUV Bromo 4x4", "price": 850000},
	{"type": 6, "name": "Bus TransNusantara", "price": 1100000},
	{"type": 3, "name": "Nissan GT-R R35", "price": 1500000},
]

const HOUSE_CATALOG: Array[Dictionary] = [
	{"id": "house_res", "name": "Rumah Tipe 45 Residensial", "price": 800000, "pos": Vector3(-216, 0, -68)},
	{"id": "villa_kemang", "name": "Villa Tropis Nusantara", "price": 1800000, "pos": Vector3(-240, 0, 14)},
	{"id": "penthouse_beach", "name": "Kamar Resort Pantai Garuda", "price": 2400000, "pos": Vector3(-52, 0, 142)},
]

const MISSION_WAYPOINTS: Array[Dictionary] = [
	{"label": "Mall Plaza Downtown", "pos": Vector3(-24, 0, 52)},
	{"label": "Komplek Residensial", "pos": Vector3(-200, 0, -20)},
	{"label": "Gudang Pelabuhan Industri", "pos": Vector3(205, 0, -20)},
	{"label": "Hotel Pantai Coastal", "pos": Vector3(-20, 0, 144)},
	{"label": "Desa Countryside", "pos": Vector3(0, 0, -205)},
]

const SIDE_JOB_WAYPOINTS: Dictionary = {
	"bus": [
		{"label": "Halte Mall Plaza Downtown", "pos": Vector3(-18, 0, 46)},
		{"label": "Halte Rumah Sakit Nusantara", "pos": Vector3(68, 0, 26)},
		{"label": "Halte Pantai Garuda", "pos": Vector3(-16, 0, 134)},
		{"label": "Halte Balaikota Utara", "pos": Vector3(14, 0, -90)},
	],
	"sweeper": [
		{"label": "Boulevard Highway Tengah", "pos": Vector3(4, 0, -34)},
		{"label": "Jalan Utama Residensial", "pos": Vector3(-160, 0, -16)},
		{"label": "Bundaran Pesisir Selatan", "pos": Vector3(22, 0, 128)},
		{"label": "Akses Kawasan Industri", "pos": Vector3(146, 0, -18)},
	],
	"garbage": [
		{"label": "TPS Komplek Residensial", "pos": Vector3(-208, 0, -36)},
		{"label": "TPS Belakang Mall Downtown", "pos": Vector3(-36, 0, 36)},
		{"label": "TPS Area Pasar Desa", "pos": Vector3(18, 0, -196)},
		{"label": "TPS Pengolahan Industri", "pos": Vector3(208, 0, -22)},
	],
}

const POLICE_TICKET_SPOTS: Array[Dictionary] = [
	{"label": "Simpang Highway Utara", "pos": Vector3(3.8, 0.06, -48.0), "yaw": PI},
	{"label": "Depan Mall Plaza Selatan", "pos": Vector3(-3.8, 0.06, 46.0), "yaw": 0.0},
	{"label": "Jalur Boulevard Pesisir", "pos": Vector3(42.0, 0.06, 149.2), "yaw": PI * 0.5},
	{"label": "Jembatan Kanal Barat", "pos": Vector3(-112.0, 0.06, -16.2), "yaw": PI * 0.5},
]

const POLICE_ARREST_SPOTS: Array[Dictionary] = [
	{"label": "Gang Belakang Mall Downtown", "pos": Vector3(-38.0, 0.10, 36.0)},
	{"label": "Dermaga Gudang Industri", "pos": Vector3(194.0, 0.10, 18.0)},
	{"label": "Taman Barat Residensial", "pos": Vector3(-184.0, 0.10, -40.0)},
	{"label": "Area Parkir Pantai Timur", "pos": Vector3(34.0, 0.10, 134.0)},
]

var owned_vehicles: Array[int] = []
var owned_vehicle_locks: Dictionary = {}
var owned_vehicle_plates: Dictionary = {}
var vehicle_insured_status: Dictionary = {}
var vehicle_insurance_claims: Dictionary = {}
var vehicle_insurance_reason: Dictionary = {}
var vehicle_insurance_depot: Dictionary = {}
var vehicle_insurance_expired: Dictionary = {}
var garkot_stored_status: Dictionary = {}
var garkot_stored_depot: Dictionary = {}
var garkot_stored_hp: Dictionary = {}
var garkot_stored_fuel: Dictionary = {}
var owned_houses: Array[String] = []
var side_job_cooldowns: Dictionary = {}
var active_mission: Dictionary = {}
var active_job_id: String = ""
var is_on_duty: bool = false
var active_uniform: String = ""
var shared_documents: Array[Dictionary] = []
var bus_job_state: Dictionary = {}
var sweeper_job_state: Dictionary = {}

func _ready() -> void:
	load_assets()
	GameManager.session_changed.connect(func(_ok: bool) -> void:
		_reset_duty_state_on_session()
		load_assets()
	)
	NetworkManager.shared_document_received.connect(_on_network_document_received)

func _on_network_document_received(doc_kind: String, doc_data: Dictionary, visibility: String, sender_name: String) -> void:
	if visibility == "POLICE_ONLY" and not is_police_officer():
		return
	var entry := {
		"doc_kind": doc_kind,
		"doc_data": doc_data.duplicate(true),
		"visibility": visibility,
		"sender_name": sender_name,
		"timestamp": _format_now_short(),
	}
	shared_documents.push_front(entry)
	while shared_documents.size() > 16:
		shared_documents.pop_back()
	emit_signal("document_shared", doc_kind, doc_data, visibility, sender_name)

func _reset_duty_state_on_session() -> void:
	active_job_id = ""
	is_on_duty = false
	active_uniform = ""
	active_mission.clear()
	bus_job_state.clear()
	sweeper_job_state.clear()
	shared_documents.clear()
	if GameManager.current_profile != null and not GameManager.current_profile.has_ktp:
		GameManager.current_profile.job_title = "Warga Baru"
	elif GameManager.current_profile != null:
		GameManager.current_profile.job_title = "Warga Sipil"
	emit_signal("duty_changed", "", false, "")
	emit_signal("mission_updated", false, "", Vector3.ZERO, 0)
	emit_signal("bus_job_updated", {})
	emit_signal("sweeper_job_updated", {})
	emit_signal("ktp_updated")

# ===================== KTP & STATISTIK WARGA =====================

func has_ktp() -> bool:
	if GameManager.is_admin_session():
		return true
	var p := GameManager.current_profile
	return p != null and p.has_ktp

func issue_ktp(birth_place: String, birth_date: String, address: String) -> Dictionary:
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil karakter belum aktif."}
	if p.has_ktp:
		return {"ok": false, "error": "Anda sudah memiliki KTP aktif (NIK: %s)." % p.ktp_nik}
	var bp := birth_place.strip_edges()
	var bd := birth_date.strip_edges()
	var addr := address.strip_edges()
	if bp.length() < 2 or bd.length() < 4 or addr.length() < 4:
		return {"ok": false, "error": "Lengkapi Tempat Lahir, Tanggal Lahir, dan Alamat domisili."}
	if not GameManager.is_admin_session():
		if p.cash >= KTP_ADMIN_FEE:
			p.cash -= KTP_ADMIN_FEE
		elif p.bank_balance >= KTP_ADMIN_FEE:
			p.bank_balance -= KTP_ADMIN_FEE
		else:
			return {"ok": false, "error": "Biaya administrasi KTP %s tidak mencukupi." % GameManager.format_rupiah(KTP_ADMIN_FEE)}
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	p.has_ktp = true
	p.ktp_nik = "3174%04d%04d%04d" % [rng.randi_range(1000, 9999), rng.randi_range(1000, 9999), rng.randi_range(1000, 9999)]
	p.ktp_birth_place = bp
	p.ktp_birth_date = bd
	p.ktp_address = addr
	if p.job_title == "Warga Baru":
		p.job_title = "Warga Sipil"
	GameManager.save_profile()
	emit_signal("ktp_updated")
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "nik": p.ktp_nik}

func admin_grant_ktp() -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	p.has_ktp = true
	if p.ktp_nik.is_empty():
		p.ktp_nik = "3174000000000001"
	if p.ktp_birth_place.is_empty():
		p.ktp_birth_place = "Nusantara"
	if p.ktp_birth_date.is_empty():
		p.ktp_birth_date = "01-01-1995"
	if p.ktp_address.is_empty():
		p.ktp_address = "Balaikota Nusantara"
	GameManager.save_profile()
	emit_signal("ktp_updated")
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func admin_reset_ktp() -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	p.has_ktp = false
	p.ktp_nik = ""
	p.ktp_birth_place = ""
	p.ktp_birth_date = ""
	p.ktp_address = ""
	GameManager.save_profile()
	emit_signal("ktp_updated")
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

# ===================== SIM (SURAT IZIN MENGEMUDI) & BERBAGI DOKUMEN =====================

func is_police_officer() -> bool:
	var p := GameManager.current_profile
	if p == null:
		return false
	if GameManager.is_admin_session():
		return true
	if p.approved_jobs.has("police"):
		return true
	return is_on_duty and active_job_id == "police"

func is_medical_on_duty() -> bool:
	return is_on_duty and active_job_id == "medical"

func has_sim() -> bool:
	var p := GameManager.current_profile
	return p != null and p.has_sim

func _format_now_short() -> String:
	var dt := Time.get_datetime_dict_from_system()
	return "%02d-%02d-%04d" % [int(dt["day"]), int(dt["month"]), int(dt["year"])]

func _format_expiry_plus_years(years: int) -> String:
	var dt := Time.get_datetime_dict_from_system()
	var target_year := int(dt["year"]) + years
	var month := int(dt["month"])
	var day := int(dt["day"])
	var is_leap := (target_year % 4 == 0 and target_year % 100 != 0) or (target_year % 400 == 0)
	if month == 2 and day == 29 and not is_leap:
		day = 28
	return "%02d-%02d-%04d" % [day, month, target_year]

func _generate_sim_number() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var dt := Time.get_datetime_dict_from_system()
	return "SIM-%04d-%04d-%04d" % [int(dt["year"]), rng.randi_range(1000, 9999), rng.randi_range(1000, 9999)]

func request_sim(sim_types_label: String) -> Dictionary:
	if not has_ktp():
		return {"ok": false, "error": "Warga wajib membuat KTP di Balaikota terlebih dahulu sebelum mengajukan SIM!"}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil karakter belum aktif."}
	if p.has_sim:
		return {"ok": false, "error": "Anda sudah memiliki SIM aktif (%s)." % p.sim_number}
	var clean_types := sim_types_label.strip_edges()
	if clean_types.is_empty():
		clean_types = SIM_TYPES[0]
	p.sim_pending = true
	p.sim_pending_types = clean_types
	GameManager.save_profile()
	emit_signal("sim_updated")
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func police_issue_sim_to_username(target_username: String, sim_types_label: String) -> Dictionary:
	if not is_police_officer():
		return {"ok": false, "error": "Akses ditolak. Hanya Anggota Polisi yang dapat menerbitkan SIM!"}
	var officer_name := GameManager.current_profile.character_name if GameManager.current_profile != null else "Petugas Polres"
	var clean_target := target_username.strip_edges()
	if clean_target.is_empty() and GameManager.current_profile != null:
		clean_target = GameManager.current_profile.username
	if clean_target.is_empty():
		return {"ok": false, "error": "Warga tujuan tidak valid."}
	var records := GameManager.get_local_citizen_records()
	var found_rec: Dictionary = {}
	for r: Dictionary in records:
		if str(r["username"]) == clean_target:
			found_rec = r
			break
	if not found_rec.is_empty() and not bool(found_rec.get("has_ktp", false)):
		return {"ok": false, "error": "Warga ini belum memiliki KTP! Wajib buat KTP di Balaikota terlebih dahulu."}
	var clean_types := sim_types_label.strip_edges()
	if clean_types.is_empty():
		clean_types = SIM_TYPES[0]
	var sim_num := _generate_sim_number()
	var sim_payload := {
		"has_sim": true,
		"sim_number": sim_num,
		"sim_types": clean_types,
		"sim_issued_by": officer_name,
		"sim_issued_at": _format_now_short(),
		"sim_expires_at": _format_expiry_plus_years(5),
		"sim_pending": false,
		"sim_pending_types": "",
	}
	var ok := GameManager.update_user_sim_record(clean_target, sim_payload)
	if not ok:
		return {"ok": false, "error": "Gagal menerbitkan SIM untuk warga tersebut."}
	emit_signal("sim_updated")
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "sim_number": sim_num, "sim_types": clean_types}

func police_revoke_sim_for_username(target_username: String) -> Dictionary:
	if not is_police_officer():
		return {"ok": false, "error": "Akses ditolak. Hanya Anggota Polisi yang dapat mencabut SIM!"}
	var clean_target := target_username.strip_edges()
	if clean_target.is_empty():
		return {"ok": false, "error": "Warga tujuan tidak valid."}
	var sim_payload := {
		"has_sim": false,
		"sim_number": "",
		"sim_types": "",
		"sim_issued_by": "",
		"sim_issued_at": "",
		"sim_expires_at": "",
		"sim_pending": false,
		"sim_pending_types": "",
	}
	var ok := GameManager.update_user_sim_record(clean_target, sim_payload)
	if not ok:
		return {"ok": false, "error": "Gagal mencabut SIM."}
	emit_signal("sim_updated")
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func build_ktp_card_data() -> Dictionary:
	var p := GameManager.current_profile
	if p == null or not p.has_ktp:
		return {}
	return {
		"doc_kind": "ktp",
		"name": p.character_name,
		"nik": p.ktp_nik,
		"gender": p.gender,
		"birth_place": p.ktp_birth_place,
		"birth_date": p.ktp_birth_date,
		"address": p.ktp_address,
		"job": p.job_title,
		"status": "WARGA NEGARA NUSANTARA",
		"issued_by": "Balaikota Nusantara",
		"validity": "SEUMUR HIDUP",
	}

func build_sim_card_data() -> Dictionary:
	var p := GameManager.current_profile
	if p == null or not p.has_sim:
		return {}
	return {
		"doc_kind": "sim",
		"name": p.character_name,
		"sim_number": p.sim_number,
		"sim_types": p.sim_types,
		"gender": p.gender,
		"birth_place": p.ktp_birth_place,
		"birth_date": p.ktp_birth_date,
		"address": p.ktp_address,
		"issued_by": p.sim_issued_by if not p.sim_issued_by.is_empty() else "Satlantas Polres Nusantara",
		"issued_at": p.sim_issued_at,
		"validity": p.sim_expires_at if not p.sim_expires_at.is_empty() else _format_expiry_plus_years(5),
		"status": "AKTIF — RESMI POLRES",
	}

func get_visible_shared_documents() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var can_see_sim := is_police_officer()
	for entry: Dictionary in shared_documents:
		var vis := str(entry.get("visibility", "ALL"))
		if vis == "POLICE_ONLY" and not can_see_sim:
			continue
		out.append(entry)
	return out

func share_ktp_to_all() -> Dictionary:
	var data := build_ktp_card_data()
	if data.is_empty():
		return {"ok": false, "error": "Anda belum memiliki KTP. Buat KTP di Balaikota terlebih dahulu!"}
	NetworkManager.broadcast_document("ktp", data, "ALL")
	return {"ok": true, "error": ""}

func share_sim_to_police() -> Dictionary:
	var data := build_sim_card_data()
	if data.is_empty():
		return {"ok": false, "error": "Anda belum memiliki SIM. Ajukan SIM di Kantor Polisi!"}
	NetworkManager.broadcast_document("sim", data, "POLICE_ONLY")
	return {"ok": true, "error": ""}

# ===================== PERSETUJUAN PEKERJAAN UTAMA =====================

func is_main_job(job_id: String) -> bool:
	return MAIN_JOB_IDS.has(job_id)

func is_side_job(job_id: String) -> bool:
	return SIDE_JOB_IDS.has(job_id)

func is_job_approved(job_id: String) -> bool:
	if not is_main_job(job_id):
		return true
	if GameManager.is_admin_session():
		return true
	var p := GameManager.current_profile
	return p != null and p.approved_jobs.has(job_id)

func is_job_pending(job_id: String) -> bool:
	var p := GameManager.current_profile
	return p != null and p.pending_jobs.has(job_id)

func apply_for_main_job(job_id: String) -> Dictionary:
	if not is_main_job(job_id):
		return {"ok": false, "error": "Bukan pekerjaan utama."}
	if not has_ktp():
		return {"ok": false, "error": "Warga baru wajib membuat KTP di Balaikota terlebih dahulu!"}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	if p.approved_jobs.has(job_id):
		return {"ok": false, "error": "Pekerjaan ini sudah disetujui Admin."}
	if p.pending_jobs.has(job_id):
		return {"ok": false, "error": "Pengajuan Anda sedang menunggu persetujuan Admin."}
	p.pending_jobs.append(job_id)
	GameManager.save_profile()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func admin_approve_job(job_id: String) -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin yang bisa menyetujui pekerjaan utama."}
	var p := GameManager.current_profile
	if p == null or not is_main_job(job_id):
		return {"ok": false, "error": "Job tidak valid."}
	if not p.approved_jobs.has(job_id):
		p.approved_jobs.append(job_id)
	p.pending_jobs.erase(job_id)
	GameManager.save_profile()
	NetworkManager.sync_police_status()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func admin_revoke_job(job_id: String) -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	var p := GameManager.current_profile
	if p == null or not is_main_job(job_id):
		return {"ok": false, "error": "Job tidak valid."}
	p.approved_jobs.erase(job_id)
	p.pending_jobs.erase(job_id)
	if active_job_id == job_id:
		off_duty()
	GameManager.save_profile()
	NetworkManager.sync_police_status()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

# ===================== COOLDOWN SIDE JOB =====================

func get_side_job_cooldown_remaining(job_id: String) -> int:
	if not is_side_job(job_id):
		return 0
	var now: int = int(Time.get_unix_time_from_system())
	var ready_at: int = int(side_job_cooldowns.get(job_id, 0))
	return maxi(0, ready_at - now)

func format_cooldown(seconds_left: int) -> String:
	var s := maxi(0, seconds_left)
	var m := int(s / 60)
	var rem := s % 60
	return "%02d:%02d" % [m, rem]

func admin_reset_side_job_cooldowns() -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	side_job_cooldowns.clear()
	save_assets()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

# ===================== DUTY & MISI =====================

func get_uniform_for_job(job_id: String) -> String:
	var j := _find_job(job_id)
	return str(j.get("uniform", ""))

func get_active_job_title() -> String:
	if active_job_id.is_empty():
		return "Warga Sipil" if has_ktp() else "Warga Baru"
	var j := _find_job(active_job_id)
	return str(j.get("title", "Warga Sipil"))

func can_take_job(job_id: String) -> Dictionary:
	if not has_ktp():
		return {"ok": false, "error": "Warga baru wajib membuat KTP di Balaikota Nusantara terlebih dahulu!"}
	if is_main_job(job_id) and not is_job_approved(job_id):
		return {"ok": false, "error": "Pekerjaan utama ini hanya bisa diakses setelah disetujui Admin!"}
	if is_side_job(job_id):
		var cd := get_side_job_cooldown_remaining(job_id)
		if cd > 0:
			return {"ok": false, "error": "Side job masih jeda/cooldown (%s lagi)." % format_cooldown(cd)}
	if is_on_duty and not active_job_id.is_empty() and active_job_id != job_id:
		var msg := "Anda masih On Duty sebagai %s. Silakan Off Duty dulu (1 karakter hanya 1 pekerjaan)." % get_active_job_title()
		return {"ok": false, "error": msg}
	return {"ok": true, "error": ""}

func enter_duty(job_id: String) -> Dictionary:
	var chk := can_take_job(job_id)
	if not bool(chk["ok"]):
		emit_signal("job_rejected", str(chk["error"]))
		return chk
	var job := _find_job(job_id)
	if job.is_empty():
		return {"ok": false, "error": "Pekerjaan tidak ditemukan."}
	active_job_id = job_id
	is_on_duty = true
	active_uniform = str(job.get("uniform", ""))
	if job_id != "bus" and not bus_job_state.is_empty():
		bus_job_state.clear()
		emit_signal("bus_job_updated", {})
	if job_id != "sweeper" and not sweeper_job_state.is_empty():
		sweeper_job_state.clear()
		emit_signal("sweeper_job_updated", {})
	if GameManager.current_profile != null:
		GameManager.current_profile.job_title = str(job["title"]) + " [ON DUTY]"
		GameManager.save_profile()
	emit_signal("duty_changed", active_job_id, true, active_uniform)
	NetworkManager.sync_police_status()
	NetworkManager.sync_medical_status()
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "uniform": active_uniform}

func off_duty() -> void:
	if not is_on_duty and active_job_id.is_empty() and bus_job_state.is_empty() and sweeper_job_state.is_empty():
		return
	active_job_id = ""
	is_on_duty = false
	active_uniform = ""
	active_mission.clear()
	bus_job_state.clear()
	sweeper_job_state.clear()
	if GameManager.current_profile != null:
		GameManager.current_profile.job_title = "Warga Sipil" if has_ktp() else "Warga Baru"
		GameManager.save_profile()
	emit_signal("mission_updated", false, "", Vector3.ZERO, 0)
	emit_signal("bus_job_updated", {})
	emit_signal("sweeper_job_updated", {})
	emit_signal("duty_changed", "", false, "")
	NetworkManager.sync_police_status()
	NetworkManager.sync_medical_status()
	emit_signal("economy_updated")

func toggle_duty(job_id: String) -> Dictionary:
	if is_on_duty and active_job_id == job_id:
		off_duty()
		return {"ok": true, "on_duty": false, "uniform": "", "error": ""}
	var res := enter_duty(job_id)
	if bool(res["ok"]):
		res["on_duty"] = true
	return res

func start_job(job_id: String) -> Dictionary:
	if job_id == "bus":
		return prepare_bus_route_pickup("route_1")
	if job_id == "sweeper":
		return prepare_sweeper_route_pickup("sw_route_1")
	var duty_res := enter_duty(job_id)
	if not bool(duty_res["ok"]):
		return duty_res
	var job := _find_job(job_id)
	if job.is_empty():
		return {"ok": false, "error": "Pekerjaan tidak ditemukan."}

	if job_id == "police":
		return start_police_task("patrol")

	var wp_list: Array = MISSION_WAYPOINTS
	if SIDE_JOB_WAYPOINTS.has(job_id):
		var side_wps: Variant = SIDE_JOB_WAYPOINTS[job_id]
		if side_wps is Array and not (side_wps as Array).is_empty():
			wp_list = side_wps as Array
	if wp_list.is_empty():
		return {"ok": false, "error": "Rute misi belum tersedia."}
	var wp: Dictionary = wp_list[randi() % wp_list.size()] as Dictionary
	active_mission = {
		"job_id": job_id,
		"task_kind": "side" if is_side_job(job_id) else "standard",
		"title": "%s → %s" % [str(job["title"]), str(wp["label"])],
		"target_pos": wp["pos"],
		"reward": int(job["reward"]),
	}
	emit_signal("economy_updated")
	emit_signal("mission_updated", true, str(active_mission["title"]), active_mission["target_pos"] as Vector3, int(active_mission["reward"]))
	return {"ok": true, "error": ""}

# ===================== SIDE JOB BUS 3 RUTE (PARKIRAN KHUSUS TERMINAL) =====================

func is_bus_job_active() -> bool:
	return str(bus_job_state.get("status", "")) == "active"

func is_bus_job_pending_pickup() -> bool:
	return str(bus_job_state.get("status", "")) == "pending_pickup"

func prepare_bus_route_pickup(route_id: String) -> Dictionary:
	var chk := can_take_job("bus")
	if not bool(chk["ok"]):
		emit_signal("job_rejected", str(chk["error"]))
		return chk
	var r_data := NusantaraMapData.find_bus_route(route_id)
	if r_data.is_empty():
		return {"ok": false, "error": "Rute bus tidak ditemukan."}
	var bay_num: int = int(r_data["bay"])
	var bay_pos: Vector3 = r_data["bay_center"] as Vector3
	var r_name: String = str(r_data["short_name"])
	var reward: int = int(r_data["reward"])
	if not sweeper_job_state.is_empty():
		sweeper_job_state.clear()
		emit_signal("sweeper_job_updated", {})
	bus_job_state = {
		"status": "pending_pickup",
		"route_id": route_id,
		"bay": bay_num,
		"route_name": str(r_data["name"]),
		"short_name": r_name,
		"reward": reward,
		"color": r_data["color"] as Color,
		"target_pos": bay_pos,
		"current_label": "Ambil Bus di Parkiran Halte Terminal %d" % bay_num,
		"stop_index": 0,
		"total_stops": (r_data["stops"] as Array).size() + 1,
		"countdown": NusantaraMapData.BUS_STOP_DURATION_SEC,
		"waiting_at_stop": false,
		"left_zone_warning": false,
	}
	active_mission = {
		"job_id": "bus",
		"task_kind": "bus_pickup",
		"title": "Ambil Bus %s di Halte Terminal %d" % [r_name, bay_num],
		"target_pos": bay_pos,
		"reward": reward,
	}
	emit_signal("bus_job_updated", bus_job_state.duplicate(true))
	emit_signal("mission_updated", true, str(active_mission["title"]), bay_pos, reward)
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "bay": bay_num, "route_name": r_name}

func start_bus_route_with_bus(route_id: String) -> Dictionary:
	var duty_res := enter_duty("bus")
	if not bool(duty_res["ok"]):
		return duty_res
	var r_data := NusantaraMapData.find_bus_route(route_id)
	if r_data.is_empty():
		off_duty()
		return {"ok": false, "error": "Rute bus tidak ditemukan."}
	var stops: Array = r_data["stops"] as Array
	var first_stop: Dictionary = stops[0] as Dictionary
	var first_pos: Vector3 = first_stop["pos"] as Vector3
	var first_lbl: String = str(first_stop["label"])
	var reward: int = int(r_data["reward"])
	var total_stops: int = stops.size() + 1
	bus_job_state = {
		"status": "active",
		"route_id": route_id,
		"bay": int(r_data["bay"]),
		"route_name": str(r_data["name"]),
		"short_name": str(r_data["short_name"]),
		"reward": reward,
		"color": r_data["color"] as Color,
		"stops": stops.duplicate(true),
		"return_pos": r_data["return_pos"] as Vector3,
		"return_label": str(r_data["return_label"]),
		"stop_index": 0,
		"total_stops": total_stops,
		"target_pos": first_pos,
		"current_label": first_lbl,
		"countdown": NusantaraMapData.BUS_STOP_DURATION_SEC,
		"waiting_at_stop": false,
		"left_zone_warning": false,
	}
	active_mission = {
		"job_id": "bus",
		"task_kind": "bus_route",
		"title": "%s • %s (1/%d)" % [str(r_data["short_name"]), first_lbl, total_stops],
		"target_pos": first_pos,
		"reward": reward,
	}
	emit_signal("bus_job_updated", bus_job_state.duplicate(true))
	emit_signal("mission_updated", true, str(active_mission["title"]), first_pos, reward)
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "route_name": str(r_data["name"]), "reward": reward}

func update_bus_countdown(remaining: float, waiting: bool, warned: bool) -> void:
	if not is_bus_job_active():
		return
	bus_job_state["countdown"] = maxf(0.0, remaining)
	bus_job_state["waiting_at_stop"] = waiting
	bus_job_state["left_zone_warning"] = warned
	emit_signal("bus_job_updated", bus_job_state.duplicate(true))

func advance_bus_stop() -> bool:
	## Mengembalikan true bila rute selesai seluruhnya (kembali ke halte terminal asal).
	if not is_bus_job_active():
		return false
	var stops: Array = bus_job_state.get("stops", []) as Array
	var next_idx: int = int(bus_job_state.get("stop_index", 0)) + 1
	var total_stops: int = stops.size() + 1
	if next_idx >= total_stops:
		complete_active_mission()
		return true

	var next_pos: Vector3
	var next_lbl: String
	if next_idx < stops.size():
		var sd: Dictionary = stops[next_idx] as Dictionary
		next_pos = sd["pos"] as Vector3
		next_lbl = str(sd["label"])
	else:
		next_pos = bus_job_state["return_pos"] as Vector3
		next_lbl = str(bus_job_state["return_label"]) + " (Akhir)"

	bus_job_state["stop_index"] = next_idx
	bus_job_state["target_pos"] = next_pos
	bus_job_state["current_label"] = next_lbl
	bus_job_state["countdown"] = NusantaraMapData.BUS_STOP_DURATION_SEC
	bus_job_state["waiting_at_stop"] = false
	bus_job_state["left_zone_warning"] = false

	var r_short := str(bus_job_state.get("short_name", "Bus"))
	active_mission["title"] = "%s • %s (%d/%d)" % [r_short, next_lbl, next_idx + 1, total_stops]
	active_mission["target_pos"] = next_pos
	emit_signal("bus_job_updated", bus_job_state.duplicate(true))
	emit_signal("mission_updated", true, str(active_mission["title"]), next_pos, int(bus_job_state["reward"]))
	return false

func fail_bus_job(reason: String) -> void:
	if bus_job_state.is_empty():
		return
	bus_job_state.clear()
	active_mission.clear()
	active_job_id = ""
	is_on_duty = false
	active_uniform = ""
	side_job_cooldowns["bus"] = int(Time.get_unix_time_from_system()) + SIDE_JOB_FAIL_COOLDOWN_SEC
	save_assets()
	if GameManager.current_profile != null:
		GameManager.current_profile.job_title = "Warga Sipil" if has_ktp() else "Warga Baru"
		GameManager.save_profile()
	emit_signal("bus_job_updated", {})
	emit_signal("mission_updated", false, "", Vector3.ZERO, 0)
	emit_signal("duty_changed", "", false, "")
	emit_signal("bus_job_failed", reason)
	emit_signal("economy_updated")

# ===================== SIDE JOB SWEEPER 3 RUTE (TANPA HALTE & TANPA HITUNG MUNDUR) =====================

func is_sweeper_job_active() -> bool:
	return str(sweeper_job_state.get("status", "")) == "active"

func is_sweeper_job_pending_pickup() -> bool:
	return str(sweeper_job_state.get("status", "")) == "pending_pickup"

func prepare_sweeper_route_pickup(route_id: String) -> Dictionary:
	var chk := can_take_job("sweeper")
	if not bool(chk["ok"]):
		emit_signal("job_rejected", str(chk["error"]))
		return chk
	var r_data := NusantaraMapData.find_sweeper_route(route_id)
	if r_data.is_empty():
		return {"ok": false, "error": "Rute sweeper tidak ditemukan."}
	var bay_num: int = int(r_data["bay"])
	var bay_pos: Vector3 = r_data["bay_center"] as Vector3
	var r_name: String = str(r_data["short_name"])
	var reward: int = int(r_data["reward"])
	if not bus_job_state.is_empty():
		bus_job_state.clear()
		emit_signal("bus_job_updated", {})
	var shuffled_stops: Array = (r_data["stops"] as Array).duplicate(true)
	shuffled_stops.shuffle()
	sweeper_job_state = {
		"status": "pending_pickup",
		"route_id": route_id,
		"bay": bay_num,
		"route_name": str(r_data["name"]),
		"short_name": r_name,
		"reward": reward,
		"color": r_data["color"] as Color,
		"stops": shuffled_stops,
		"return_pos": r_data["return_pos"] as Vector3,
		"return_label": str(r_data["return_label"]),
		"target_pos": bay_pos,
		"current_label": "Ambil Sweeper di Parkiran Jalur %d" % bay_num,
		"stop_index": 0,
		"total_stops": shuffled_stops.size() + 1,
	}
	active_mission = {
		"job_id": "sweeper",
		"task_kind": "sweeper_pickup",
		"title": "Ambil Sweeper %s di Depo Jalur %d" % [r_name, bay_num],
		"target_pos": bay_pos,
		"reward": reward,
	}
	emit_signal("sweeper_job_updated", sweeper_job_state.duplicate(true))
	emit_signal("mission_updated", true, str(active_mission["title"]), bay_pos, reward)
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "bay": bay_num, "route_name": r_name}

func start_sweeper_route_with_vehicle(route_id: String) -> Dictionary:
	var reuse_shuffled: Array = []
	if is_sweeper_job_pending_pickup() and str(sweeper_job_state.get("route_id", "")) == route_id:
		var cand: Variant = sweeper_job_state.get("stops", [])
		if cand is Array and not (cand as Array).is_empty():
			reuse_shuffled = (cand as Array).duplicate(true)
	var duty_res := enter_duty("sweeper")
	if not bool(duty_res["ok"]):
		return duty_res
	var r_data := NusantaraMapData.find_sweeper_route(route_id)
	if r_data.is_empty():
		off_duty()
		return {"ok": false, "error": "Rute sweeper tidak ditemukan."}
	var stops: Array = reuse_shuffled if not reuse_shuffled.is_empty() else (r_data["stops"] as Array).duplicate(true)
	if reuse_shuffled.is_empty():
		stops.shuffle()
	var first_stop: Dictionary = stops[0] as Dictionary
	var first_pos: Vector3 = first_stop["pos"] as Vector3
	var first_lbl: String = str(first_stop["label"])
	var reward: int = int(r_data["reward"])
	var total_stops: int = stops.size() + 1
	sweeper_job_state = {
		"status": "active",
		"route_id": route_id,
		"bay": int(r_data["bay"]),
		"route_name": str(r_data["name"]),
		"short_name": str(r_data["short_name"]),
		"reward": reward,
		"color": r_data["color"] as Color,
		"stops": stops,
		"return_pos": r_data["return_pos"] as Vector3,
		"return_label": str(r_data["return_label"]),
		"stop_index": 0,
		"total_stops": total_stops,
		"target_pos": first_pos,
		"current_label": first_lbl,
	}
	active_mission = {
		"job_id": "sweeper",
		"task_kind": "sweeper_route",
		"title": "%s • %s (1/%d)" % [str(r_data["short_name"]), first_lbl, total_stops],
		"target_pos": first_pos,
		"reward": reward,
	}
	emit_signal("sweeper_job_updated", sweeper_job_state.duplicate(true))
	emit_signal("mission_updated", true, str(active_mission["title"]), first_pos, reward)
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "route_name": str(r_data["name"]), "reward": reward}

func advance_sweeper_checkpoint() -> bool:
	## Mengembalikan true bila seluruh titik jalan & kembali ke depo telah selesai.
	if not is_sweeper_job_active():
		return false
	var stops: Array = sweeper_job_state.get("stops", []) as Array
	var next_idx: int = int(sweeper_job_state.get("stop_index", 0)) + 1
	var total_stops: int = stops.size() + 1
	if next_idx >= total_stops:
		complete_active_mission()
		return true

	var next_pos: Vector3
	var next_lbl: String
	if next_idx < stops.size():
		var sd: Dictionary = stops[next_idx] as Dictionary
		next_pos = sd["pos"] as Vector3
		next_lbl = str(sd["label"])
	else:
		next_pos = sweeper_job_state["return_pos"] as Vector3
		next_lbl = str(sweeper_job_state["return_label"]) + " (Akhir)"

	sweeper_job_state["stop_index"] = next_idx
	sweeper_job_state["target_pos"] = next_pos
	sweeper_job_state["current_label"] = next_lbl

	var r_short := str(sweeper_job_state.get("short_name", "Sweeper"))
	active_mission["title"] = "%s • %s (%d/%d)" % [r_short, next_lbl, next_idx + 1, total_stops]
	active_mission["target_pos"] = next_pos
	emit_signal("sweeper_job_updated", sweeper_job_state.duplicate(true))
	emit_signal("mission_updated", true, str(active_mission["title"]), next_pos, int(sweeper_job_state["reward"]))
	return false

func fail_sweeper_job(reason: String) -> void:
	if sweeper_job_state.is_empty():
		return
	sweeper_job_state.clear()
	active_mission.clear()
	active_job_id = ""
	is_on_duty = false
	active_uniform = ""
	side_job_cooldowns["sweeper"] = int(Time.get_unix_time_from_system()) + SIDE_JOB_FAIL_COOLDOWN_SEC
	save_assets()
	if GameManager.current_profile != null:
		GameManager.current_profile.job_title = "Warga Sipil" if has_ktp() else "Warga Baru"
		GameManager.save_profile()
	emit_signal("sweeper_job_updated", {})
	emit_signal("mission_updated", false, "", Vector3.ZERO, 0)
	emit_signal("duty_changed", "", false, "")
	emit_signal("sweeper_job_failed", reason)
	emit_signal("economy_updated")

func start_police_task(task_kind: String) -> Dictionary:
	var duty_res := enter_duty("police")
	if not bool(duty_res["ok"]):
		return duty_res

	var title := "Patroli Polisi"
	var reward := 95000
	var target_pos := Vector3.ZERO
	if task_kind == "ticket":
		var spot: Dictionary = POLICE_TICKET_SPOTS[randi() % POLICE_TICKET_SPOTS.size()]
		title = "Tilang Pelanggar → " + str(spot["label"])
		target_pos = spot["pos"] as Vector3
		reward = 125000
		active_mission = {
			"job_id": "police",
			"task_kind": "ticket",
			"title": title,
			"target_pos": target_pos,
			"yaw": float(spot.get("yaw", 0.0)),
			"reward": reward,
		}
		emit_signal("police_task_spawned", "ticket", target_pos, reward, title)
	elif task_kind == "arrest":
		var spot: Dictionary = POLICE_ARREST_SPOTS[randi() % POLICE_ARREST_SPOTS.size()]
		title = "Tangkap Kriminal → " + str(spot["label"])
		target_pos = spot["pos"] as Vector3
		reward = 165000
		active_mission = {
			"job_id": "police",
			"task_kind": "arrest",
			"title": title,
			"target_pos": target_pos,
			"reward": reward,
		}
		emit_signal("police_task_spawned", "arrest", target_pos, reward, title)
	else:
		var wp: Dictionary = MISSION_WAYPOINTS[randi() % MISSION_WAYPOINTS.size()]
		title = "Patroli Polisi → " + str(wp["label"])
		target_pos = wp["pos"] as Vector3
		reward = 95000
		active_mission = {
			"job_id": "police",
			"task_kind": "patrol",
			"title": title,
			"target_pos": target_pos,
			"reward": reward,
		}

	emit_signal("economy_updated")
	emit_signal("mission_updated", true, title, target_pos, reward)
	return {"ok": true, "error": ""}

func complete_active_mission() -> void:
	if active_mission.is_empty():
		return
	var title := str(active_mission["title"])
	var reward := int(active_mission["reward"])
	var job_id := str(active_mission.get("job_id", ""))
	active_mission.clear()
	if job_id == "bus":
		bus_job_state.clear()
		emit_signal("bus_job_updated", {})
	if job_id == "sweeper":
		sweeper_job_state.clear()
		emit_signal("sweeper_job_updated", {})
	if is_side_job(job_id):
		var ready_at: int = int(Time.get_unix_time_from_system()) + SIDE_JOB_COOLDOWN_SEC
		side_job_cooldowns[job_id] = ready_at
		active_job_id = ""
		is_on_duty = false
		active_uniform = ""
		if GameManager.current_profile != null:
			GameManager.current_profile.job_title = "Warga Sipil" if has_ktp() else "Warga Baru"
		save_assets()
		emit_signal("duty_changed", "", false, "")
	if GameManager.current_profile != null:
		GameManager.current_profile.cash += reward
		GameManager.current_profile.level += 1
		GameManager.save_profile()
	emit_signal("mission_updated", false, "", Vector3.ZERO, 0)
	emit_signal("mission_completed", title, reward)
	emit_signal("economy_updated")

# ===================== BANK, TOKO, & KEUANGAN =====================

func deposit_to_bank(amount: int) -> Dictionary:
	var p := GameManager.current_profile
	if p == null or amount <= 0 or p.cash < amount:
		return {"ok": false, "error": "Saldo tunai tidak mencukupi."}
	p.cash -= amount
	p.bank_balance += amount
	GameManager.save_profile()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func withdraw_from_bank(amount: int) -> Dictionary:
	var p := GameManager.current_profile
	if p == null or amount <= 0 or p.bank_balance < amount:
		return {"ok": false, "error": "Saldo bank tidak mencukupi."}
	p.bank_balance -= amount
	p.cash += amount
	GameManager.save_profile()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func admin_adjust_money(cash_delta: int, bank_delta: int) -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	p.cash = maxi(0, p.cash + cash_delta)
	p.bank_balance = maxi(0, p.bank_balance + bank_delta)
	GameManager.save_profile()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func admin_reset_money() -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	p.cash = 500000
	p.bank_balance = 2500000
	GameManager.save_profile()
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func buy_shop_item(item_id: String) -> Dictionary:
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	for item: Dictionary in InventoryManager.SHOP_ITEMS:
		if str(item["id"]) == item_id:
			var price := int(item["price"])
			if p.cash < price:
				return {"ok": false, "error": "Uang tunai kurang (%s)." % GameManager.format_rupiah(price)}
			p.cash -= price
			InventoryManager.add_item(item_id, 1)
			GameManager.save_profile()
			emit_signal("economy_updated")
			return {"ok": true, "error": ""}
	return {"ok": false, "error": "Barang tidak ditemukan."}

func owns_wardrobe_item(category: String, idx: int) -> bool:
	return WardrobeCatalog.is_owned(GameManager.current_profile, category, idx)

func _category_to_profile_field(category: String) -> String:
	match category:
		"hair_style":
			return "hair_style_index"
		"hair_color":
			return "hair_color_index"
		"shirt_style":
			return "shirt_style_index"
		"shirt_color":
			return "shirt_color_index"
		"pants_style":
			return "pants_style_index"
		"pants_color":
			return "pants_color_index"
		"shoe_style":
			return "shoe_style_index"
		"shoe_color":
			return "shoe_color_index"
		"glasses":
			return "glasses_index"
		"hat":
			return "hat_index"
		"bag":
			return "bag_index"
		_:
			return ""

func equip_owned_wardrobe_item(category: String, idx: int, from_clothing_shop: bool = false) -> Dictionary:
	if not from_clothing_shop:
		return {"ok": false, "error": "Penampilan hanya bisa diubah di Toko Pakaian!"}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	if not WardrobeCatalog.is_owned(p, category, idx):
		return {"ok": false, "error": "Item belum dimiliki. Beli terlebih dahulu di meja kasir."}
	var field := _category_to_profile_field(category)
	if field.is_empty():
		return {"ok": false, "error": "Kategori tidak valid."}
	var ok := GameManager.update_character_wardrobe({field: idx}, true)
	if not ok:
		return {"ok": false, "error": "Gagal mengganti penampilan."}
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func buy_wardrobe_item(category: String, idx: int, equip_now: bool = false) -> Dictionary:
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	if WardrobeCatalog.is_owned(p, category, idx):
		if equip_now:
			return equip_owned_wardrobe_item(category, idx, true)
		return {"ok": true, "error": "", "already_owned": true}
	var price := WardrobeCatalog.get_price(category, idx)
	if price > 0:
		if p.cash >= price:
			p.cash -= price
		elif p.bank_balance >= price:
			p.bank_balance -= price
		else:
			return {"ok": false, "error": "Saldo Tunai/Bank kurang (%s)." % GameManager.format_rupiah(price)}
	WardrobeCatalog.add_owned(p, category, idx)
	if equip_now:
		var field := _category_to_profile_field(category)
		if not field.is_empty():
			GameManager.update_character_wardrobe({field: idx}, true)
	else:
		GameManager.save_profile()
		GameManager.emit_signal("profile_updated", p)
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "price": price}

# ===================== KENDARAAN DEALER & SISTEM KUNCI =====================

func buy_or_spawn_vehicle(v_type: int) -> Dictionary:
	if is_vehicle_in_insurance(v_type):
		var depot_lbl := get_insurance_depot_name(get_vehicle_insurance_depot(v_type))
		var fee_txt := GameManager.format_rupiah(get_insurance_fee(v_type))
		var left := get_insurance_claims_remaining(v_type)
		return {"ok": false, "error": "Kendaraan berada di %s (%s)! Datangi kantor asuransi untuk klaim (biaya %s, sisa %d/%d)." % [depot_lbl, get_vehicle_insurance_reason(v_type), fee_txt, left, MAX_INSURANCE_CLAIMS]}
	if owned_vehicles.has(v_type):
		if is_vehicle_in_garkot(v_type):
			var g_name := get_garkot_name(get_vehicle_garkot_depot(v_type))
			return {"ok": false, "error": "Kendaraan sedang tersimpan di %s! Datangi Garkot lalu tekan Klakson [H] untuk mengambil." % g_name}
		emit_signal("vehicle_purchase_spawn_requested", v_type)
		return {"ok": true, "error": "", "spawned": true}
	if not has_ktp():
		return {"ok": false, "error": "Wajib membuat KTP di Balaikota sebelum membeli kendaraan di Dealer!"}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	for v: Dictionary in VEHICLE_CATALOG:
		if int(v["type"]) == v_type:
			var price := int(v["price"])
			var paid := false
			if p.cash >= price:
				p.cash -= price
				paid = true
			elif p.bank_balance >= price:
				p.bank_balance -= price
				paid = true
			if not paid:
				return {"ok": false, "error": "Saldo Tunai/Bank kurang (%s)." % GameManager.format_rupiah(price)}
			owned_vehicles.append(v_type)
			var key := str(v_type)
			owned_vehicle_locks[key] = false
			owned_vehicle_plates[key] = _generate_plate()
			vehicle_insured_status.erase(key)
			vehicle_insurance_claims[key] = 0
			vehicle_insurance_reason.erase(key)
			vehicle_insurance_depot.erase(key)
			vehicle_insurance_expired.erase(key)
			garkot_stored_status.erase(key)
			garkot_stored_depot.erase(key)
			garkot_stored_hp.erase(key)
			garkot_stored_fuel.erase(key)
			save_assets()
			GameManager.save_profile()
			emit_signal("vehicle_insurance_changed")
			emit_signal("garkot_storage_changed")
			emit_signal("economy_updated")
			emit_signal("vehicle_purchase_spawn_requested", v_type)
			return {"ok": true, "error": "", "spawned": true, "plate": str(owned_vehicle_plates[key])}
	return {"ok": false, "error": "Kendaraan tidak ditemukan."}

# ===================== ASURANSI KENDARAAN (MAKS. 3 KLAIM / KENDARAAN) =====================

func get_insurance_fee(v_type: int) -> int:
	for v: Dictionary in VEHICLE_CATALOG:
		if int(v["type"]) == v_type:
			var raw_fee: int = int(round(float(v["price"]) * 0.10 / 5000.0)) * 5000
			return maxi(15000, raw_fee)
	return 25000

func get_insurance_claims_used(v_type: int) -> int:
	return clampi(int(vehicle_insurance_claims.get(str(v_type), 0)), 0, MAX_INSURANCE_CLAIMS)

func get_insurance_claims_remaining(v_type: int) -> int:
	return maxi(0, MAX_INSURANCE_CLAIMS - get_insurance_claims_used(v_type))

func is_vehicle_in_insurance(v_type: int) -> bool:
	return bool(vehicle_insured_status.get(str(v_type), false))

func is_vehicle_insurance_expired(v_type: int) -> bool:
	return bool(vehicle_insurance_expired.get(str(v_type), false))

func get_vehicle_insurance_reason(v_type: int) -> String:
	return str(vehicle_insurance_reason.get(str(v_type), "rusak berat"))

func get_vehicle_insurance_depot(v_type: int) -> String:
	return str(vehicle_insurance_depot.get(str(v_type), "hutan"))

func get_insurance_depot_name(depot_key: String) -> String:
	return "Asuransi Kota Gurun" if depot_key == "gurun" else "Asuransi Kota Hutan"

func get_nearest_insurance_depot(world_pos: Vector3) -> String:
	var hutan_pos: Vector3 = NusantaraWorldRegions.INSURANCE_DEPOTS["hutan"]["office_pos"] as Vector3
	var gurun_pos: Vector3 = NusantaraWorldRegions.INSURANCE_DEPOTS["gurun"]["office_pos"] as Vector3
	return "gurun" if world_pos.distance_squared_to(gurun_pos) < world_pos.distance_squared_to(hutan_pos) else "hutan"

func send_vehicle_to_insurance(v_type: int, reason: String, world_pos: Vector3) -> Dictionary:
	var key := str(v_type)
	var depot := get_nearest_insurance_depot(world_pos)
	var depot_name := get_insurance_depot_name(depot)
	var used := get_insurance_claims_used(v_type)
	var v_name := get_vehicle_name(v_type)
	var plate := get_owned_vehicle_plate(v_type)

	if used >= MAX_INSURANCE_CLAIMS:
		vehicle_insured_status[key] = false
		vehicle_insurance_expired[key] = true
		vehicle_insurance_reason[key] = reason
		vehicle_insurance_depot[key] = depot
		owned_vehicles.erase(v_type)
		save_assets()
		emit_signal("vehicle_insurance_changed")
		emit_signal("economy_updated")
		return {
			"ok": false,
			"expired": true,
			"depot": depot,
			"depot_name": depot_name,
			"used": used,
			"remaining": 0,
			"name": v_name,
			"plate": plate,
		}

	vehicle_insured_status[key] = true
	vehicle_insurance_expired.erase(key)
	vehicle_insurance_reason[key] = reason
	vehicle_insurance_depot[key] = depot
	save_assets()
	emit_signal("vehicle_insurance_changed")
	emit_signal("economy_updated")
	return {
		"ok": true,
		"expired": false,
		"depot": depot,
		"depot_name": depot_name,
		"used": used,
		"remaining": MAX_INSURANCE_CLAIMS - used,
		"fee": get_insurance_fee(v_type),
		"name": v_name,
		"plate": plate,
	}

func claim_insured_vehicle(v_type: int, depot_key: String) -> Dictionary:
	var key := str(v_type)
	if is_vehicle_insurance_expired(v_type):
		return {"ok": false, "error": "Batas klaim asuransi (3/3) kendaraan ini telah habis! Kendaraan hangus permanen."}
	if not is_vehicle_in_insurance(v_type):
		return {"ok": false, "error": "Kendaraan ini tidak sedang berada di asuransi."}
	var used := get_insurance_claims_used(v_type)
	if used >= MAX_INSURANCE_CLAIMS:
		vehicle_insured_status[key] = false
		vehicle_insurance_expired[key] = true
		owned_vehicles.erase(v_type)
		save_assets()
		emit_signal("vehicle_insurance_changed")
		emit_signal("economy_updated")
		return {"ok": false, "error": "Kuota klaim asuransi (3/3) sudah habis!"}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	var fee := get_insurance_fee(v_type)
	if not GameManager.is_admin_session():
		if p.cash >= fee:
			p.cash -= fee
		elif p.bank_balance >= fee:
			p.bank_balance -= fee
		else:
			return {"ok": false, "error": "Saldo Tunai/Bank kurang (%s) untuk biaya klaim asuransi." % GameManager.format_rupiah(fee)}
	used += 1
	vehicle_insurance_claims[key] = used
	vehicle_insured_status.erase(key)
	vehicle_insurance_reason.erase(key)
	vehicle_insurance_depot.erase(key)
	if not owned_vehicles.has(v_type):
		owned_vehicles.append(v_type)
	owned_vehicle_locks[key] = false
	save_assets()
	GameManager.save_profile()
	emit_signal("vehicle_insurance_changed")
	emit_signal("economy_updated")
	emit_signal("vehicle_insurance_claim_spawn_requested", v_type, depot_key)
	return {
		"ok": true,
		"error": "",
		"fee": fee,
		"used": used,
		"remaining": MAX_INSURANCE_CLAIMS - used,
		"depot_name": get_insurance_depot_name(depot_key),
		"name": get_vehicle_name(v_type),
	}

func get_insurance_summary_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for v_type: int in owned_vehicles:
		seen[v_type] = true
	for k: Variant in vehicle_insured_status.keys():
		if bool(vehicle_insured_status[k]):
			seen[int(k)] = true
	for k: Variant in vehicle_insurance_expired.keys():
		if bool(vehicle_insurance_expired[k]):
			seen[int(k)] = true
	for v: Dictionary in VEHICLE_CATALOG:
		var vt := int(v["type"])
		if not seen.has(vt):
			continue
		var used := get_insurance_claims_used(vt)
		out.append({
			"type": vt,
			"name": str(v["name"]),
			"plate": str(owned_vehicle_plates.get(str(vt), "B 0000 NR")),
			"in_insurance": is_vehicle_in_insurance(vt),
			"expired": is_vehicle_insurance_expired(vt),
			"reason": get_vehicle_insurance_reason(vt),
			"depot": get_vehicle_insurance_depot(vt),
			"depot_name": get_insurance_depot_name(get_vehicle_insurance_depot(vt)),
			"claims_used": used,
			"claims_remaining": maxi(0, MAX_INSURANCE_CLAIMS - used),
			"fee": get_insurance_fee(vt),
		})
	return out

# ===================== GARKOT (GARASI KOTA) =====================

func get_garkot_name(garkot_key: String) -> String:
	var info: Dictionary = NusantaraWorldRegions.GARKOT_LOTS.get(garkot_key, NusantaraWorldRegions.GARKOT_LOTS["pusat"])
	return str(info.get("name", "Garkot Kota Besar"))

func is_vehicle_in_garkot(v_type: int) -> bool:
	return bool(garkot_stored_status.get(str(v_type), false))

func get_vehicle_garkot_depot(v_type: int) -> String:
	return str(garkot_stored_depot.get(str(v_type), "pusat"))

func get_vehicle_garkot_hp(v_type: int) -> float:
	return clampf(float(garkot_stored_hp.get(str(v_type), 100.0)), 1.0, 100.0)

func get_vehicle_garkot_fuel(v_type: int) -> float:
	return clampf(float(garkot_stored_fuel.get(str(v_type), 100.0)), 0.0, 100.0)

func store_vehicle_in_garkot(v_type: int, garkot_key: String, hp: float, fuel: float) -> Dictionary:
	var key := str(v_type)
	if not owned_vehicles.has(v_type) and not GameManager.is_admin_session():
		return {"ok": false, "error": "Kendaraan ini bukan milik pribadi Anda."}
	if is_vehicle_in_insurance(v_type):
		return {"ok": false, "error": "Kendaraan sedang di Asuransi."}
	var valid_key := garkot_key if NusantaraWorldRegions.GARKOT_LOTS.has(garkot_key) else "pusat"
	garkot_stored_status[key] = true
	garkot_stored_depot[key] = valid_key
	garkot_stored_hp[key] = clampf(hp, 5.0, 100.0)
	garkot_stored_fuel[key] = clampf(fuel, 0.0, 100.0)
	save_assets()
	emit_signal("garkot_storage_changed")
	emit_signal("economy_updated")
	return {
		"ok": true,
		"name": get_vehicle_name(v_type),
		"plate": get_owned_vehicle_plate(v_type),
		"depot_name": get_garkot_name(valid_key),
		"hp": roundi(float(garkot_stored_hp[key])),
		"fuel": roundi(float(garkot_stored_fuel[key])),
	}

func retrieve_vehicle_from_garkot(v_type: int) -> Dictionary:
	var key := str(v_type)
	if is_vehicle_in_insurance(v_type):
		return {"ok": false, "error": "Kendaraan berada di Asuransi! Klaim terlebih dahulu."}
	if not owned_vehicles.has(v_type) and not GameManager.is_admin_session():
		return {"ok": false, "error": "Kendaraan tidak ditemukan di garasi Anda."}
	if not is_vehicle_in_garkot(v_type):
		return {"ok": false, "error": "Kendaraan ini sedang tidak tersimpan di Garkot."}
	var saved_hp := get_vehicle_garkot_hp(v_type)
	var saved_fuel := get_vehicle_garkot_fuel(v_type)
	garkot_stored_status.erase(key)
	garkot_stored_depot.erase(key)
	garkot_stored_hp.erase(key)
	garkot_stored_fuel.erase(key)
	owned_vehicle_locks[key] = false
	save_assets()
	emit_signal("garkot_storage_changed")
	emit_signal("economy_updated")
	emit_signal("garkot_vehicle_spawn_requested", v_type, saved_hp, saved_fuel)
	return {
		"ok": true,
		"name": get_vehicle_name(v_type),
		"plate": get_owned_vehicle_plate(v_type),
		"hp": roundi(saved_hp),
		"fuel": roundi(saved_fuel),
	}

func get_garkot_summary_list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for v_type: int in owned_vehicles:
		seen[v_type] = true
	for k: Variant in vehicle_insured_status.keys():
		if bool(vehicle_insured_status[k]):
			seen[int(k)] = true
	for k: Variant in vehicle_insurance_expired.keys():
		if bool(vehicle_insurance_expired[k]):
			seen[int(k)] = true
	for v: Dictionary in VEHICLE_CATALOG:
		var vt := int(v["type"])
		if not seen.has(vt):
			continue
		var in_ins := is_vehicle_in_insurance(vt)
		var expired := is_vehicle_insurance_expired(vt)
		var in_gk := is_vehicle_in_garkot(vt) and not in_ins and not expired
		var dep_key := get_vehicle_garkot_depot(vt)
		var ins_dep_key := get_vehicle_insurance_depot(vt)
		var used := get_insurance_claims_used(vt)
		out.append({
			"type": vt,
			"name": str(v["name"]),
			"plate": str(owned_vehicle_plates.get(str(vt), "B 0000 NR")),
			"in_garkot": in_gk,
			"depot_key": dep_key if in_gk else "",
			"in_insurance": in_ins or expired,
			"expired": expired,
			"ins_depot_key": ins_dep_key,
			"reason": get_vehicle_insurance_reason(vt),
			"fee": get_insurance_fee(vt),
			"claims_used": used,
			"claims_remaining": maxi(0, MAX_INSURANCE_CLAIMS - used),
			"depot_name": get_garkot_name(dep_key) if in_gk else (get_insurance_depot_name(ins_dep_key) if (in_ins or expired) else "Di Luar"),
			"hp": roundi(get_vehicle_garkot_hp(vt)) if in_gk else 100,
			"fuel": roundi(get_vehicle_garkot_fuel(vt)) if in_gk else 100,
		})
	return out

func is_owned_vehicle_locked(v_type: int) -> bool:
	return bool(owned_vehicle_locks.get(str(v_type), false))

func set_owned_vehicle_locked(v_type: int, locked: bool) -> Dictionary:
	if not owned_vehicles.has(v_type) and not GameManager.is_admin_session():
		return {"ok": false, "error": "Anda tidak memiliki kendaraan ini."}
	owned_vehicle_locks[str(v_type)] = locked
	save_assets()
	emit_signal("vehicle_lock_changed", v_type, locked)
	emit_signal("economy_updated")
	return {"ok": true, "error": "", "locked": locked}

func toggle_owned_vehicle_lock(v_type: int) -> Dictionary:
	return set_owned_vehicle_locked(v_type, not is_owned_vehicle_locked(v_type))

func get_owned_vehicle_plate(v_type: int) -> String:
	var key := str(v_type)
	if not owned_vehicle_plates.has(key) and owned_vehicles.has(v_type):
		owned_vehicle_plates[key] = _generate_plate()
		save_assets()
	return str(owned_vehicle_plates.get(key, "B 0000 NR"))

func admin_set_all_vehicles_locked(locked: bool) -> Dictionary:
	if not GameManager.is_admin_session():
		return {"ok": false, "error": "Akses ditolak. Hanya Admin."}
	for v_type: int in owned_vehicles:
		owned_vehicle_locks[str(v_type)] = locked
	save_assets()
	emit_signal("admin_all_vehicles_lock_requested", locked)
	emit_signal("economy_updated")
	return {"ok": true, "error": ""}

func _generate_plate() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var letters := "ABCDEFGHJKLMNPQRSTUVWX"
	var l1: String = letters[rng.randi_range(0, letters.length() - 1)]
	var l2: String = letters[rng.randi_range(0, letters.length() - 1)]
	return "B %d %s%s" % [rng.randi_range(1000, 9999), l1, l2]

func buy_house(house_id: String) -> Dictionary:
	if owned_houses.has(house_id):
		return {"ok": false, "error": "Properti sudah Anda miliki."}
	var p := GameManager.current_profile
	if p == null:
		return {"ok": false, "error": "Profil belum aktif."}
	for h: Dictionary in HOUSE_CATALOG:
		if str(h["id"]) == house_id:
			var price := int(h["price"])
			if p.bank_balance >= price:
				p.bank_balance -= price
			elif p.cash >= price:
				p.cash -= price
			else:
				return {"ok": false, "error": "Saldo Tunai/Bank kurang (%s)." % GameManager.format_rupiah(price)}
			owned_houses.append(house_id)
			save_assets()
			GameManager.save_profile()
			emit_signal("economy_updated")
			return {"ok": true, "error": ""}
	return {"ok": false, "error": "Properti tidak ditemukan."}

func get_vehicle_name(v_type: int) -> String:
	for v: Dictionary in VEHICLE_CATALOG:
		if int(v["type"]) == v_type:
			return str(v["name"])
	return "Kendaraan #%d" % v_type

func _find_job(job_id: String) -> Dictionary:
	for j: Dictionary in JOBS:
		if str(j["id"]) == job_id:
			return j
	return {}

func get_dirty_money() -> int:
	if GameManager.current_profile == null:
		return 0
	return maxi(0, GameManager.current_profile.dirty_money)

func add_dirty_money(amount: int) -> bool:
	if GameManager.current_profile == null or amount <= 0:
		return false
	GameManager.current_profile.dirty_money = maxi(0, GameManager.current_profile.dirty_money + amount)
	GameManager.save_profile()
	emit_signal("economy_updated")
	return true

func launder_dirty_money(amount: int, fee_rate: float = 0.15) -> Dictionary:
	if GameManager.current_profile == null:
		return {"ok": false, "error": "Profil tidak ditemukan."}
	var available := maxi(0, GameManager.current_profile.dirty_money)
	var clean_amt := mini(maxi(0, amount), available)
	if clean_amt <= 0:
		return {"ok": false, "error": "Tidak ada uang merah untuk dicuci."}
	var safe_fee := clampf(fee_rate, 0.0, 0.5)
	var fee := roundi(float(clean_amt) * safe_fee)
	var received := maxi(0, clean_amt - fee)
	GameManager.current_profile.dirty_money -= clean_amt
	GameManager.current_profile.cash += received
	GameManager.save_profile()
	emit_signal("economy_updated")
	return {"ok": true, "laundered": clean_amt, "fee": fee, "received": received}

func get_family_name() -> String:
	if GameManager.current_profile == null:
		return "Non-Family"
	var fam := GameManager.current_profile.family_name.strip_edges()
	return fam if not fam.is_empty() else "Non-Family"

func set_family_name(new_family: String) -> void:
	if GameManager.current_profile == null:
		return
	var fam := new_family.strip_edges()
	GameManager.current_profile.family_name = fam if not fam.is_empty() else "Non-Family"
	GameManager.save_profile()
	emit_signal("economy_updated")

func save_assets() -> void:
	var uname := GameManager.current_profile.username if GameManager.current_profile != null else "default"
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value(uname, "vehicles", owned_vehicles)
	cfg.set_value(uname, "vehicle_locks", owned_vehicle_locks)
	cfg.set_value(uname, "vehicle_plates", owned_vehicle_plates)
	cfg.set_value(uname, "vehicle_insured_status", vehicle_insured_status)
	cfg.set_value(uname, "vehicle_insurance_claims", vehicle_insurance_claims)
	cfg.set_value(uname, "vehicle_insurance_reason", vehicle_insurance_reason)
	cfg.set_value(uname, "vehicle_insurance_depot", vehicle_insurance_depot)
	cfg.set_value(uname, "vehicle_insurance_expired", vehicle_insurance_expired)
	cfg.set_value(uname, "garkot_stored_status", garkot_stored_status)
	cfg.set_value(uname, "garkot_stored_depot", garkot_stored_depot)
	cfg.set_value(uname, "garkot_stored_hp", garkot_stored_hp)
	cfg.set_value(uname, "garkot_stored_fuel", garkot_stored_fuel)
	cfg.set_value(uname, "houses", owned_houses)
	cfg.set_value(uname, "side_job_cooldowns", side_job_cooldowns)
	cfg.save(SAVE_PATH)

func load_assets() -> void:
	var uname := GameManager.current_profile.username if GameManager.current_profile != null else "default"
	var cfg := ConfigFile.new()
	owned_vehicles.clear()
	owned_vehicle_locks.clear()
	owned_vehicle_plates.clear()
	vehicle_insured_status.clear()
	vehicle_insurance_claims.clear()
	vehicle_insurance_reason.clear()
	vehicle_insurance_depot.clear()
	vehicle_insurance_expired.clear()
	garkot_stored_status.clear()
	garkot_stored_depot.clear()
	garkot_stored_hp.clear()
	garkot_stored_fuel.clear()
	owned_houses.clear()
	side_job_cooldowns.clear()
	if cfg.load(SAVE_PATH) == OK:
		var v_arr: Variant = cfg.get_value(uname, "vehicles", [])
		if v_arr is Array:
			for v: Variant in v_arr:
				owned_vehicles.append(int(v))
		var vl: Variant = cfg.get_value(uname, "vehicle_locks", {})
		if vl is Dictionary:
			owned_vehicle_locks = vl.duplicate()
		var vp: Variant = cfg.get_value(uname, "vehicle_plates", {})
		if vp is Dictionary:
			owned_vehicle_plates = vp.duplicate()
		var vi_st: Variant = cfg.get_value(uname, "vehicle_insured_status", {})
		if vi_st is Dictionary:
			vehicle_insured_status = vi_st.duplicate()
		var vi_cl: Variant = cfg.get_value(uname, "vehicle_insurance_claims", {})
		if vi_cl is Dictionary:
			vehicle_insurance_claims = vi_cl.duplicate()
		var vi_rs: Variant = cfg.get_value(uname, "vehicle_insurance_reason", {})
		if vi_rs is Dictionary:
			vehicle_insurance_reason = vi_rs.duplicate()
		var vi_dp: Variant = cfg.get_value(uname, "vehicle_insurance_depot", {})
		if vi_dp is Dictionary:
			vehicle_insurance_depot = vi_dp.duplicate()
		var vi_ex: Variant = cfg.get_value(uname, "vehicle_insurance_expired", {})
		if vi_ex is Dictionary:
			vehicle_insurance_expired = vi_ex.duplicate()
		var gk_st: Variant = cfg.get_value(uname, "garkot_stored_status", {})
		if gk_st is Dictionary:
			garkot_stored_status = gk_st.duplicate()
		var gk_dp: Variant = cfg.get_value(uname, "garkot_stored_depot", {})
		if gk_dp is Dictionary:
			garkot_stored_depot = gk_dp.duplicate()
		var gk_hp: Variant = cfg.get_value(uname, "garkot_stored_hp", {})
		if gk_hp is Dictionary:
			garkot_stored_hp = gk_hp.duplicate()
		var gk_fl: Variant = cfg.get_value(uname, "garkot_stored_fuel", {})
		if gk_fl is Dictionary:
			garkot_stored_fuel = gk_fl.duplicate()
		var h_arr: Variant = cfg.get_value(uname, "houses", [])
		if h_arr is Array:
			for h: Variant in h_arr:
				owned_houses.append(str(h))
		var scd: Variant = cfg.get_value(uname, "side_job_cooldowns", {})
		if scd is Dictionary:
			side_job_cooldowns = scd.duplicate()
	emit_signal("vehicle_insurance_changed")
	emit_signal("garkot_storage_changed")
	emit_signal("economy_updated")
