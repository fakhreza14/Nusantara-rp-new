extends Node

## Mengelola Inventory barang pemain (gaya FiveM 3-kolom), bobot tas, fast slots,
## item drop di tanah, foto item, pembelian di Toko, dan penyimpanan ke user://inventory.cfg.

signal inventory_changed
signal equipped_changed(item_id: String)

const SAVE_PATH := "user://inventory.cfg"
const MAX_WEIGHT_KG := 40.0
const FAST_SLOT_COUNT := 5
const POCKET_SLOT_COUNT := 5

const SHOP_ITEMS: Array[Dictionary] = [
	{"id": "water", "name": "Air Mineral Nusantara", "price": 10000, "desc": "Menambah +45 Haus (tidak menambah darah)."},
	{"id": "nasi_padang", "name": "Nasi Padang Komplit", "price": 35000, "desc": "Menambah +50 Lapar (tidak menambah darah)."},
	{"id": "jerrycan", "name": "Jerigen Minyak (BBM)", "price": 45000, "desc": "Mengisi +50% bahan bakar kendaraan terdekat."},
	{"id": "cigarette", "name": "Rokok Nusantara", "price": 18000, "desc": "Menambah +25 Darah Putih (Armor)."},
	{"id": "toolkit", "name": "Toolkit Mekanik", "price": 120000, "desc": "Memperbaiki kendaraan sebesar 50% dari kerusakan saat ini."},
	{"id": "bandage", "name": "Perban Medis Cepat", "price": 25000, "desc": "Memulihkan +25 Darah (HP)."},
	{"id": "medkit", "name": "Kotak P3K Medis", "price": 75000, "desc": "Memulihkan Darah (HP) hingga 100%."},
	{"id": "armor_vest", "name": "Rompi Pelindung (Darah Putih)", "price": 140000, "desc": "Mengisi penuh 100% Darah Putih / Armor."},
	{"id": "float_vest", "name": "Rompi Pelampung Pantai", "price": 95000, "desc": "Isi ulang oksigen penuh saat menyelam."},
	{"id": "wrench_rp", "name": "Kunci Inggris Baja", "price": 110000, "desc": "Alat bela diri & perlengkapan mekanik lapangan."},
	{"id": "radio", "name": "Radio Komunikasi (HT)", "price": 150000, "desc": "Alat komunikasi jarak jauh. Tahan tombol Radio untuk bicara ke sesama pemilik radio & karakter sekitar."},
]

const GUN_SHOP_ITEMS := [
	{"id": "pistol_9mm", "name": "Pistol 9mm Semi-Auto", "price": 350000, "qty": 1, "bonus_ammo": 15, "desc": "Senjata api pasar gelap lengkap dengan 15 peluru awal."},
	{"id": "ammo_9mm", "name": "Peluru 9mm (x15)", "price": 45000, "qty": 15, "bonus_ammo": 0, "desc": "Isi ulang satu magazen penuh 15 butir amunisi 9mm."},
	{"id": "armor_vest", "name": "Rompi Anti Peluru", "price": 140000, "qty": 1, "bonus_ammo": 0, "desc": "Mengisi penuh 100% Armor pelindung."},
	{"id": "bandage", "name": "Perban Medis Cepat", "price": 25000, "qty": 1, "bonus_ammo": 0, "desc": "Memulihkan +25 Darah (HP)."},
]

