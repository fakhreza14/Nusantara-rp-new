extends Node

## Mengelola Inventory barang pemain, kategori roda GTA V, item perlengkapan aktif,
## pembelian di Toko, dan penyimpanan persisten ke user://inventory.cfg.

signal inventory_changed
signal equipped_changed(item_id: String)

const SAVE_PATH := "user://inventory.cfg"

const SHOP_ITEMS: Array[Dictionary] = [
	{"id": "water", "name": "Air Mineral Nusantara", "price": 10000, "desc": "Memulihkan +15 Darah (HP)."},
	{"id": "nasi_padang", "name": "Nasi Padang Komplit", "price": 35000, "desc": "Makanan berat: memulihkan +45 Darah (HP)."},
	{"id": "jerrycan", "name": "Jerigen Minyak (BBM)", "price": 45000, "desc": "Mengisi +50% bahan bakar kendaraan terdekat."},
	{"id": "cigarette", "name": "Rokok Nusantara", "price": 18000, "desc": "Menambah +25 Darah Putih (Armor)."},
	{"id": "toolkit", "name": "Toolkit Mekanik", "price": 120000, "desc": "Memperbaiki kendaraan sebesar 50% dari kerusakan saat ini."},
	{"id": "bandage", "name": "Perban Medis Cepat", "price": 25000, "desc": "Memulihkan +25 Darah (HP)."},
	{"id": "medkit", "name": "Kotak P3K Medis", "price": 75000, "desc": "Memulihkan Darah (HP) hingga 100%."},
	{"id": "armor_vest", "name": "Rompi Pelindung (Darah Putih)", "price": 140000, "desc": "Mengisi penuh 100% Darah Putih / Armor."},
	{"id": "float_vest", "name": "Rompi Pelampung Pantai", "price": 95000, "desc": "Isi ulang oksigen penuh saat menyelam."},
	{"id": "wrench_rp", "name": "Kunci Inggris Baja", "price": 110000, "desc": "Alat bela diri & perlengkapan mekanik lapangan."},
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
		"stat1_label": "KELINCAHAN",
		"stat1": 95,
		"stat2_label": "DAYA",
		"stat2": 40,
	},
	"water": {
		"id": "water",
		"name": "Air Mineral Nusantara",
		"short": "AIR MINUM",
		"category": "Konsumsi",
		"desc": "Segarkan tubuh, memulihkan +15 Darah (HP).",
		"consumable": true,
		"always_available": false,
		"icon": "food",
		"stat1_label": "PULIH HP",
		"stat1": 25,
		"stat2_label": "SEGAR",
		"stat2": 80,
	},
	"nasi_padang": {
		"id": "nasi_padang",
		"name": "Nasi Padang Komplit",
		"short": "NASI PADANG",
		"category": "Konsumsi",
		"desc": "Hidangan mengenyangkan, memulihkan +45 Darah (HP).",
		"consumable": true,
		"always_available": false,
		"icon": "food",
		"stat1_label": "PULIH HP",
		"stat1": 55,
		"stat2_label": "ENERGI",
		"stat2": 95,
	},
	"bandage": {
		"id": "bandage",
		"name": "Perban Medis Cepat",
		"short": "PERBAN",
		"category": "Medis P3K",
		"desc": "Balut luka ringan, memulihkan +25 Darah (HP).",
		"consumable": true,
		"always_available": false,
		"icon": "med",
		"stat1_label": "PULIH HP",
		"stat1": 40,
		"stat2_label": "CEPAT",
		"stat2": 90,
	},
	"medkit": {
		"id": "medkit",
		"name": "Kotak P3K Medis",
		"short": "KOTAK P3K",
		"category": "Medis P3K",
		"desc": "Memulihkan Darah (HP) hingga 100% dan menyegarkan O2.",
		"consumable": true,
		"always_available": false,
		"icon": "med",
		"stat1_label": "PULIH HP",
		"stat1": 100,
		"stat2_label": "MEDIS",
		"stat2": 100,
	},
	"armor_vest": {
		"id": "armor_vest",
		"name": "Rompi Pelindung (Armor)",
		"short": "ROMPI ARMOR",
		"category": "Pelindung",
		"desc": "Mengisi penuh 100% Bar Darah Putih / Armor pelindung.",
		"consumable": true,
		"always_available": false,
		"icon": "armor",
		"stat1_label": "PROTEKSI",
		"stat1": 100,
		"stat2_label": "KETAHANAN",
		"stat2": 92,
	},
	"float_vest": {
		"id": "float_vest",
		"name": "Rompi Pelampung Pantai",
		"short": "PELAMPUNG",
		"category": "Pelindung",
		"desc": "Mengisi ulang 100% Oksigen air saat berenang & menyelam.",
		"consumable": true,
		"always_available": false,
		"icon": "armor",
		"stat1_label": "OKSIGEN",
		"stat1": 100,
		"stat2_label": "APUNG",
		"stat2": 88,
	},
	"cigarette": {
		"id": "cigarette",
		"name": "Rokok Nusantara",
		"short": "ROKOK",
		"category": "Konsumsi",
		"desc": "Menambah +25 Darah Putih / Armor untuk ketahanan tubuh.",
		"consumable": true,
		"always_available": false,
		"icon": "armor",
		"stat1_label": "ARMOR +",
		"stat1": 25,
		"stat2_label": "RILEKS",
		"stat2": 82,
	},
	"jerrycan": {
		"id": "jerrycan",
		"name": "Jerigen Minyak (BBM)",
		"short": "JERIGEN BBM",
		"category": "Bengkel & Alat",
		"desc": "Mengisi ulang +50% bahan bakar kendaraan di dekat Anda.",
		"consumable": true,
		"always_available": false,
		"icon": "tool",
		"stat1_label": "BBM +",
		"stat1": 50,
		"stat2_label": "PRAKTIS",
		"stat2": 95,
	},
	"toolkit": {
		"id": "toolkit",
		"name": "Toolkit Mekanik",
		"short": "TOOLKIT",
		"category": "Bengkel & Alat",
		"desc": "Memperbaiki kendaraan terdekat sebesar 50% dari kerusakan saat ini.",
		"consumable": true,
		"always_available": false,
		"icon": "tool",
		"stat1_label": "SERVIS",
		"stat1": 50,
		"stat2_label": "EFISIENSI",
		"stat2": 86,
	},
	"flashlight": {
		"id": "flashlight",
		"name": "Senter Taktis RP",
		"short": "SENTER",
		"category": "Bengkel & Alat",
		"desc": "Lampu senter genggam untuk patroli & eksplorasi malam.",
		"consumable": false,
		"always_available": false,
		"icon": "tool",
		"stat1_label": "CAHAYA",
		"stat1": 85,
		"stat2_label": "BATERAI",
		"stat2": 100,
	},
	"wrench_rp": {
		"id": "wrench_rp",
		"name": "Kunci Inggris Baja",
		"short": "KUNCI BAJA",
		"category": "Alat Jarak Dekat",
		"desc": "Peralatan logam kokoh untuk mekanik & pertahanan RP.",
		"consumable": false,
		"always_available": false,
		"icon": "melee",
		"stat1_label": "KEKUATAN",
		"stat1": 74,
		"stat2_label": "BERAT",
		"stat2": 62,
	},
	"pistol_9mm": {
		"id": "pistol_9mm",
		"name": "Pistol 9mm Pasar Gelap",
		"short": "PISTOL 9MM",
		"category": "Senjata Api",
		"desc": "Pistol semi-otomatis ilegal dari Kota Oasis (Gurun). Gunakan peluru 9mm.",
		"consumable": false,
		"always_available": false,
		"icon": "melee",
		"stat1_label": "DAYA",
		"stat1": 88,
		"stat2_label": "AKURASI",
		"stat2": 78,
	},
	"ammo_9mm": {
		"id": "ammo_9mm",
		"name": "Peluru 9mm",
		"short": "PELURU 9MM",
		"category": "Amunisi",
		"desc": "Amunisi cadangan untuk Pistol 9mm (15 butir per magazen).",
		"consumable": true,
		"always_available": false,
		"icon": "melee",
		"stat1_label": "KALIBER",
		"stat1": 90,
		"stat2_label": "KECEPATAN",
		"stat2": 84,
	},
	"smartphone": {
		"id": "smartphone",
		"name": "HP Nusantara Smart",
		"short": "SMARTPHONE",
		"category": "Gawai RP",
		"desc": "Akses cepat Bank Nusantara, Pekerjaan, Toko, & Garasi.",
		"consumable": false,
		"always_available": true,
		"icon": "phone",
		"stat1_label": "SINYAL",
		"stat1": 96,
		"stat2_label": "APLIKASI",
		"stat2": 100,
	},
	"citizen_card": {
		"id": "citizen_card",
		"name": "KTP & Kunci Garasi",
		"short": "KTP & KUNCI",
		"category": "Identitas",
		"desc": "Kartu identitas warga Kota Nusantara & akses garasi pribadi.",
		"consumable": false,
		"always_available": true,
		"icon": "key",
		"stat1_label": "STATUS",
		"stat1": 100,
		"stat2_label": "AKSES",
		"stat2": 90,
	},
}

