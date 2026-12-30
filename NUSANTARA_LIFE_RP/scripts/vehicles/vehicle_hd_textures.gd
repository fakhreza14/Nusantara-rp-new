class_name NusantaraVehicleTextures
extends RefCounted

## Generator & Cache Tekstur PBR Otomotif Adaptif (512px Low / 1K Medium / 2K High-Ultra):
## - Menggunakan operasi C++ Image (fill_rect, FastNoiseLite.get_image, resize, generate_mipmaps)
##   agar tetap instan (<30ms) di perangkat Android tanpa lag saat spawn kendaraan.
## - Menghasilkan peta tekstur Albedo, Normal, Roughness, Metallic, & Emission untuk bodi,
##   ban karet beralur, velg alloy, kaca film black-frit, reflektor lampu LED, grille, plat, & emblem.

static var _cached_tier: int = -1
static var _tex_cache: Dictionary = {}

static func _get_resolution_tier() -> int:
	var q: int = SettingsManager.quality_preset
	if q <= GraphicsPresets.Quality.LOW:
		return 0 # 512px (Android hemat VRAM)
	elif q <= GraphicsPresets.Quality.HIGH:
		return 1 # 1024px (1K tajam untuk Medium & High 60 FPS)
	else:
		return 2 # 2048px (2K Ultra)

static func clear_cache() -> void:
	_cached_tier = -1
	_tex_cache.clear()

static func get_textures() -> Dictionary:
	var tier := _get_resolution_tier()
	if _cached_tier != tier or _tex_cache.is_empty():
		_cached_tier = tier
		_tex_cache = _build_all_textures(tier)
	return _tex_cache

static func _tex_size_for_tier(tier: int, hero_res: bool) -> int:
	if tier == 0:
		return 512 if hero_res else 256
	elif tier == 1:
		return 1024 if hero_res else 512
	else:
		return 2048 if hero_res else 1024

static func _to_tex(img: Image) -> ImageTexture:
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _build_all_textures(tier: int) -> Dictionary:
	var sz_hero := _tex_size_for_tier(tier, true)
	var sz_mid := _tex_size_for_tier(tier, false)

	var out: Dictionary = {}
	var paint := _make_paint_maps(sz_hero)
	out["paint_normal"] = paint["normal"]
	out["paint_roughness"] = paint["roughness"]

	var tire := _make_tire_maps(sz_hero)
	out["tire_albedo"] = tire["albedo"]
	out["tire_normal"] = tire["normal"]
	out["tire_roughness"] = tire["roughness"]

	var rim := _make_rim_maps(sz_mid)
	out["rim_albedo"] = rim["albedo"]
	out["rim_roughness"] = rim["roughness"]

	var hl := _make_headlight_maps(sz_mid)
	out["headlight_albedo"] = hl["albedo"]
	out["headlight_emission"] = hl["emission"]

	var tl := _make_taillight_maps(sz_mid)
	out["taillight_albedo"] = tl["albedo"]
	out["taillight_emission"] = tl["emission"]

	var turn := _make_turn_maps(256)
	out["turn_albedo"] = turn["albedo"]
	out["turn_emission"] = turn["emission"]

	var grille := _make_grille_maps(sz_mid)
	out["grille_albedo"] = grille["albedo"]
	out["grille_normal"] = grille["normal"]
	out["grille_roughness"] = grille["roughness"]

	var sz_int := mini(sz_mid, 1024)
	out["glass_albedo"] = _make_glass_map(sz_int)
	out["plate_albedo"] = _make_plate_map()
	out["emblem_albedo"] = _make_emblem_map(mini(sz_mid, 512))
	out["leather_normal"] = _make_fast_normal(7711, FastNoiseLite.TYPE_CELLULAR, 0.055, sz_int, 1.45)
	out["dash_normal"] = _make_fast_normal(8821, FastNoiseLite.TYPE_SIMPLEX_SMOOTH, 0.30, sz_int, 0.90)
	out["seat_fabric_normal"] = _make_fast_normal(9917, FastNoiseLite.TYPE_CELLULAR, 0.14, sz_int, 1.85)
	out["carpet_normal"] = _make_carpet_normal(sz_int)
	out["seat_stitch_albedo"] = _make_seat_leather_map(sz_int)

	var carbon := _make_carbon_maps(sz_int)
	out["carbon_albedo"] = carbon["albedo"]
	out["carbon_normal"] = carbon["normal"]

	var wood := _make_wood_maps(sz_int)
	out["wood_albedo"] = wood["albedo"]
	out["wood_normal"] = wood["normal"]

	var brushed := _make_brushed_metal_maps(sz_int)
	out["brushed_albedo"] = brushed["albedo"]
	out["brushed_normal"] = brushed["normal"]
	out["brushed_roughness"] = brushed["roughness"]

	out["classic_leather_albedo"] = _make_classic_gt_leather_map(sz_int)

	var cluster := _make_cluster_maps()
	out["cluster_albedo"] = cluster["albedo"]
	out["cluster_emission"] = cluster["emission"]
	var classic_cluster := _make_classic_cluster_maps()
	out["classic_cluster_albedo"] = classic_cluster["albedo"]
	out["classic_cluster_emission"] = classic_cluster["emission"]

	var ac_maps := _make_ac_panel_maps()
	out["ac_albedo"] = ac_maps["albedo"]
	out["ac_emission"] = ac_maps["emission"]
	var classic_console := _make_classic_console_maps()
	out["classic_console_albedo"] = classic_console["albedo"]
	out["classic_console_emission"] = classic_console["emission"]
	return out