const ITEM_DEFS := {
	"unarmed": {
		"id": "unarmed",
		"name": "Tangan Kosong",
		"short": "TANGAN",
		"category": "Aksi Dasar",
		"desc": "Mode bebas tanpa membawa perlengkapan di tangan.",
		"consumable": false,
		"always_available": true,
		"icon": "fist",
		"weight": 0.0,
		"photo": "res://assets/textures/items/unarmed.png",
		"stat1_label": "KELINCAHAN",
		"stat1": 95,
		"stat2_label": "DAYA",
		"stat2": 40,
	},
	"water": {
		"id": "water",
		"name": "Air Mineral Nusantara",
		"short": "Air Mineral",
		"category": "Minuman",
		"desc": "Menghilangkan dahaga, menambah +45 Haus (tidak menambah darah).",
		"consumable": true,
		"always_available": false,
		"icon": "food",
		"weight": 0.50,
		"photo": "res://assets/textures/items/water.png",
		"stat1_label": "PULIH HAUS",
		"stat1": 45,
		"stat2_label": "SEGAR",
		"stat2": 85,
	},
	"nasi_padang": {
		"id": "nasi_padang",
		"name": "Nasi Padang Komplit",
		"short": "Nasi Padang",
		"category": "Makanan",
		"desc": "Hidangan mengenyangkan, menambah +50 Lapar (tidak menambah darah).",
		"consumable": true,
		"always_available": false,
		"icon": "food",
		"weight": 0.60,
		"photo": "res://assets/textures/items/nasi_padang.png",
		"stat1_label": "PULIH LAPAR",
		"stat1": 50,
		"stat2_label": "ENERGI",
		"stat2": 95,
	},
	"bandage": {
		"id": "bandage",
		"name": "Perban Medis Cepat",
		"short": "Perban",
		"category": "Medis P3K",
		"desc": "Balut luka ringan, memulihkan +25 Darah (HP).",
		"consumable": true,
		"always_available": false,
		"icon": "med",
		"weight": 0.15,
		"photo": "res://assets/textures/items/bandage.png",
		"stat1_label": "PULIH HP",
		"stat1": 40,
		"stat2_label": "CEPAT",
		"stat2": 90,
	},
	"medkit": {
		"id": "medkit",
		"name": "Kotak P3K Medis",
		"short": "Kotak P3K",
		"category": "Medis P3K",
		"desc": "Memulihkan Darah (HP) hingga 100% dan menyegarkan O2.",
		"consumable": true,
		"always_available": false,
		"icon": "med",
		"weight": 1.50,
		"photo": "res://assets/textures/items/medkit.png",
		"stat1_label": "PULIH HP",
		"stat1": 100,
		"stat2_label": "MEDIS",
		"stat2": 100,
	},
	"armor_vest": {
		"id": "armor_vest",
		"name": "Rompi Pelindung (Armor)",
		"short": "Rompi Armor",
		"category": "Pelindung",
		"desc": "Mengisi penuh 100% Bar Darah Putih / Armor pelindung.",
		"consumable": true,
		"always_available": false,
		"icon": "armor",
		"weight": 3.50,
		"photo": "res://assets/textures/items/armor_vest.png",
		"stat1_label": "PROTEKSI",
		"stat1": 100,
		"stat2_label": "KETAHANAN",
		"stat2": 92,
	},
	"float_vest": {
		"id": "float_vest",
		"name": "Rompi Pelampung Pantai",
		"short": "Pelampung",
		"category": "Pelindung",
		"desc": "Mengisi ulang 100% Oksigen air saat berenang & menyelam.",
		"consumable": true,
		"always_available": false,
		"icon": "armor",
		"weight": 1.80,
		"photo": "res://assets/textures/items/float_vest.png",
		"stat1_label": "OKSIGEN",
		"stat1": 100,
		"stat2_label": "APUNG",
		"stat2": 88,
	},
	"cigarette": {
		"id": "cigarette",
		"name": "Rokok Nusantara",
		"short": "Rokok",
		"category": "Konsumsi",
		"desc": "Menambah +25 Darah Putih / Armor untuk ketahanan tubuh.",
		"consumable": true,
		"always_available": false,
		"icon": "armor",
		"weight": 0.10,
		"photo": "res://assets/textures/items/cigarette.png",
		"stat1_label": "ARMOR +",
		"stat1": 25,
		"stat2_label": "RILEKS",
		"stat2": 82,
	},
	"jerrycan": {
		"id": "jerrycan",
		"name": "Jerigen Minyak (BBM)",
		"short": "Jerigen BBM",
		"category": "Bengkel & Alat",
		"desc": "Mengisi ulang +50% bahan bakar kendaraan di dekat Anda.",
		"consumable": true,
		"always_available": false,
		"icon": "tool",
		"weight": 5.00,
		"photo": "res://assets/textures/items/jerrycan.png",
		"stat1_label": "BBM +",
		"stat1": 50,
		"stat2_label": "PRAKTIS",
		"stat2": 95,
	},
	"toolkit": {
		"id": "toolkit",
		"name": "Toolkit Mekanik",
		"short": "Toolkit",
		"category": "Bengkel & Alat",
		"desc": "Memperbaiki kendaraan terdekat sebesar 50% dari kerusakan saat ini.",
		"consumable": true,
		"always_available": false,
		"icon": "tool",
		"weight": 2.50,
		"photo": "res://assets/textures/items/toolkit.png",
		"stat1_label": "SERVIS",
		"stat1": 50,
		"stat2_label": "EFISIENSI",
		"stat2": 86,
	},
	"flashlight": {
		"id": "flashlight",
		"name": "Senter Taktis RP",
		"short": "Senter",
		"category": "Bengkel & Alat",
		"desc": "Lampu senter genggam untuk patroli & eksplorasi malam.",
		"consumable": false,
		"always_available": false,
		"icon": "tool",
		"weight": 0.40,
		"photo": "res://assets/textures/items/flashlight.png",
		"stat1_label": "CAHAYA",
		"stat1": 85,
		"stat2_label": "BATERAI",
		"stat2": 100,
	},
	"wrench_rp": {
		"id": "wrench_rp",
		"name": "Kunci Inggris Baja",
		"short": "Kunci Baja",
		"category": "Alat Jarak Dekat",
		"desc": "Peralatan logam kokoh untuk mekanik & pertahanan RP.",
		"consumable": false,
		"always_available": false,
		"icon": "melee",
		"weight": 1.80,
		"photo": "res://assets/textures/items/wrench_rp.png",
		"stat1_label": "KEKUATAN",
		"stat1": 74,
		"stat2_label": "BERAT",
		"stat2": 62,
	},
	"pistol_9mm": {
		"id": "pistol_9mm",
		"name": "Pistol 9mm Pasar Gelap",
		"short": "Pistol 9mm",
		"category": "Senjata Api",
		"desc": "Pistol semi-otomatis ilegal dari Kota Oasis (Gurun). Gunakan peluru 9mm.",
		"consumable": false,
		"always_available": false,
		"icon": "melee",
		"weight": 1.20,
		"photo": "res://assets/textures/items/pistol_9mm.png",
		"stat1_label": "DAYA",
		"stat1": 88,
		"stat2_label": "AKURASI",
		"stat2": 78,
	},
	"ammo_9mm": {
		"id": "ammo_9mm",
		"name": "Peluru 9mm",
		"short": "Peluru 9mm",
		"category": "Amunisi",
		"desc": "Amunisi cadangan untuk Pistol 9mm (15 butir per magazen).",
		"consumable": true,
		"always_available": false,
		"icon": "melee",
		"weight": 0.02,
		"photo": "res://assets/textures/items/ammo_9mm.png",
		"stat1_label": "KALIBER",
		"stat1": 90,
		"stat2_label": "KECEPATAN",
		"stat2": 84,
	},
	"smartphone": {
		"id": "smartphone",
		"name": "HP Nusantara Smart",
		"short": "Smartphone",
		"category": "Gawai RP",
		"desc": "Akses cepat Bank Nusantara, Pekerjaan, Toko, & Garasi.",
		"consumable": false,
		"always_available": true,
		"icon": "phone",
		"weight": 0.20,
		"photo": "res://assets/textures/items/smartphone.png",
		"stat1_label": "SINYAL",
		"stat1": 96,
		"stat2_label": "APLIKASI",
		"stat2": 100,
	},
	"radio": {
		"id": "radio",
		"name": "Radio Komunikasi (HT)",
		"short": "Radio HT",
		"category": "Gawai RP",
		"desc": "Radio HT jarak jauh. Saat dipakai, suara tetap terdengar di sekitar & oleh pemain lain yang memiliki radio.",
		"consumable": false,
		"always_available": false,
		"icon": "radio",
		"weight": 0.35,
		"photo": "",
		"stat1_label": "SINYAL",
		"stat1": 100,
		"stat2_label": "JANGKAUAN",
		"stat2": 100,
	},
	"citizen_card": {
		"id": "citizen_card",
		"name": "KTP & Kunci Garasi",
		"short": "KTP & Kunci",
		"category": "Identitas",
		"desc": "Kartu identitas warga Kota Nusantara & akses garasi pribadi.",
		"consumable": false,
		"always_available": true,
		"icon": "key",
		"weight": 0.05,
		"photo": "res://assets/textures/items/citizen_card.png",
		"stat1_label": "STATUS",
		"stat1": 100,
		"stat2_label": "AKSES",
		"stat2": 90,
	},
}

