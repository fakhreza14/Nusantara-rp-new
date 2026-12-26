class_name WardrobeCatalog
extends RefCounted

## Katalog tunggal untuk sistem multi-karakter & kustomisasi modular 7 kategori.
## Setiap item memiliki mesh prosedural ringan bawaan + dukungan otomatis file .glb
## di res://assets/models/wardrobe/<kategori>/<id>.glb

const MAX_CHARACTER_SLOTS: int = 4
const WARDROBE_GLB_ROOT := "res://assets/models/wardrobe"

const SKIN_TONES: Array = [
	{"name": "Cerah", "color": Color(0.91, 0.75, 0.64)},
	{"name": "Sawo 1", "color": Color(0.77, 0.56, 0.41)},
	{"name": "Sawo 2", "color": Color(0.62, 0.41, 0.28)},
	{"name": "Gelap", "color": Color(0.41, 0.26, 0.18)},
]

const HAIR_STYLES_MALE: Array = [
	{"id": "male_short_neat", "name": "Cepak Rapi"},
	{"id": "male_side_part", "name": "Belah Samping"},
	{"id": "male_undercut", "name": "Undercut"},
	{"id": "male_quiff", "name": "Quiff Modern"},
	{"id": "male_curly_fade", "name": "Keriting Fade"},
]

const HAIR_STYLES_FEMALE: Array = [
	{"id": "female_long_straight", "name": "Panjang Lurus"},
	{"id": "female_bob_cut", "name": "Bob Pendek"},
	{"id": "female_wavy_shoulder", "name": "Bergelombang Bahu"},
	{"id": "female_ponytail", "name": "Kuncir Kuda"},
	{"id": "female_bun_neat", "name": "Sanggul Modern"},
]

const HAIR_STYLES: Array = HAIR_STYLES_MALE

const HAIR_COLORS: Array = [
	{"name": "Hitam", "color": Color(0.06, 0.05, 0.05)},
	{"name": "Cokelat Tua", "color": Color(0.18, 0.12, 0.09)},
	{"name": "Cokelat Terang", "color": Color(0.36, 0.25, 0.15)},
	{"name": "Pirang Gelap", "color": Color(0.62, 0.48, 0.26)},
	{"name": "Merah Mahoni", "color": Color(0.42, 0.13, 0.10)},
	{"name": "Abu Perak", "color": Color(0.66, 0.68, 0.72)},
]

const SHIRT_STYLES: Array = [
	{"id": "batik_shirt", "name": "Kemeja Batik"},
	{"id": "tee", "name": "Kaos Polos"},
	{"id": "hoodie_jacket", "name": "Jaket Hoodie"},
	{"id": "vest", "name": "Rompi Casual"},
	{"id": "baju_t-shirt_tie__dye", "name": "Kaos Tie-Dye"},
]

const SHIRT_COLORS: Array = [
	{"name": "Emas", "color": Color(0.62, 0.39, 0.14)},
	{"name": "Samudra", "color": Color(0.13, 0.28, 0.48)},
	{"name": "Zamrud", "color": Color(0.14, 0.36, 0.26)},
	{"name": "Garuda", "color": Color(0.54, 0.16, 0.18)},
	{"name": "Hitam", "color": Color(0.14, 0.15, 0.18)},
	{"name": "Putih", "color": Color(0.86, 0.86, 0.84)},
]

const PANTS_STYLES: Array = [
	{"id": "jeans", "name": "Jeans Panjang"},
	{"id": "shorts", "name": "Celana Pendek"},
	{"id": "cargo", "name": "Celana Cargo"},
	{"id": "formal", "name": "Bahan Formal"},
]

const PANTS_COLORS: Array = [
	{"name": "Denim", "color": Color(0.12, 0.16, 0.22)},
	{"name": "Khaki", "color": Color(0.28, 0.24, 0.19)},
	{"name": "Hitam", "color": Color(0.08, 0.09, 0.11)},
	{"name": "Biru Muda", "color": Color(0.22, 0.34, 0.46)},
	{"name": "Zaitun", "color": Color(0.20, 0.25, 0.17)},
]

const SHOE_STYLES: Array = [
	{"id": "sneakers", "name": "Sneakers"},
	{"id": "boots", "name": "Boots Tinggi"},
	{"id": "loafers", "name": "Pantofel"},
	{"id": "sandals", "name": "Sandal Kasual"},
]

const SHOE_COLORS: Array = [
	{"name": "Hitam", "color": Color(0.10, 0.11, 0.13)},
	{"name": "Cokelat", "color": Color(0.30, 0.18, 0.10)},
	{"name": "Putih", "color": Color(0.86, 0.86, 0.83)},
	{"name": "Merah", "color": Color(0.56, 0.14, 0.14)},
	{"name": "Navy", "color": Color(0.11, 0.18, 0.32)},
]

const GLASSES_STYLES: Array = [
	{"id": "none", "name": "Tanpa"},
	{"id": "sunglasses", "name": "Hitam Gaya"},
	{"id": "square", "name": "Kotak Baca"},
	{"id": "aviator", "name": "Aviator"},
]

const HAT_STYLES: Array = [
	{"id": "none", "name": "Tanpa"},
	{"id": "baseball_cap", "name": "Topi Baseball"},
	{"id": "beanie", "name": "Kupluk"},
	{"id": "peci", "name": "Peci"},
	{"id": "fedora", "name": "Fedora"},
]

const BAG_STYLES: Array = [
	{"id": "none", "name": "Tanpa"},
	{"id": "backpack", "name": "Ransel"},
	{"id": "sling_bag", "name": "Selempang"},
	{"id": "duffle", "name": "Duffle Bag"},
]

static func get_hair_styles_for_gender(gender: String) -> Array:
	return HAIR_STYLES_FEMALE if gender == "Wanita" else HAIR_STYLES_MALE