static func _make_fast_normal(seed_val: int, noise_type: FastNoiseLite.NoiseType, freq: float, sz: int, bump: float) -> ImageTexture:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = noise_type
	n.frequency = freq
	n.fractal_octaves = 2
	var img: Image = n.get_seamless_image(sz, sz, false, false)
	if img == null:
		img = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 1.0, 1.0))
	else:
		img.bump_map_to_normal_map(bump)
	return _to_tex(img)

static func _make_paint_maps(sz: int) -> Dictionary:
	# Fine micro metallic flake — keeps sky & building reflections razor sharp instead of blurry orange-peel
	var base_sz := mini(sz, 512)
	var n := FastNoiseLite.new()
	n.seed = 3107
	n.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	n.frequency = 0.62
	n.fractal_octaves = 2

	var norm_img: Image = n.get_seamless_image(base_sz, base_sz, false, false)
	if norm_img == null:
		norm_img = Image.create(base_sz, base_sz, false, Image.FORMAT_RGBA8)
		norm_img.fill(Color(0.5, 0.5, 1.0))
	else:
		norm_img.bump_map_to_normal_map(0.08)
	if sz > base_sz:
		norm_img.resize(sz, sz, Image.INTERPOLATE_BILINEAR)

	var rough_sz := mini(sz, 512)
	var rough_img := Image.create(rough_sz, rough_sz, false, Image.FORMAT_L8)
	# Mirror-gloss automotive lacquer base (0.055) with sharp subtle panel-seam roughness breaks
	rough_img.fill(Color(0.055, 0.055, 0.055, 1.0))
	var seam_h := maxi(2, rough_sz / 128)
	rough_img.fill_rect(Rect2i(0, 0, rough_sz, seam_h), Color(0.52, 0.52, 0.52, 1.0))
	rough_img.fill_rect(Rect2i(0, rough_sz - seam_h, rough_sz, seam_h), Color(0.52, 0.52, 0.52, 1.0))

	return {
		"normal": _to_tex(norm_img),
		"roughness": _to_tex(rough_img),
	}

static func _make_tire_maps(sz: int) -> Dictionary:
	var work := mini(sz, 512)
	var img_a := Image.create(work, work, false, Image.FORMAT_RGBA8)
	var img_h := Image.create(work, work, false, Image.FORMAT_L8)
	var img_r := Image.create(work, work, false, Image.FORMAT_L8)

	# Karet dasar gelap + butiran halus
	img_a.fill(Color(0.058, 0.060, 0.066, 1.0))
	img_h.fill(Color(0.78, 0.78, 0.78, 1.0))
	img_r.fill(Color(0.86, 0.86, 0.86, 1.0))

	# 4 alur drainase utama memanjang di sekitar tapak ban
	for gx_pct: float in [0.22, 0.38, 0.62, 0.78]:
		var gx := int(float(work) * gx_pct)
		var gw := maxi(4, int(float(work) * 0.036))
		img_a.fill_rect(Rect2i(gx - gw / 2, 0, gw, work), Color(0.022, 0.024, 0.028, 1.0))
		img_h.fill_rect(Rect2i(gx - gw / 2, 0, gw, work), Color(0.14, 0.14, 0.14, 1.0))
		img_r.fill_rect(Rect2i(gx - gw / 2, 0, gw, work), Color(0.95, 0.95, 0.95, 1.0))

	# Blok bahu ban (shoulder lugs) dan sipes melintang
	var num_blocks := 24
	var step_y := maxi(8, work / num_blocks)
	var notch_h := maxi(3, int(float(step_y) * 0.34))
	for bi in range(num_blocks):
		var y0 := bi * step_y
		var side_w := int(float(work) * 0.15)
		img_a.fill_rect(Rect2i(0, y0, side_w, notch_h), Color(0.028, 0.030, 0.034, 1.0))
		img_a.fill_rect(Rect2i(work - side_w, y0 + step_y / 2, side_w, notch_h), Color(0.028, 0.030, 0.034, 1.0))
		img_h.fill_rect(Rect2i(0, y0, side_w, notch_h), Color(0.22, 0.22, 0.22, 1.0))
		img_h.fill_rect(Rect2i(work - side_w, y0 + step_y / 2, side_w, notch_h), Color(0.22, 0.22, 0.22, 1.0))
		# Sipe tipis di blok tengah
		img_a.fill_rect(Rect2i(int(float(work) * 0.41), y0 + 2, int(float(work) * 0.18), maxi(2, notch_h / 2)), Color(0.034, 0.036, 0.040, 1.0))
		img_h.fill_rect(Rect2i(int(float(work) * 0.41), y0 + 2, int(float(work) * 0.18), maxi(2, notch_h / 2)), Color(0.36, 0.36, 0.36, 1.0))

	img_h.bump_map_to_normal_map(2.8)
	if sz > work:
		img_a.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_h.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_r.resize(sz, sz, Image.INTERPOLATE_BILINEAR)

	return {
		"albedo": _to_tex(img_a),
		"normal": _to_tex(img_h),
		"roughness": _to_tex(img_r),
	}

