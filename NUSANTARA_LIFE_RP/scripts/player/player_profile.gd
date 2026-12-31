class_name PlayerProfile
extends Resource

## Menyimpan data identitas, slot karakter, dan kustomisasi modular 7 kategori
## (rambut, baju, celana, sepatu, kacamata, topi, tas) untuk penyimpanan lokal & sinkronisasi server.

@export var account_id: String = ""
@export var slot_id: String = "slot_0"
@export var username: String = "Pemain"
@export var is_guest: bool = true
@export var character_name: String = "Raka Pratama"
@export var gender: String = "Pria"
@export var skin_tone_index: int = 1
@export var shirt_color_index: int = 0
@export var pants_color_index: int = 0
@export var hair_style_index: int = 0
@export var hair_color_index: int = 0
@export var shirt_style_index: int = 0
@export var pants_style_index: int = 0
@export var shoe_style_index: int = 0
@export var shoe_color_index: int = 0
@export var glasses_index: int = 0
@export var hat_index: int = 0
@export var bag_index: int = 0
@export var cash: int = 500000
@export var dirty_money: int = 0
@export var bank_balance: int = 2500000
@export var job_title: String = "Warga Baru"
@export var family_name: String = "Non-Family"
@export var level: int = 1
@export var health: float = 100.0
@export var armor: float = 100.0
@export var hunger: float = 100.0
@export var thirst: float = 100.0
@export var has_checkpoint: bool = false
@export var checkpoint_pos: Vector3 = Vector3.ZERO
@export var checkpoint_yaw: float = 0.0
@export var is_admin: bool = false
@export var has_ktp: bool = false
@export var ktp_nik: String = ""
@export var ktp_birth_place: String = ""
@export var ktp_birth_date: String = ""
@export var ktp_address: String = ""
@export var approved_jobs: Array[String] = []
@export var pending_jobs: Array[String] = []
@export var has_sim: bool = false
@export var sim_number: String = ""
@export var sim_types: String = ""
@export var sim_issued_by: String = ""
@export var sim_issued_at: String = ""
@export var sim_expires_at: String = ""
@export var sim_pending: bool = false
@export var sim_pending_types: String = ""
@export var owned_wardrobe: Array[String] = []
@export var appearance_locked: bool = true

static func create_guest() -> PlayerProfile:
	var profile := PlayerProfile.new()
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var suffix := rng.randi_range(1000, 9999)
	profile.account_id = "GUEST_%d" % suffix
	profile.slot_id = "slot_0"
	profile.username = "Tamu_%d" % suffix
	profile.is_guest = true
	profile.character_name = "Warga_%d" % suffix
	profile.cash = 500000
	profile.bank_balance = 2500000
	profile.job_title = "Warga Baru"
	profile.is_admin = false
	profile.has_ktp = false
	profile.ktp_nik = ""
	profile.ktp_birth_place = ""
	profile.ktp_birth_date = ""
	profile.ktp_address = ""
	profile.approved_jobs = []
	profile.pending_jobs = []
	profile.has_sim = false
	profile.sim_number = ""
	profile.sim_types = ""
	profile.sim_issued_by = ""
	profile.sim_issued_at = ""
	profile.sim_expires_at = ""
	profile.sim_pending = false
	profile.sim_pending_types = ""
	profile.owned_wardrobe = []
	profile.appearance_locked = true
	WardrobeCatalog.apply_starter_outfit_for_gender(profile, profile.gender)
	return profile

func duplicate_profile() -> PlayerProfile:
	var p := PlayerProfile.new()
	p.from_dict(to_dict())
	return p

func to_dict() -> Dictionary:
	return {
		"account_id": account_id,
		"slot_id": slot_id,
		"username": username,
		"is_guest": is_guest,
		"character_name": character_name,
		"gender": gender,
		"skin_tone_index": skin_tone_index,
		"shirt_color_index": shirt_color_index,
		"pants_color_index": pants_color_index,
		"hair_style_index": hair_style_index,
		"hair_color_index": hair_color_index,
		"shirt_style_index": shirt_style_index,
		"pants_style_index": pants_style_index,
		"shoe_style_index": shoe_style_index,
		"shoe_color_index": shoe_color_index,
		"glasses_index": glasses_index,
		"hat_index": hat_index,
		"bag_index": bag_index,
		"cash": cash,
		"bank_balance": bank_balance,
		"job_title": job_title,
		"level": level,
		"health": health,
		"armor": armor,
		"hunger": hunger,
		"thirst": thirst,
		"dirty_money": dirty_money,
		"family_name": family_name,
		"has_checkpoint": has_checkpoint,
		"checkpoint_pos_x": checkpoint_pos.x,
		"checkpoint_pos_y": checkpoint_pos.y,
		"checkpoint_pos_z": checkpoint_pos.z,
		"checkpoint_yaw": checkpoint_yaw,
		"is_admin": is_admin,
		"has_ktp": has_ktp,
		"ktp_nik": ktp_nik,
		"ktp_birth_place": ktp_birth_place,
		"ktp_birth_date": ktp_birth_date,
		"ktp_address": ktp_address,
		"approved_jobs": approved_jobs.duplicate(),
		"pending_jobs": pending_jobs.duplicate(),
		"has_sim": has_sim,
		"sim_number": sim_number,
		"sim_types": sim_types,
		"sim_issued_by": sim_issued_by,
		"sim_issued_at": sim_issued_at,
		"sim_expires_at": sim_expires_at,
		"sim_pending": sim_pending,
		"sim_pending_types": sim_pending_types,
		"owned_wardrobe": owned_wardrobe.duplicate(),
		"appearance_locked": appearance_locked,
	}