# 8 Sektor Roda GTA V searah jarum jam dimulai dari Posisi Atas (12:00)
const WHEEL_SECTORS: Array[Dictionary] = [
	{"title": "TANGAN", "icon": "fist", "accent": Color(0.78, 0.84, 0.94, 1.0), "items": ["unarmed"]},
	{"title": "KONSUMSI", "icon": "food", "accent": Color(0.96, 0.68, 0.16, 1.0), "items": ["water", "nasi_padang", "cigarette"]},
	{"title": "MEDIS", "icon": "med", "accent": Color(0.16, 0.86, 0.54, 1.0), "items": ["bandage", "medkit"]},
	{"title": "ARMOR", "icon": "armor", "accent": Color(0.30, 0.78, 0.98, 1.0), "items": ["armor_vest", "float_vest"]},
	{"title": "ALAT", "icon": "tool", "accent": Color(0.96, 0.52, 0.18, 1.0), "items": ["toolkit", "jerrycan", "flashlight"]},
	{"title": "BELA DIRI", "icon": "melee", "accent": Color(0.92, 0.30, 0.34, 1.0), "items": ["wrench_rp", "pistol_9mm"]},
	{"title": "GAWAI", "icon": "phone", "accent": Color(0.45, 0.68, 0.98, 1.0), "items": ["smartphone"]},
	{"title": "KUNCI", "icon": "key", "accent": Color(0.96, 0.82, 0.24, 1.0), "items": ["citizen_card"]},
]