static func _make_rim_maps(sz: int) -> Dictionary:
	var work := mini(sz, 512)
	var img_a := Image.create(work, work, false, Image.FORMAT_RGBA8)
	var img_r := Image.create(work, work, false, Image.FORMAT_L8)
	img_a.fill(Color(0.84, 0.86, 0.90, 1.0))
	img_r.fill(Color(0.15, 0.15, 0.15, 1.0))

	# Garis bubutan diamond-cut halus
	for i in range(0, work, 6):
		img_a.fill_rect(Rect2i(0, i, work, 2), Color(0.72, 0.75, 0.80, 1.0))
		img_r.fill_rect(Rect2i(0, i, work, 2), Color(0.22, 0.22, 0.22, 1.0))

	if sz > work:
		img_a.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_r.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
	return {
		"albedo": _to_tex(img_a),
		"roughness": _to_tex(img_r),
	}

static func _make_headlight_maps(sz: int) -> Dictionary:
	var work := mini(sz, 512)
	var img_a := Image.create(work, work, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(work, work, false, Image.FORMAT_RGBA8)

	# Rumah lampu smoked dark chrome
	img_a.fill(Color(0.10, 0.12, 0.15, 1.0))
	img_e.fill(Color(0.0, 0.0, 0.0, 1.0))

	# Mangkuk reflektor krom ganda
	var bowl_w := int(float(work) * 0.34)
	var bowl_h := int(float(work) * 0.50)
	var y_b := int(float(work) * 0.18)
	for bx_pct: float in [0.14, 0.54]:
		var bx := int(float(work) * bx_pct)
		img_a.fill_rect(Rect2i(bx, y_b, bowl_w, bowl_h), Color(0.72, 0.76, 0.84, 1.0))
		# Lensa proyektor tengah
		var px := bx + int(float(bowl_w) * 0.22)
		var py := y_b + int(float(bowl_h) * 0.20)
		var pw := int(float(bowl_w) * 0.56)
		var ph := int(float(bowl_h) * 0.60)
		img_a.fill_rect(Rect2i(px, py, pw, ph), Color(0.92, 0.96, 1.0, 1.0))
		img_e.fill_rect(Rect2i(px, py, pw, ph), Color(1.0, 0.96, 0.88, 1.0))

	# Garis LED DRL (Daytime Running Light) bagian bawah & samping
	var drl_h := maxi(6, int(float(work) * 0.10))
	img_a.fill_rect(Rect2i(int(float(work) * 0.08), int(float(work) * 0.78), int(float(work) * 0.84), drl_h), Color(0.96, 0.98, 1.0, 1.0))
	img_e.fill_rect(Rect2i(int(float(work) * 0.08), int(float(work) * 0.78), int(float(work) * 0.84), drl_h), Color(0.92, 0.97, 1.0, 1.0))

	if sz > work:
		img_a.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_e.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

static func _make_taillight_maps(sz: int) -> Dictionary:
	var work := mini(sz, 512)
	var img_a := Image.create(work, work, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(work, work, false, Image.FORMAT_RGBA8)

	img_a.fill(Color(0.24, 0.02, 0.03, 1.0))
	img_e.fill(Color(0.05, 0.0, 0.0, 1.0))

	# LED Light-bar atas & bawah khas sedan/SUV modern
	var bar_h := maxi(6, int(float(work) * 0.12))
	img_a.fill_rect(Rect2i(int(float(work) * 0.06), int(float(work) * 0.14), int(float(work) * 0.88), bar_h), Color(0.94, 0.10, 0.10, 1.0))
	img_a.fill_rect(Rect2i(int(float(work) * 0.06), int(float(work) * 0.74), int(float(work) * 0.88), bar_h), Color(0.94, 0.10, 0.10, 1.0))
	img_e.fill_rect(Rect2i(int(float(work) * 0.06), int(float(work) * 0.14), int(float(work) * 0.88), bar_h), Color(1.0, 0.12, 0.08, 1.0))
	img_e.fill_rect(Rect2i(int(float(work) * 0.06), int(float(work) * 0.74), int(float(work) * 0.88), bar_h), Color(1.0, 0.12, 0.08, 1.0))

	# Matriks dioda rem tengah
	for k in range(5):
		var dx := int(float(work) * (0.12 + float(k) * 0.16))
		var dw := int(float(work) * 0.11)
		var dy := int(float(work) * 0.36)
		var dh := int(float(work) * 0.28)
		img_a.fill_rect(Rect2i(dx, dy, dw, dh), Color(0.86, 0.08, 0.08, 1.0))
		img_e.fill_rect(Rect2i(dx, dy, dw, dh), Color(0.98, 0.14, 0.10, 1.0))

	if sz > work:
		img_a.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_e.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

static func _make_turn_maps(sz: int) -> Dictionary:
	var img_a := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img_a.fill(Color(0.45, 0.22, 0.02, 1.0))
	img_e.fill(Color(0.55, 0.26, 0.02, 1.0))

	var step := maxi(8, sz / 8)
	for y in range(0, sz, step):
		for x in range(0, sz, step):
			img_a.fill_rect(Rect2i(x + 2, y + 2, step - 4, step - 4), Color(0.96, 0.56, 0.06, 1.0))
			img_e.fill_rect(Rect2i(x + 2, y + 2, step - 4, step - 4), Color(1.0, 0.62, 0.04, 1.0))
	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

static func _make_grille_maps(sz: int) -> Dictionary:
	var work := mini(sz, 512)
	var img_a := Image.create(work, work, false, Image.FORMAT_RGBA8)
	var img_h := Image.create(work, work, false, Image.FORMAT_L8)
	var img_r := Image.create(work, work, false, Image.FORMAT_L8)

	# Backing rongga radiator hitam pekat matte
	img_a.fill(Color(0.02, 0.022, 0.028, 1.0))
	img_h.fill(Color(0.10, 0.10, 0.10, 1.0))
	img_r.fill(Color(0.85, 0.85, 0.85, 1.0))

	# Bilah kisi horizontal + rusuk vertikal bernuansa gelap metalik
	var rows := 10
	var row_h := maxi(6, work / rows)
	var slat_h := maxi(3, int(float(row_h) * 0.42))
	for r in range(rows):
		var y0 := r * row_h
		img_a.fill_rect(Rect2i(0, y0, work, slat_h), Color(0.14, 0.15, 0.18, 1.0))
		img_h.fill_rect(Rect2i(0, y0, work, slat_h), Color(0.86, 0.86, 0.86, 1.0))
		img_r.fill_rect(Rect2i(0, y0, work, slat_h), Color(0.28, 0.28, 0.28, 1.0))

	var cols := 12
	var col_w := maxi(6, work / cols)
	var rib_w := maxi(2, int(float(col_w) * 0.24))
	for c in range(cols):
		var x0 := c * col_w
		img_a.fill_rect(Rect2i(x0, 0, rib_w, work), Color(0.11, 0.12, 0.15, 1.0))
		img_h.fill_rect(Rect2i(x0, 0, rib_w, work), Color(0.68, 0.68, 0.68, 1.0))

	img_h.bump_map_to_normal_map(3.0)
	if sz > work:
		img_a.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_h.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
		img_r.resize(sz, sz, Image.INTERPOLATE_BILINEAR)
	return {
		"albedo": _to_tex(img_a),
		"normal": _to_tex(img_h),
		"roughness": _to_tex(img_r),
	}

static func _make_glass_map(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	# Tengah kaca film natural jernih agar detail jalan & kabin terlihat tajam siang maupun malam
	img.fill(Color(0.08, 0.14, 0.20, 0.15))
	# Bingkai keramik hitam (black frit) di sekeliling tepi kaca
	var border := maxi(6, int(float(sz) * 0.042))
	var frit := Color(0.02, 0.025, 0.03, 0.92)
	img.fill_rect(Rect2i(0, 0, sz, border), frit)
	img.fill_rect(Rect2i(0, sz - border, sz, border), frit)
	img.fill_rect(Rect2i(0, 0, border, sz), frit)
	img.fill_rect(Rect2i(sz - border, 0, border, sz), frit)
	return _to_tex(img)

static func _make_plate_map() -> ImageTexture:
	var w := 512
	var h := 160
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Plat nomor hitam anodized resmi Nusantara + bingkai perak
	img.fill(Color(0.04, 0.045, 0.055, 1.0))
	img.fill_rect(Rect2i(6, 6, w - 12, 5), Color(0.76, 0.78, 0.82, 1.0))
	img.fill_rect(Rect2i(6, h - 11, w - 12, 5), Color(0.76, 0.78, 0.82, 1.0))
	img.fill_rect(Rect2i(6, 6, 5, h - 12), Color(0.76, 0.78, 0.82, 1.0))
	img.fill_rect(Rect2i(w - 11, 6, 5, h - 12), Color(0.76, 0.78, 0.82, 1.0))

	# Karakter bitmap 5x7 crisp "B 1945 NR"
	var glyphs := {
		"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
		"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
		"9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
		"4": ["10001", "10001", "10001", "11111", "00001", "00001", "00001"],
		"5": ["11111", "10000", "10000", "11110", "00001", "00001", "11110"],
		"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
		"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	}
	var text_str := "B 1945 NR"
	var px_sz := 8
	var cur_x := 36
	var start_y := 26
	for ci in range(text_str.length()):
		var ch := text_str.substr(ci, 1)
		if ch == " ":
			cur_x += 22
			continue
		var rows: Array = glyphs.get(ch, [])
		for ry in range(rows.size()):
			var r_str: String = str(rows[ry])
			for rx in range(r_str.length()):
				if r_str.substr(rx, 1) == "1":
					img.fill_rect(Rect2i(cur_x + rx * px_sz, start_y + ry * px_sz, px_sz - 1, px_sz - 1), Color(0.94, 0.95, 0.97, 1.0))
		cur_x += 48
	# Garis kecil tahun masa berlaku di bagian bawah plat
	img.fill_rect(Rect2i(196, 114, 120, 14), Color(0.72, 0.74, 0.78, 1.0))
	return _to_tex(img)

static func _make_emblem_map(sz: int) -> ImageTexture:
	# Logo resmi NLRP untuk emblem kendaraan (fallback prosedural jika aset belum tersedia)
	if ResourceLoader.exists("res://assets/branding/app_icon.png"):
		var tex: Texture2D = load("res://assets/branding/app_icon.png") as Texture2D
		if tex != null:
			var src_img: Image = tex.get_image()
			if src_img != null and not src_img.is_empty():
				var copy_img: Image = src_img.duplicate() as Image
				if copy_img.is_compressed():
					copy_img.decompress()
				if copy_img.get_width() != sz or copy_img.get_height() != sz:
					copy_img.resize(sz, sz, Image.INTERPOLATE_LANCZOS)
				return ImageTexture.create_from_image(copy_img)
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.02, 0.04, 0.08, 1.0))
	var pad := int(float(sz) * 0.10)
	img.fill_rect(Rect2i(pad, pad, sz - pad * 2, sz - pad * 2), Color(0.10, 0.64, 0.98, 1.0))
	var pad2 := int(float(sz) * 0.16)
	img.fill_rect(Rect2i(pad2, pad2, sz - pad2 * 2, sz - pad2 * 2), Color(0.06, 0.10, 0.16, 1.0))
	var cy := int(float(sz) * 0.44)
	img.fill_rect(Rect2i(int(float(sz) * 0.24), cy - 12, int(float(sz) * 0.52), 18), Color(0.86, 0.93, 1.0, 1.0))
	img.fill_rect(Rect2i(int(float(sz) * 0.32), cy + 12, int(float(sz) * 0.36), 14), Color(0.12, 0.72, 1.0, 1.0))
	img.fill_rect(Rect2i(int(float(sz) * 0.45), int(float(sz) * 0.26), int(float(sz) * 0.10), int(float(sz) * 0.46)), Color(0.92, 0.96, 1.0, 1.0))
	return _to_tex(img)

static func _make_carbon_maps(sz: int) -> Dictionary:
	var img_a := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_h := Image.create(sz, sz, false, Image.FORMAT_L8)
	img_a.fill(Color(0.055, 0.060, 0.068, 1.0))
	img_h.fill(Color(0.32, 0.32, 0.32, 1.0))

	var cell := 8
	for y in range(0, sz, cell):
		var row_idx := y / cell
		for x in range(0, sz, cell):
			var col_idx := x / cell
			var phase := (col_idx + row_idx) % 4
			if phase == 0 or phase == 1:
				img_a.fill_rect(Rect2i(x, y, cell - 1, cell - 1), Color(0.115, 0.125, 0.142, 1.0))
				img_h.fill_rect(Rect2i(x, y, cell - 1, cell - 1), Color(0.78, 0.78, 0.78, 1.0))
			else:
				img_a.fill_rect(Rect2i(x, y, cell - 1, cell - 1), Color(0.072, 0.078, 0.088, 1.0))
				img_h.fill_rect(Rect2i(x, y, cell - 1, cell - 1), Color(0.44, 0.44, 0.44, 1.0))

	img_h.bump_map_to_normal_map(1.6)
	return {"albedo": _to_tex(img_a), "normal": _to_tex(img_h)}

static func _make_wood_maps(sz: int) -> Dictionary:
	var img_a := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_h := Image.create(sz, sz, false, Image.FORMAT_L8)
	img_a.fill(Color(0.24, 0.13, 0.065, 1.0))
	img_h.fill(Color(0.55, 0.55, 0.55, 1.0))

	for y in range(0, sz, 4):
		var shade := 0.85 + 0.25 * sin(float(y) * 0.22) + 0.12 * cos(float(y) * 0.07)
		var col := Color(0.24 * shade, 0.125 * shade, 0.060 * shade, 1.0)
		img_a.fill_rect(Rect2i(0, y, sz, 4), col)
		var h_v := clampf(0.42 + 0.24 * sin(float(y) * 0.22), 0.1, 0.9)
		img_h.fill_rect(Rect2i(0, y, sz, 4), Color(h_v, h_v, h_v, 1.0))

	for x in range(18, sz, 52):
		img_a.fill_rect(Rect2i(x, 0, 6, sz), Color(0.16, 0.08, 0.04, 0.42))

	img_h.bump_map_to_normal_map(0.9)
	return {"albedo": _to_tex(img_a), "normal": _to_tex(img_h)}

static func _make_carpet_normal(sz: int) -> ImageTexture:
	var img_h := Image.create(sz, sz, false, Image.FORMAT_L8)
	img_h.fill(Color(0.45, 0.45, 0.45, 1.0))
	var pitch := 8
	for y in range(0, sz, pitch):
		img_h.fill_rect(Rect2i(0, y, sz, 3), Color(0.84, 0.84, 0.84, 1.0))
		img_h.fill_rect(Rect2i(0, y + 4, sz, 2), Color(0.22, 0.22, 0.22, 1.0))
	img_h.bump_map_to_normal_map(1.8)
	return _to_tex(img_h)

static func _make_seat_leather_map(sz: int) -> ImageTexture:
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.88, 0.88, 0.90, 1.0))
	var step := 12
	for y in range(0, sz, step):
		for x in range(0, sz, step):
			img.fill_rect(Rect2i(x + 4, y + 4, 3, 3), Color(0.68, 0.68, 0.70, 1.0))
	# Garis jahitan ganda halus di tepi panel jok
	for sy in range(4, sz - 4, 10):
		img.fill_rect(Rect2i(10, sy, 3, 6), Color(0.98, 0.98, 0.98, 1.0))
		img.fill_rect(Rect2i(sz - 14, sy, 3, 6), Color(0.98, 0.98, 0.98, 1.0))
	return _to_tex(img)