const WHEEL_SECTORS: Array[Dictionary] = [
	{"title": "TANGAN", "icon": "fist", "accent": Color(0.78, 0.84, 0.94, 1.0), "items": ["unarmed"]},
	{"title": "KONSUMSI", "icon": "food", "accent": Color(0.96, 0.68, 0.16, 1.0), "items": ["water", "nasi_padang", "cigarette"]},
	{"title": "MEDIS", "icon": "med", "accent": Color(0.16, 0.86, 0.54, 1.0), "items": ["bandage", "medkit"]},
	{"title": "ARMOR", "icon": "armor", "accent": Color(0.30, 0.78, 0.98, 1.0), "items": ["armor_vest", "float_vest"]},
	{"title": "ALAT", "icon": "tool", "accent": Color(0.96, 0.52, 0.18, 1.0), "items": ["toolkit", "jerrycan", "flashlight"]},
	{"title": "BELA DIRI", "icon": "melee", "accent": Color(0.92, 0.30, 0.34, 1.0), "items": ["wrench_rp", "pistol_9mm"]},
	{"title": "GAWAI", "icon": "phone", "accent": Color(0.45, 0.68, 0.98, 1.0), "items": ["smartphone", "radio"]},
	{"title": "KUNCI", "icon": "key", "accent": Color(0.96, 0.82, 0.24, 1.0), "items": ["citizen_card"]},
]