var items: Dictionary = {} # item_id -> qty
var equipped_item_id: String = "unarmed"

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
	items[item_id] = int(items.get(item_id, 0)) + qty
	save_inventory()
	emit_signal("inventory_changed")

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
	else:
		items[item_id] = q - 1
	save_inventory()
	emit_signal("inventory_changed")
	return true

func save_inventory() -> void:
	var uname := GameManager.current_profile.username if GameManager.current_profile != null else "default"
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("inv", uname, items)
	cfg.set_value("equip", uname, equipped_item_id)
	cfg.save(SAVE_PATH)

func load_inventory() -> void:
	var uname := GameManager.current_profile.username if GameManager.current_profile != null else "default"
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var loaded: Variant = cfg.get_value("inv", uname, {})
		if loaded is Dictionary:
			items = (loaded as Dictionary).duplicate()
			_ensure_starter_basics()
			equipped_item_id = str(cfg.get_value("equip", uname, "unarmed"))
			if not ITEM_DEFS.has(equipped_item_id):
				equipped_item_id = "unarmed"
			emit_signal("inventory_changed")
			emit_signal("equipped_changed", equipped_item_id)
			return
	items = {"water": 2, "bandage": 2, "flashlight": 1, "smartphone": 1, "citizen_card": 1}
	equipped_item_id = "unarmed"
	emit_signal("inventory_changed")
	emit_signal("equipped_changed", equipped_item_id)

func _ensure_starter_basics() -> void:
	for req_id: String in ["smartphone", "citizen_card", "flashlight"]:
		if not items.has(req_id):
			items[req_id] = 1