static func _make_cluster_maps() -> Dictionary:
	# Panel instrumen digital & takometer/speedometer ganda ber-resolusi tajam (tanpa jarum statis; jarum 3D bergerak terpisah)
	var w := 512
	var h := 192
	var img_a := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img_a.fill(Color(0.025, 0.030, 0.042, 1.0))
	img_e.fill(Color(0.012, 0.018, 0.028, 1.0))

	# Bingkai dial kiri (RPM, cx=112) & kanan (KM/H, cx=400) + skala minor & mayor melingkar
	for cx: int in [112, 400]:
		var cy := 96
		for ri in range(48):
			var rang := (float(ri) / 48.0) * TAU
			var ox := int(round(float(cx) + cos(rang) * 74.0))
			var oy := int(round(float(cy) + sin(rang) * 74.0))
			img_a.fill_rect(Rect2i(ox - 2, oy - 2, 4, 4), Color(0.28, 0.34, 0.42, 1.0))
			img_e.fill_rect(Rect2i(ox - 1, oy - 1, 3, 3), Color(0.10, 0.24, 0.36, 1.0))

		for ti in range(25):
			var frac := float(ti) / 24.0
			var ang := lerpf(PI * 0.78, PI * 2.22, frac)
			var is_major := (ti % 2 == 0)
			var dist := 60.0 if is_major else 63.0
			var rx := int(round(float(cx) + cos(ang) * dist))
			var ry := int(round(float(cy) + sin(ang) * dist))
			var is_red := (cx == 112 and ti >= 19)
			var tick_col := Color(0.96, 0.18, 0.14, 1.0) if is_red else (Color(0.92, 0.96, 1.0, 1.0) if is_major else Color(0.22, 0.78, 0.96, 1.0))
			var sz_t := 6 if is_major else 4
			img_a.fill_rect(Rect2i(rx - sz_t / 2, ry - sz_t / 2, sz_t, sz_t), tick_col)
			img_e.fill_rect(Rect2i(rx - sz_t / 2, ry - sz_t / 2, sz_t, sz_t), tick_col)
		img_a.fill_rect(Rect2i(cx - 9, cy - 9, 18, 18), Color(0.22, 0.24, 0.28, 1.0))

	# Layar MID tengah (Info gigi, bahan bakar, suhu mesin, & odometer)
	img_a.fill_rect(Rect2i(198, 28, 116, 136), Color(0.04, 0.08, 0.13, 1.0))
	img_e.fill_rect(Rect2i(198, 28, 116, 136), Color(0.04, 0.15, 0.24, 1.0))
	img_a.fill_rect(Rect2i(212, 46, 88, 14), Color(0.20, 0.88, 0.96, 1.0))
	img_e.fill_rect(Rect2i(212, 46, 88, 14), Color(0.24, 0.92, 1.0, 1.0))
	img_a.fill_rect(Rect2i(224, 72, 64, 24), Color(0.12, 0.22, 0.34, 1.0))
	img_e.fill_rect(Rect2i(224, 72, 64, 24), Color(0.18, 0.34, 0.50, 1.0))
	# Bar indikator bahan bakar & suhu
	img_a.fill_rect(Rect2i(212, 126, 68, 10), Color(0.18, 0.86, 0.44, 1.0))
	img_e.fill_rect(Rect2i(212, 126, 68, 10), Color(0.20, 0.92, 0.48, 1.0))
	img_a.fill_rect(Rect2i(284, 126, 16, 10), Color(0.96, 0.68, 0.12, 1.0))
	img_e.fill_rect(Rect2i(284, 126, 16, 10), Color(0.96, 0.68, 0.12, 1.0))

	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