static func get_base_character_glb_paths(gender: String) -> Array[String]:
	if gender == "Wanita":
		return [
			"res://assets/models/characters/base_female.glb",
			"res://assets/models/characters/human_female.glb",
			"res://assets/models/characters/low_poly_female_base_mesh.glb",
		]
	return [
		"res://assets/models/characters/base_male.glb",
		"res://assets/models/characters/human_male.glb",
		"res://assets/models/characters/low_poly_male_body_base.glb",
	]

static func resolve_modular_glb_path(category: String, item_id: String, gender: String = "Pria") -> String:
	if item_id.is_empty() or item_id == "none":
		return ""
	var folder := category
	match category:
		"hair", "hair_style":
			folder = "hair_female" if gender == "Wanita" else "hair_male"
		"shirt", "shirt_style":
			folder = "shirts"
		"pants", "pants_style":
			folder = "pants"
		"shoes", "shoe_style":
			folder = "shoes"
	var primary := "%s/%s/%s.glb" % [WARDROBE_GLB_ROOT, folder, item_id]
	if ResourceLoader.exists(primary):
		return primary
	var legacy := "%s/%s/%s.glb" % [WARDROBE_GLB_ROOT, category, item_id]
	if legacy != primary and ResourceLoader.exists(legacy):
		return legacy
	return primary

static func resolve_glb_path(category: String, item_id: String, gender: String = "Pria") -> String:
	return resolve_modular_glb_path(category, item_id, gender)

static func apply_starter_outfit_for_gender(profile: PlayerProfile, gender: String) -> void:
	if profile == null:
		return
	var is_fem := (gender == "Wanita")
	profile.gender = "Wanita" if is_fem else "Pria"
	# Setelan awal otomatis sesuai gender (rambut, baju, celana, sepatu)
	profile.hair_style_index = 0
	profile.hair_color_index = 0
	profile.shirt_style_index = 1 if is_fem else 0
	profile.shirt_color_index = 5 if is_fem else 1
	profile.pants_style_index = 0
	profile.pants_color_index = 3 if is_fem else 0
	profile.shoe_style_index = 0
	profile.shoe_color_index = 2 if is_fem else 0
	profile.glasses_index = 0
	profile.hat_index = 0
	profile.bag_index = 0
	ensure_default_owned(profile)

static func get_color(palette: Array, idx: int, fallback: Color = Color.WHITE) -> Color:
	if palette.is_empty():
		return fallback
	var safe := clampi(idx, 0, palette.size() - 1)
	var entry: Dictionary = palette[safe]
	return entry.get("color", fallback)

static func get_names(items: Array) -> Array[String]:
	var out: Array[String] = []
	for item: Dictionary in items:
		out.append(str(item.get("name", "?")))
	return out

static func get_item_id(items: Array, idx: int) -> String:
	if items.is_empty():
		return ""
	var safe := clampi(idx, 0, items.size() - 1)
	return str(items[safe].get("id", ""))

const CATEGORY_PRICE_MAP: Dictionary = {
	"hair_style": [0, 25000, 35000, 30000, 40000],
	"hair_color": [0, 10000, 12000, 18000, 20000, 25000],
	"shirt_style": [0, 45000, 85000, 75000, 0],
	"shirt_color": [0, 15000, 15000, 18000, 20000, 15000],
	"pants_style": [0, 35000, 65000, 80000],
	"pants_color": [0, 15000, 18000, 16000, 16000],
	"shoe_style": [0, 95000, 110000, 40000],
	"shoe_color": [0, 15000, 15000, 18000, 18000],
	"glasses": [0, 55000, 45000, 75000],
	"hat": [0, 50000, 40000, 60000, 90000],
	"bag": [0, 85000, 65000, 125000],
}

static func make_key(category: String, idx: int) -> String:
	return "%s:%d" % [category, idx]

static func get_price(category: String, idx: int) -> int:
	if idx <= 0:
		return 0
	var arr: Variant = CATEGORY_PRICE_MAP.get(category, [])
	if arr is Array and idx < (arr as Array).size():
		return int((arr as Array)[idx])
	return 35000

static func is_owned(profile: PlayerProfile, category: String, idx: int) -> bool:
	if idx <= 0 or get_price(category, idx) <= 0:
		return true
	if profile == null:
		return false
	return profile.owned_wardrobe.has(make_key(category, idx))

static func add_owned(profile: PlayerProfile, category: String, idx: int) -> void:
	if profile == null or idx < 0:
		return
	var key := make_key(category, idx)
	if not profile.owned_wardrobe.has(key):
		profile.owned_wardrobe.append(key)

static func ensure_default_owned(profile: PlayerProfile) -> void:
	if profile == null:
		return
	# Starter index 0 & item "none" selalu dimiliki
	for cat: String in CATEGORY_PRICE_MAP.keys():
		add_owned(profile, cat, 0)
	# Pastikan item yang sedang dipakai pemain saat ini selalu tercatat dimiliki (save lama aman)
	add_owned(profile, "hair_style", profile.hair_style_index)
	add_owned(profile, "hair_color", profile.hair_color_index)
	add_owned(profile, "shirt_style", profile.shirt_style_index)
	add_owned(profile, "shirt_color", profile.shirt_color_index)
	add_owned(profile, "pants_style", profile.pants_style_index)
	add_owned(profile, "pants_color", profile.pants_color_index)
	add_owned(profile, "shoe_style", profile.shoe_style_index)
	add_owned(profile, "shoe_color", profile.shoe_color_index)
	add_owned(profile, "glasses", profile.glasses_index)
	add_owned(profile, "hat", profile.hat_index)
	add_owned(profile, "bag", profile.bag_index)