const DISPLAY_ORDER: Array[String] = [
	"smartphone", "radio", "citizen_card", "water", "nasi_padang",
	"bandage", "medkit", "armor_vest", "float_vest",
	"cigarette", "jerrycan", "toolkit", "flashlight",
	"wrench_rp", "pistol_9mm", "ammo_9mm", "unarmed",
]

var items: Dictionary = {} # item_id -> qty
var drop_items: Dictionary = {} # item_id -> qty (tumpukan di tanah sekitar pemain)
var fast_slots: Array[String] = ["", "", "", "", ""]
var equipped_item_id: String = "unarmed"
var _texture_cache: Dictionary = {} # item_id -> Texture2D

func _ready() -> void:
	load_inventory()
	GameManager.session_changed.connect(func(_ok: bool) -> void: load_inventory())

func get_item_def(item_id: String) -> Dictionary:
	return ITEM_DEFS.get(item_id, ITEM_DEFS["unarmed"]) as Dictionary

func get_item_qty(item_id: String) -> int:
	var def := get_item_def(item_id)
	if bool(def.get("always_available", false)):
		return 1
	return int(items.get(item_id, 0))

func has_radio() -> bool:
	return get_item_qty("radio") > 0

func get_drop_qty(item_id: String) -> int:
	return maxi(0, int(drop_items.get(item_id, 0)))

func get_item_weight(item_id: String) -> float:
	var def := get_item_def(item_id)
	return float(def.get("weight", 0.1))

func get_item_photo_path(item_id: String) -> String:
	var def := get_item_def(item_id)
	return str(def.get("photo", ""))

func get_item_texture(item_id: String) -> Texture2D:
	if _texture_cache.has(item_id):
		return _texture_cache[item_id] as Texture2D
	var path := get_item_photo_path(item_id)
	var tex: Texture2D = null
	if not path.is_empty():
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res is Texture2D:
				tex = res as Texture2D
		if tex == null and FileAccess.file_exists(path):
			var raw := FileAccess.get_file_as_bytes(path)
			if raw.size() > 0:
				var img := Image.new()
				if img.load_png_from_buffer(raw) == OK:
					tex = ImageTexture.create_from_image(img)
	_texture_cache[item_id] = tex
	return tex