static func _make_ac_panel_maps() -> Dictionary:
	# Layar Infotainment GPS + Kisi Ventilasi AC + 3 Dial Pengatur Iklim
	var w := 320
	var h := 224
	var img_a := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img_a.fill(Color(0.055, 0.065, 0.080, 1.0))
	img_e.fill(Color(0.0, 0.0, 0.0, 1.0))

	# Layar head-unit navigasi atas + grid peta kota
	img_a.fill_rect(Rect2i(18, 12, w - 36, 106), Color(0.06, 0.10, 0.16, 1.0))
	img_e.fill_rect(Rect2i(18, 12, w - 36, 106), Color(0.07, 0.15, 0.24, 1.0))
	for gx in range(36, w - 36, 36):
		img_a.fill_rect(Rect2i(gx, 16, 2, 98), Color(0.10, 0.18, 0.26, 1.0))
		img_e.fill_rect(Rect2i(gx, 16, 2, 98), Color(0.10, 0.20, 0.30, 1.0))
	for gy in range(28, 112, 24):
		img_a.fill_rect(Rect2i(22, gy, w - 44, 2), Color(0.10, 0.18, 0.26, 1.0))
		img_e.fill_rect(Rect2i(22, gy, w - 44, 2), Color(0.10, 0.20, 0.30, 1.0))
	# Garis jalan navigasi & penanda rute
	img_a.fill_rect(Rect2i(42, 64, w - 84, 7), Color(0.20, 0.78, 0.95, 1.0))
	img_e.fill_rect(Rect2i(42, 64, w - 84, 7), Color(0.24, 0.84, 1.0, 1.0))
	img_a.fill_rect(Rect2i(150, 34, 20, 20), Color(0.22, 0.92, 0.56, 1.0))
	img_e.fill_rect(Rect2i(150, 34, 20, 20), Color(0.22, 0.92, 0.56, 1.0))
	# Bar status infotainment
	img_a.fill_rect(Rect2i(24, 16, 68, 8), Color(0.95, 0.72, 0.22, 1.0))
	img_e.fill_rect(Rect2i(24, 16, 68, 8), Color(0.95, 0.72, 0.22, 1.0))

	# Kisi lubang AC tengah (bilah horizontal)
	for vy: int in range(128, 168, 8):
		img_a.fill_rect(Rect2i(26, vy, 124, 4), Color(0.02, 0.02, 0.025, 1.0))
		img_a.fill_rect(Rect2i(170, vy, 124, 4), Color(0.02, 0.02, 0.025, 1.0))

	# 3 Tombol putar AC bercahaya cincin biru/merah
	for idx in range(3):
		var kx := 56 + idx * 92
		img_a.fill_rect(Rect2i(kx, 178, 28, 28), Color(0.18, 0.20, 0.24, 1.0))
		var ring_col := Color(0.95, 0.28, 0.20, 1.0) if idx == 2 else Color(0.22, 0.78, 0.98, 1.0)
		img_e.fill_rect(Rect2i(kx + 4, 182, 20, 20), ring_col)

	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