func from_dict(d: Dictionary) -> void:
	account_id = str(d.get("account_id", account_id))
	slot_id = str(d.get("slot_id", slot_id))
	username = str(d.get("username", username))
	is_guest = bool(d.get("is_guest", is_guest))
	character_name = str(d.get("character_name", character_name))
	gender = str(d.get("gender", gender))
	skin_tone_index = int(d.get("skin_tone_index", skin_tone_index))
	shirt_color_index = int(d.get("shirt_color_index", shirt_color_index))
	pants_color_index = int(d.get("pants_color_index", pants_color_index))
	hair_style_index = int(d.get("hair_style_index", hair_style_index))
	hair_color_index = int(d.get("hair_color_index", hair_color_index))
	shirt_style_index = int(d.get("shirt_style_index", shirt_style_index))
	pants_style_index = int(d.get("pants_style_index", pants_style_index))
	shoe_style_index = int(d.get("shoe_style_index", shoe_style_index))
	shoe_color_index = int(d.get("shoe_color_index", shoe_color_index))
	glasses_index = int(d.get("glasses_index", glasses_index))
	hat_index = int(d.get("hat_index", hat_index))
	bag_index = int(d.get("bag_index", bag_index))
	cash = int(d.get("cash", cash))
	dirty_money = maxi(0, int(d.get("dirty_money", dirty_money)))
	bank_balance = int(d.get("bank_balance", bank_balance))
	job_title = str(d.get("job_title", job_title))
	var fam_str := str(d.get("family_name", family_name)).strip_edges()
	family_name = fam_str if not fam_str.is_empty() else "Non-Family"
	level = int(d.get("level", level))
	health = float(d.get("health", health))
	armor = float(d.get("armor", armor))
	hunger = float(d.get("hunger", hunger))
	thirst = float(d.get("thirst", thirst))
	has_checkpoint = bool(d.get("has_checkpoint", has_checkpoint))
	checkpoint_pos = Vector3(
		float(d.get("checkpoint_pos_x", checkpoint_pos.x)),
		float(d.get("checkpoint_pos_y", checkpoint_pos.y)),
		float(d.get("checkpoint_pos_z", checkpoint_pos.z))
	)
	checkpoint_yaw = float(d.get("checkpoint_yaw", checkpoint_yaw))
	is_admin = bool(d.get("is_admin", is_admin))
	has_ktp = bool(d.get("has_ktp", has_ktp))
	ktp_nik = str(d.get("ktp_nik", ktp_nik))
	ktp_birth_place = str(d.get("ktp_birth_place", ktp_birth_place))
	ktp_birth_date = str(d.get("ktp_birth_date", ktp_birth_date))
	ktp_address = str(d.get("ktp_address", ktp_address))
	approved_jobs.clear()
	var aj: Variant = d.get("approved_jobs", [])
	if aj is Array:
		for entry: Variant in aj:
			approved_jobs.append(str(entry))
	pending_jobs.clear()
	var pj: Variant = d.get("pending_jobs", [])
	if pj is Array:
		for entry: Variant in pj:
			pending_jobs.append(str(entry))
	has_sim = bool(d.get("has_sim", has_sim))
	sim_number = str(d.get("sim_number", sim_number))
	sim_types = str(d.get("sim_types", sim_types))
	sim_issued_by = str(d.get("sim_issued_by", sim_issued_by))
	sim_issued_at = str(d.get("sim_issued_at", sim_issued_at))
	sim_expires_at = str(d.get("sim_expires_at", sim_expires_at))
	sim_pending = bool(d.get("sim_pending", sim_pending))
	sim_pending_types = str(d.get("sim_pending_types", sim_pending_types))
	owned_wardrobe.clear()
	var ow: Variant = d.get("owned_wardrobe", [])
	if ow is Array:
		for entry: Variant in ow:
			var k := str(entry)
			if not k.is_empty() and not owned_wardrobe.has(k):
				owned_wardrobe.append(k)
	appearance_locked = bool(d.get("appearance_locked", true))