func get_total_weight() -> float:
	var total := 0.0
	for k in items.keys():
		var id_s := str(k)
		var q := maxi(0, int(items[k]))
		if q > 0:
			total += get_item_weight(id_s) * float(q)
	return total

func get_drop_weight() -> float:
	var total := 0.0
	for k in drop_items.keys():
		var id_s := str(k)
		var q := maxi(0, int(drop_items[k]))
		if q > 0:
			total += get_item_weight(id_s) * float(q)
	return total

func get_carried_item_ids() -> Array[String]:
	var result: Array[String] = []
	for id_s: String in DISPLAY_ORDER:
		if get_item_qty(id_s) > 0:
			result.append(id_s)
	for k in items.keys():
		var id_s := str(k)
		if not result.has(id_s) and ITEM_DEFS.has(id_s) and int(items[k]) > 0:
			result.append(id_s)
	return result

func get_drop_item_ids() -> Array[String]:
	var result: Array[String] = []
	for id_s: String in DISPLAY_ORDER:
		if get_drop_qty(id_s) > 0:
			result.append(id_s)
	for k in drop_items.keys():
		var id_s := str(k)
		if not result.has(id_s) and ITEM_DEFS.has(id_s) and int(drop_items[k]) > 0:
			result.append(id_s)
	return result

func get_equipped_def() -> Dictionary:
	return get_item_def(equipped_item_id)

func get_total_item_count() -> int:
	var total := 0
	for k in items.keys():
		total += maxi(0, int(items[k]))
	return total

func get_sector_items(sector_idx: int) -> Array[String]:
	var sec: Dictionary = WHEEL_SECTORS[clampi(sector_idx, 0, WHEEL_SECTORS.size() - 1)]
	var raw_arr: Array = sec["items"]
	var res: Array[String] = []
	for id_v in raw_arr:
		res.append(str(id_v))
	return res

func equip_item(item_id: String) -> void:
	if not ITEM_DEFS.has(item_id):
		item_id = "unarmed"
	equipped_item_id = item_id
	emit_signal("equipped_changed", equipped_item_id)

func add_item(item_id: String, qty: int = 1) -> void:
	if qty <= 0:
		return
	items[item_id] = int(items.get(item_id, 0)) + qty
	save_inventory()
	emit_signal("inventory_changed")

func drop_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0 or not ITEM_DEFS.has(item_id):
		return false
	var def := get_item_def(item_id)
	if bool(def.get("always_available", false)):
		return false
	var cur := int(items.get(item_id, 0))
	if cur <= 0:
		return false
	var move_q := mini(cur, qty)
	var add_w := get_item_weight(item_id) * float(move_q)
	if get_drop_weight() + add_w > MAX_WEIGHT_KG + 0.01:
		return false
	if cur - move_q <= 0:
		items.erase(item_id)
		if equipped_item_id == item_id:
			equip_item("unarmed")
		for i in range(fast_slots.size()):
			if fast_slots[i] == item_id:
				fast_slots[i] = ""
	else:
		items[item_id] = cur - move_q
	drop_items[item_id] = int(drop_items.get(item_id, 0)) + move_q
	save_inventory()
	emit_signal("inventory_changed")
	return true

func pickup_drop_item(item_id: String, qty: int = 1) -> bool:
	if qty <= 0 or not ITEM_DEFS.has(item_id):
		return false
	var cur := int(drop_items.get(item_id, 0))
	if cur <= 0:
		return false
	var move_q := mini(cur, qty)
	var add_w := get_item_weight(item_id) * float(move_q)
	if get_total_weight() + add_w > MAX_WEIGHT_KG + 0.01:
		return false
	if cur - move_q <= 0:
		drop_items.erase(item_id)
	else:
		drop_items[item_id] = cur - move_q
	items[item_id] = int(items.get(item_id, 0)) + move_q
	save_inventory()
	emit_signal("inventory_changed")
	return true