static func _make_brushed_metal_maps(sz: int) -> Dictionary:
	# Aluminium sikat halus horizontal untuk panel dasbor & konsol tengah supercar klasik
	var img_a := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_h := Image.create(sz, sz, false, Image.FORMAT_L8)
	var img_r := Image.create(sz, sz, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6409

	img_a.fill(Color(0.56, 0.58, 0.62, 1.0))
	img_h.fill(Color(0.50, 0.50, 0.50, 1.0))
	img_r.fill(Color(0.32, 0.32, 0.32, 1.0))

	for y in range(0, sz, 2):
		var v := rng.randf_range(-0.07, 0.07)
		var base_c := clampf(0.58 + v, 0.44, 0.72)
		img_a.fill_rect(Rect2i(0, y, sz, 2), Color(base_c, base_c + 0.015, base_c + 0.035, 1.0))
		var h_c := clampf(0.50 + v * 2.2, 0.20, 0.80)
		img_h.fill_rect(Rect2i(0, y, sz, 2), Color(h_c, h_c, h_c, 1.0))
		var r_c := clampf(0.30 - v * 0.6, 0.18, 0.42)
		img_r.fill_rect(Rect2i(0, y, sz, 2), Color(r_c, r_c, r_c, 1.0))

	# Sekrup / rivet pengencang halus di sudut pelat logam
	for sx: int in [10, sz - 18]:
		for sy: int in [10, sz - 18]:
			img_a.fill_rect(Rect2i(sx, sy, 8, 8), Color(0.34, 0.36, 0.40, 1.0))
			img_a.fill_rect(Rect2i(sx + 2, sy + 3, 4, 2), Color(0.16, 0.17, 0.20, 1.0))

	img_h.bump_map_to_normal_map(1.1)
	return {"albedo": _to_tex(img_a), "normal": _to_tex(img_h), "roughness": _to_tex(img_r)}

static func _make_classic_gt_leather_map(sz: int) -> ImageTexture:
	# Tekstur jok kulit GT retro beralur horizontal + jahitan perak-kelabu klasik
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.13, 0.135, 0.15, 1.0))

	var pleat_h := maxi(16, sz / 8)
	for py in range(0, sz, pleat_h):
		img.fill_rect(Rect2i(14, py, sz - 28, 3), Color(0.06, 0.065, 0.075, 1.0))
		img.fill_rect(Rect2i(14, py + 3, sz - 28, 3), Color(0.20, 0.21, 0.23, 1.0))
		# Perforasi ventilasi kulit klasik di bagian tengah panel
		for px in range(26, sz - 26, 12):
			for ppy in range(py + 7, mini(sz - 4, py + pleat_h - 3), 8):
				img.fill_rect(Rect2i(px, ppy, 2, 2), Color(0.06, 0.065, 0.075, 1.0))

	# Jahitan ganda rapi di sisi kiri dan kanan panel kulit
	for sy in range(4, sz - 4, 9):
		img.fill_rect(Rect2i(8, sy, 3, 5), Color(0.58, 0.60, 0.64, 1.0))
		img.fill_rect(Rect2i(sz - 12, sy, 3, 5), Color(0.58, 0.60, 0.64, 1.0))
	return _to_tex(img)

static func _make_classic_cluster_maps() -> Dictionary:
	# Klaster analog GT klasik: 2 dial utama berbingkai cincin krom + 3 dial kecil tengah + lampu amber hangat
	var w := 512
	var h := 192
	var img_a := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img_a.fill(Color(0.055, 0.060, 0.072, 1.0))
	img_e.fill(Color(0.015, 0.012, 0.008, 1.0))

	for cx: int in [112, 400]:
		var cy := 96
		for ri in range(60):
			var rang := (float(ri) / 60.0) * TAU
			var ox := int(round(float(cx) + cos(rang) * 76.0))
			var oy := int(round(float(cy) + sin(rang) * 76.0))
			img_a.fill_rect(Rect2i(ox - 3, oy - 3, 6, 6), Color(0.76, 0.78, 0.84, 1.0))
			img_e.fill_rect(Rect2i(ox - 1, oy - 1, 2, 2), Color(0.24, 0.18, 0.08, 1.0))

		for ti in range(25):
			var frac := float(ti) / 24.0
			var ang := lerpf(PI * 0.78, PI * 2.22, frac)
			var is_major := (ti % 2 == 0)
			var dist := 59.0 if is_major else 63.0
			var rx := int(round(float(cx) + cos(ang) * dist))
			var ry := int(round(float(cy) + sin(ang) * dist))
			var is_red := (cx == 112 and ti >= 20)
			var tick_col := Color(0.96, 0.24, 0.14, 1.0) if is_red else (Color(0.96, 0.86, 0.62, 1.0) if is_major else Color(0.72, 0.62, 0.42, 1.0))
			var sz_t := 6 if is_major else 4
			img_a.fill_rect(Rect2i(rx - sz_t / 2, ry - sz_t / 2, sz_t, sz_t), tick_col)
			img_e.fill_rect(Rect2i(rx - sz_t / 2, ry - sz_t / 2, sz_t, sz_t), tick_col)
		img_a.fill_rect(Rect2i(cx - 10, cy - 10, 20, 20), Color(0.70, 0.72, 0.76, 1.0))

	# 3 dial bulat kecil tengah (Oli, Suhu Air, Bensin) bergaya retro GT
	for sub_y: int in [44, 96, 148]:
		var scx := 256
		for sri in range(28):
			var ang := (float(sri) / 28.0) * TAU
			var ox := int(round(float(scx) + cos(ang) * 20.0))
			var oy := int(round(float(sub_y) + sin(ang) * 20.0))
			img_a.fill_rect(Rect2i(ox - 2, oy - 2, 4, 4), Color(0.72, 0.74, 0.80, 1.0))
		img_a.fill_rect(Rect2i(scx - 14, sub_y - 14, 28, 28), Color(0.03, 0.035, 0.045, 1.0))
		img_e.fill_rect(Rect2i(scx - 10, sub_y - 2, 20, 4), Color(0.95, 0.72, 0.34, 1.0))
		img_a.fill_rect(Rect2i(scx - 2, sub_y - 10, 4, 12), Color(0.96, 0.30, 0.16, 1.0))

	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