func get_fast_slot(slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= fast_slots.size():
		return ""
	var id_s := fast_slots[slot_idx]
	if id_s.is_empty() or not ITEM_DEFS.has(id_s):
		return ""
	if get_item_qty(id_s) <= 0:
		return ""
	return id_s

func set_fast_slot(slot_idx: int, item_id: String) -> void:
	if slot_idx < 0 or slot_idx >= FAST_SLOT_COUNT:
		return
	if not item_id.is_empty() and not ITEM_DEFS.has(item_id):
		return
	for i in range(fast_slots.size()):
		if fast_slots[i] == item_id and i != slot_idx:
			fast_slots[i] = ""
	fast_slots[slot_idx] = item_id
	save_inventory()
	emit_signal("inventory_changed")

func clear_fast_slot(slot_idx: int) -> void:
	set_fast_slot(slot_idx, "")

func consume_item(item_id: String) -> bool:
	var def := get_item_def(item_id)
	if not bool(def.get("consumable", true)):
		return true
	var q := get_item_qty(item_id)
	if q <= 0:
		return false
	if q == 1:
		items.erase(item_id)
		if equipped_item_id == item_id:
			equip_item("unarmed")
		for i in range(fast_slots.size()):
			if fast_slots[i] == item_id:
				fast_slots[i] = ""
	else:
		items[item_id] = q - 1
	save_inventory()
	emit_signal("inventory_changed")
	return true

const ALL_STARTER_ITEMS := {
	"water": 2,
	"nasi_padang": 2,
	"bandage": 3,
	"medkit": 1,
	"armor_vest": 1,
	"float_vest": 1,
	"cigarette": 2,
	"jerrycan": 1,
	"toolkit": 1,
	"flashlight": 1,
	"wrench_rp": 1,
	"pistol_9mm": 1,
	"ammo_9mm": 15,
	"smartphone": 1,
	"citizen_card": 1,
	"unarmed": 1,
}

func save_inventory() -> void:
	var uname := GameManager.current_profile.username if GameManager.current_profile != null else "default"
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("inv", uname, items)
	cfg.set_value("equip", uname, equipped_item_id)
	cfg.set_value("fast_slots", uname, fast_slots)
	cfg.set_value("seeded_all_v1", uname, true)
	cfg.save(SAVE_PATH)

func load_inventory() -> void:
	var uname := GameManager.current_profile.username if GameManager.current_profile != null else "default"
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var loaded: Variant = cfg.get_value("inv", uname, {})
		if loaded is Dictionary:
			items = (loaded as Dictionary).duplicate()
			var already_seeded := bool(cfg.get_value("seeded_all_v1", uname, false))
			if not already_seeded:
				_seed_all_items()
			_ensure_starter_basics()
			equipped_item_id = str(cfg.get_value("equip", uname, "unarmed"))
			if not ITEM_DEFS.has(equipped_item_id):
				equipped_item_id = "unarmed"
			var loaded_fast: Variant = cfg.get_value("fast_slots", uname, ["smartphone", "water", "medkit", "pistol_9mm", "flashlight"])
			fast_slots = ["", "", "", "", ""]
			if loaded_fast is Array:
				var arr := loaded_fast as Array
				for i in range(mini(FAST_SLOT_COUNT, arr.size())):
					fast_slots[i] = str(arr[i])
			if not already_seeded:
				save_inventory()
			emit_signal("inventory_changed")
			emit_signal("equipped_changed", equipped_item_id)
			return
	items = ALL_STARTER_ITEMS.duplicate()
	fast_slots = ["smartphone", "water", "medkit", "pistol_9mm", "flashlight"]
	equipped_item_id = "unarmed"
	save_inventory()
	emit_signal("inventory_changed")
	emit_signal("equipped_changed", equipped_item_id)

func _seed_all_items() -> void:
	for k in ALL_STARTER_ITEMS.keys():
		var id_s := str(k)
		var min_q := int(ALL_STARTER_ITEMS[k])
		if int(items.get(id_s, 0)) < min_q:
			items[id_s] = min_q

func _ensure_starter_basics() -> void:
	for req_id: String in ["smartphone", "citizen_card", "flashlight"]:
		if not items.has(req_id):
			items[req_id] = 1