static func _make_classic_console_maps() -> Dictionary:
	# Konsol tengah brushed aluminum dengan radio klasik bergaya 60an, kisi ventilasi krom, dan sakelar toggle
	var w := 320
	var h := 224
	var img_a := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_e := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img_a.fill(Color(0.36, 0.38, 0.42, 1.0))
	img_e.fill(Color(0.0, 0.0, 0.0, 1.0))

	# Bingkai pelat brushed metal luar
	img_a.fill_rect(Rect2i(10, 10, w - 20, h - 20), Color(0.10, 0.11, 0.13, 1.0))
	img_a.fill_rect(Rect2i(16, 16, w - 32, 62), Color(0.46, 0.48, 0.52, 1.0))
	# Kisi speaker & ventilasi klasik atas
	for vy: int in range(24, 68, 7):
		img_a.fill_rect(Rect2i(28, vy, w - 56, 3), Color(0.04, 0.045, 0.055, 1.0))

	# Tape / Radio Tuner Analog klasik bercahaya amber lembut
	img_a.fill_rect(Rect2i(24, 90, w - 48, 52), Color(0.04, 0.045, 0.055, 1.0))
	img_a.fill_rect(Rect2i(76, 104, w - 152, 22), Color(0.14, 0.12, 0.08, 1.0))
	img_e.fill_rect(Rect2i(76, 104, w - 152, 22), Color(0.75, 0.56, 0.24, 1.0))
	img_a.fill_rect(Rect2i(150, 104, 4, 22), Color(0.96, 0.26, 0.16, 1.0))
	img_e.fill_rect(Rect2i(150, 104, 4, 22), Color(0.96, 0.26, 0.16, 1.0))
	# 2 kenop putar krom radio kiri & kanan
	img_a.fill_rect(Rect2i(38, 102, 24, 24), Color(0.78, 0.80, 0.84, 1.0))
	img_a.fill_rect(Rect2i(w - 62, 102, 24, 24), Color(0.78, 0.80, 0.84, 1.0))

	# Baris 5 sakelar toggle krom & lampu pilot klasik
	for si in range(5):
		var sx := 44 + si * 54
		img_a.fill_rect(Rect2i(sx, 162, 18, 36), Color(0.68, 0.70, 0.75, 1.0))
		img_a.fill_rect(Rect2i(sx + 5, 170, 8, 20), Color(0.92, 0.94, 0.98, 1.0))
		var ind_c := Color(0.96, 0.34, 0.18, 1.0) if si == 0 else Color(0.32, 0.88, 0.42, 1.0)
		img_e.fill_rect(Rect2i(sx + 4, 150, 10, 6), ind_c)

	return {"albedo": _to_tex(img_a), "emission": _to_tex(img_e)}

