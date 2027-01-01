class_name NusantaraPBRMaterials
extends RefCounted

## Pustaka Material PBR Realistis (Non-Kartun / Photorealistic Palette):
## - Tekstur 512px aspal jalan raya dengan agregat batu, jejak ban, & roughness map
## - Rumput tropis alami & tanah berbutir (warna terdesaturasi natural, bukan hijau neon)
## - Fasad gedung dengan gradien kaca reflektif, tirai interior, mullion, & weathering beton
## - Tekstur daun alpha-cutout organik & kulit kayu kasar untuk pohon non-kartun
## - Peta normal serat kain untuk pakaian & kulit karakter realistis.

const FOLIAGE_WIND_SHADER := preload("res://resources/graphics/foliage_wind.gdshader")

var _cache: Dictionary = {}
var _mat_cache: Dictionary = {}
var _window_emissive_mats: Array[StandardMaterial3D] = []
var _night_bulb_mats: Array[StandardMaterial3D] = []
var _road_mats: Array[StandardMaterial3D] = []
var _asphalt_dry_rough: ImageTexture = null
var _asphalt_wet_rough: ImageTexture = null
var _asphalt_main_mat: StandardMaterial3D = null

func _make_normal_noise(freq: float, bump: float, tex_size: int = 256, octaves: int = 4) -> NoiseTexture2D:
	var is_android := OS.get_name() == "Android"
	var eff_size := mini(tex_size, 128) if is_android else tex_size
	var eff_oct := mini(octaves, 2) if is_android else octaves
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = eff_oct

	var tex := NoiseTexture2D.new()
	tex.width = eff_size
	tex.height = eff_size
	tex.seamless = true
	tex.as_normal_map = true
	tex.bump_strength = bump
	tex.noise = n
	return tex

func _make_albedo_noise(col_a: Color, col_b: Color, freq: float, tex_size: int = 256, octaves: int = 4) -> NoiseTexture2D:
	var is_android := OS.get_name() == "Android"
	var eff_size := mini(tex_size, 128) if is_android else tex_size
	var eff_oct := mini(octaves, 2) if is_android else octaves
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = eff_oct

	var grad := Gradient.new()
	grad.set_color(0, col_a)
	grad.set_color(1, col_b)

	var tex := NoiseTexture2D.new()
	tex.width = eff_size
	tex.height = eff_size
	tex.seamless = true
	tex.color_ramp = grad
	tex.noise = n
	return tex

func _make_asphalt_textures() -> Dictionary:
	var sz := 128 if OS.get_name() == "Android" else 256
	var img_a := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var img_r := Image.create(sz, sz, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40419

	var img_wet_r := Image.create(sz, sz, false, Image.FORMAT_L8)
	var n_puddle := FastNoiseLite.new()
	n_puddle.seed = 9031
	n_puddle.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_puddle.fractal_octaves = 2 if OS.get_name() == "Android" else 3
	n_puddle.frequency = 0.024

	for y in range(sz):
		for x in range(sz):
			var u := float(x) / float(sz)
			var v := float(y) / float(sz)
			# Jejak ban gelap di dua lajur + variasi tambalan aspal halus
			var track_l := exp(-pow((u - 0.26) * 7.5, 2.0))
			var track_r := exp(-pow((u - 0.74) * 7.5, 2.0))
			var wear := clampf(track_l + track_r, 0.0, 1.0)
			var patch_wave := sin(u * 12.56 + sin(v * 6.28) * 1.4) * 0.012
			var grit := rng.randf_range(-0.048, 0.048)
			var speckle := 0.045 if rng.randf() < 0.09 else 0.0
			var base_v := clampf(0.160 - wear * 0.035 + patch_wave + grit + speckle, 0.06, 0.28)
			img_a.set_pixel(x, y, Color(base_v, base_v * 1.01, base_v * 1.04, 1.0))
			# Jejak ban sedikit lebih halus/mengkilap saat kena matahari
			var rough_v := clampf(0.89 - wear * 0.18 + grit * 0.5, 0.50, 0.96)
			img_r.set_pixel(x, y, Color(rough_v, rough_v, rough_v, 1.0))
			# Peta genangan air hujan: cekungan & jejak ban sangat mengkilap (0.04) vs aspal basah (0.34)
			var pud_n := n_puddle.get_noise_2d(float(x), float(y)) + wear * 0.22
			var wet_v := 0.045 if pud_n > 0.18 else lerpf(0.36, 0.14, clampf((pud_n + 0.1) * 2.0, 0.0, 1.0))
			img_wet_r.set_pixel(x, y, Color(wet_v, wet_v, wet_v, 1.0))

	# Tambahkan retakan tipis tambalan aspal (tar sealant) agar jalan terasa nyata
	for _c in range(6):
		var cx := rng.randi_range(24, sz - 24)
		var cy := rng.randi_range(0, sz - 1)
		for step in range(42):
			cx = posmod(cx + rng.randi_range(-1, 1), sz)
			cy = posmod(cy + 1, sz)
			img_a.set_pixel(cx, cy, Color(0.065, 0.068, 0.075, 1.0))
			img_r.set_pixel(cx, cy, Color(0.42, 0.42, 0.42, 1.0))
			img_wet_r.set_pixel(cx, cy, Color(0.08, 0.08, 0.08, 1.0))

	_asphalt_dry_rough = ImageTexture.create_from_image(img_r)
	_asphalt_wet_rough = ImageTexture.create_from_image(img_wet_r)
	return {
		"albedo": ImageTexture.create_from_image(img_a),
		"roughness": _asphalt_dry_rough,
	}

func _make_facade_textures(wall_col: Color, glass_col: Color, cols: int, rows: int, is_skyscraper: bool) -> Dictionary:
	var w := 256 if OS.get_name() == "Android" else 384
	var h := 256 if OS.get_name() == "Android" else 384
	var img_albedo := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var img_rough := Image.create(w, h, false, Image.FORMAT_L8)
	var img_emis := Image.create(w, h, false, Image.FORMAT_RGBA8)

	img_albedo.fill(wall_col)
	img_rough.fill(Color(0.86, 0.86, 0.86, 1.0))
	img_emis.fill(Color(0, 0, 0, 1))

	var cell_w := int(float(w) / float(maxi(cols, 1)))
	var cell_h := int(float(h) / float(maxi(rows, 1)))
	var pad_x := maxi(4, int(cell_w * 0.14))
	var pad_y := maxi(6, int(cell_h * 0.18))

	var rng := RandomNumberGenerator.new()
	rng.seed = int(wall_col.to_rgba32()) ^ (cols * 131 + rows * 47)

	# Tekstur butiran beton halus di seluruh dinding luar
	var grain_count := 1000 if OS.get_name() == "Android" else 2400
	for i in range(grain_count):
		var px := rng.randi_range(0, w - 1)
		var py := rng.randi_range(0, h - 1)
		var d := rng.randf_range(-0.04, 0.04)
		var c := wall_col.lightened(d) if d > 0.0 else wall_col.darkened(-d)
		img_albedo.set_pixel(px, py, c)

	for r in range(rows):
		var y0 := r * cell_h
		var cornice_h := maxi(3, int(cell_h * 0.09))
		# Ledge beton + bayangan ambient occlusion di bawahnya + weathering tipis
		img_albedo.fill_rect(Rect2i(0, y0, w, cornice_h), wall_col.lightened(0.08))
		img_albedo.fill_rect(Rect2i(0, y0 + cornice_h, w, maxi(2, int(cornice_h * 0.7))), wall_col.darkened(0.24))

		for c in range(cols):
			var x0 := c * cell_w
			var wx := x0 + pad_x
			var wy := y0 + pad_y
			var ww := maxi(8, cell_w - pad_x * 2)
			var wh := maxi(8, cell_h - pad_y * 2)

			# Bingkai aluminium gelap sekeliling kaca
			img_albedo.fill_rect(Rect2i(wx - 2, wy - 2, ww + 4, wh + 4), Color(0.11, 0.12, 0.14))
			img_rough.fill_rect(Rect2i(wx - 2, wy - 2, ww + 4, wh + 4), Color(0.42, 0.42, 0.42))

			# Kaca bergradien dalam ruangan (gelap di bawah, pantulan langit/awan halus di atas)
			var room_tint := rng.randf_range(-0.04, 0.05)
			var base_glass := glass_col.darkened(0.45)
			if room_tint > 0.0:
				base_glass = base_glass.lightened(room_tint)
			img_albedo.fill_rect(Rect2i(wx, wy, ww, wh), base_glass)
			# Pantulan langit diagonal / atas pada kaca
			img_albedo.fill_rect(Rect2i(wx, wy, ww, maxi(3, int(wh * 0.34))), base_glass.lerp(Color(0.42, 0.54, 0.66), 0.32))
			# Tirai/blinds interior acak di beberapa lantai
			if rng.randf() < 0.45:
				var blind_h := rng.randi_range(int(wh * 0.2), int(wh * 0.65))
				img_albedo.fill_rect(Rect2i(wx + 1, wy + 1, ww - 2, blind_h), Color(0.28, 0.30, 0.33))

			# Palang mullion vertikal & horizontal di tengah jendela
			if ww >= 16:
				img_albedo.fill_rect(Rect2i(wx + int(float(ww) * 0.5) - 1, wy, 2, wh), Color(0.11, 0.12, 0.14))
			if wh >= 18:
				img_albedo.fill_rect(Rect2i(wx, wy + int(float(wh) * 0.52) - 1, ww, 2), Color(0.11, 0.12, 0.14))
			# Grime / bayangan AO halus tepat di bawah ambang jendela
			img_albedo.fill_rect(Rect2i(wx - 1, wy + wh + 2, ww + 2, 3), wall_col.darkened(0.22))
			# Kaca sangat mengkilap (roughness sangat rendah) vs beton kasar -> kontras PBR nyata!
			img_rough.fill_rect(Rect2i(wx, wy, ww, wh), Color(0.05, 0.05, 0.05))

			# Lampu interior hangat saat malam hari
			var lit_prob := 0.52 if is_skyscraper else 0.38
			if rng.randf() < lit_prob:
				var warm := Color(1.0, rng.randf_range(0.76, 0.88), rng.randf_range(0.44, 0.62))
				img_emis.fill_rect(Rect2i(wx + 2, wy + 2, maxi(2, ww - 4), maxi(2, wh - 4)), warm)

	return {
		"albedo": ImageTexture.create_from_image(img_albedo),
		"roughness": ImageTexture.create_from_image(img_rough),
		"emission": ImageTexture.create_from_image(img_emis),
	}

func _make_paving_texture(base_a: Color, base_b: Color) -> ImageTexture:
	var is_android := OS.get_name() == "Android"
	var w := 128 if is_android else 256
	var img := Image.create(w, w, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8812
	img.fill(base_a)
	var dots := 1200 if is_android else 3600
	for i in range(dots):
		var px := rng.randi_range(0, w - 1)
		var py := rng.randi_range(0, w - 1)
		var d := rng.randf_range(-0.06, 0.06)
		img.set_pixel(px, py, base_a.lightened(d) if d > 0.0 else base_a.darkened(-d))
	var step := 16 if is_android else 32
	for y in range(0, w, step):
		img.fill_rect(Rect2i(0, y, w, 2), base_b)
	for x in range(0, w, step):
		img.fill_rect(Rect2i(x, 0, 2, w), base_b)
	return ImageTexture.create_from_image(img)

func _make_foliage_cluster_texture(col_dark: Color, col_light: Color) -> ImageTexture:
	var is_android := OS.get_name() == "Android"
	var sz := 128 if is_android else 192
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = int(col_dark.to_rgba32()) ^ 9123

	# Gambar puluhan helai daun bervariasi dengan alpha bersih untuk daun tropis realistis
	var leaf_count := 85 if is_android else 135
	for i in range(leaf_count):
		var cx := rng.randf_range(0.18, 0.82) * sz
		var cy := rng.randf_range(0.18, 0.82) * sz
		var dist_center := Vector2(cx - sz * 0.5, cy - sz * 0.5).length() / (sz * 0.45)
		if dist_center > 1.0:
			continue
		var rx := rng.randf_range(9.0, 20.0)
		var ry := rng.randf_range(5.0, 12.0)
		var ang := rng.randf_range(0.0, TAU)
		var tint := col_dark.lerp(col_light, rng.randf_range(0.0, 1.0))
		if dist_center < 0.45:
			tint = tint.darkened(0.22) # Ambient occlusion alami di bagian dalam tajuk daun

		var ca := cos(ang)
		var sa := sin(ang)
		var r_max := ceili(maxf(rx, ry)) + 1
		for dy in range(-r_max, r_max + 1):
			for dx in range(-r_max, r_max + 1):
				var px := int(cx) + dx
				var py := int(cy) + dy
				if px < 0 or px >= sz or py < 0 or py >= sz:
					continue
				var lx := dx * ca + dy * sa
				var ly := -dx * sa + dy * ca
				if (lx * lx) / (rx * rx) + (ly * ly) / (ry * ry) <= 1.0:
					img.set_pixel(px, py, Color(tint.r, tint.g, tint.b, 1.0))

	return ImageTexture.create_from_image(img)

func _make_grass_tuft_texture() -> ImageTexture:
	var sz := 96 if OS.get_name() == "Android" else 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 67419

	# 20 helai rumput tropis & ilalang alami meruncing ke atas (UV.y=0 atas, UV.y=1 pangkal)
	for _b in range(20):
		var bx := rng.randf_range(0.16, 0.84) * sz
		var tip_dx := rng.randf_range(-20.0, 20.0)
		var blade_h := rng.randf_range(0.48, 0.90) * sz
		var base_w := rng.randf_range(2.2, 4.0)
		var c_bot := Color(0.10, 0.16, 0.06).lerp(Color(0.16, 0.22, 0.09), rng.randf())
		var c_top := Color(0.24, 0.31, 0.12).lerp(Color(0.36, 0.38, 0.16), rng.randf())

		var steps := int(blade_h)
		for s in range(steps):
			var t := float(s) / maxf(float(steps), 1.0) # 0 = pangkal bawah, 1 = ujung atas
			var py := sz - 1 - s
			if py < 0 or py >= sz:
				continue
			var cx := bx + tip_dx * (t * t)
			var half_w := base_w * (1.0 - t * 0.92)
			var col := c_bot.lerp(c_top, t)
			for ix in range(int(floor(cx - half_w)), int(ceil(cx + half_w)) + 1):
				if ix >= 0 and ix < sz:
					img.set_pixel(ix, py, Color(col.r, col.g, col.b, 1.0))

	return ImageTexture.create_from_image(img)

func _load_photo_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		return load(res_path) as Texture2D
	return null

func get_asphalt_road() -> StandardMaterial3D:
	return _get_or_create("asphalt_main", func() -> StandardMaterial3D:
		var texs := _make_asphalt_textures()
		var photo := _load_photo_tex("res://assets/textures/tex_asphalt_road.jpg")
		var m := StandardMaterial3D.new()
		m.albedo_texture = photo if photo != null else texs["albedo"]
		m.roughness_texture = texs["roughness"]
		m.roughness = 1.0
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.38, 4.4, 256, 4)
		m.normal_scale = 0.95
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.16, 0.16, 0.16)
		_asphalt_main_mat = m
		_road_mats.append(m)
		return m
	)

func get_sidewalk() -> StandardMaterial3D:
	return _get_or_create("sidewalk_paver", func() -> StandardMaterial3D:
		var photo := _load_photo_tex("res://assets/textures/tex_granite_paver.jpg")
		var m := StandardMaterial3D.new()
		m.albedo_texture = photo if photo != null else _make_paving_texture(Color(0.42, 0.41, 0.39), Color(0.26, 0.25, 0.24))
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.26, 2.8, 128)
		m.roughness = 0.84
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.28, 0.28, 0.28)
		return m
	)

func get_curb_concrete() -> StandardMaterial3D:
	return _get_or_create("curb_concrete", func() -> StandardMaterial3D:
		var photo := _load_photo_tex("res://assets/textures/tex_concrete_panel.jpg")
		var m := StandardMaterial3D.new()
		m.albedo_texture = photo if photo != null else _make_albedo_noise(Color(0.32, 0.32, 0.31), Color(0.46, 0.45, 0.43), 0.22, 128, 4)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.28, 3.0, 128)
		m.roughness = 0.84
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.35, 0.35, 0.35)
		return m
	)

func get_grass_terrain() -> StandardMaterial3D:
	return _get_or_create("grass_terrain", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		# Warna rumput & tanah tropis terdesaturasi alami (bukan hijau kartun cerah!)
		m.albedo_texture = _make_albedo_noise(Color(0.14, 0.19, 0.09), Color(0.25, 0.29, 0.14), 0.11, 256, 5)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.24, 3.8, 256, 4)
		m.roughness = 0.95
		m.uv1_scale = Vector3(42, 42, 42)
		return m
	)

func get_sand_beach() -> StandardMaterial3D:
	return _get_or_create("sand_beach", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.56, 0.49, 0.36), Color(0.70, 0.63, 0.48), 0.14, 256, 4)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.28, 2.8, 256, 3)
		m.roughness = 0.92
		m.uv1_scale = Vector3(24, 24, 24)
		return m
	)

func get_rock_mountain() -> StandardMaterial3D:
	return _get_or_create("rock_mountain", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.16, 0.18, 0.17), Color(0.32, 0.30, 0.26), 0.08, 256, 5)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.15, 7.2, 256, 5)
		m.roughness = 0.94
		m.vertex_color_use_as_albedo = true
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.06, 0.06, 0.06)
		return m
	)

func get_forest_floor() -> StandardMaterial3D:
	return _get_or_create("forest_floor", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.09, 0.15, 0.07), Color(0.18, 0.24, 0.11), 0.12, 256, 5)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.24, 4.0, 256, 4)
		m.roughness = 0.96
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.03, 0.03, 0.03)
		return m
	)

func get_desert_sand() -> StandardMaterial3D:
	return _get_or_create("desert_sand", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.68, 0.54, 0.33), Color(0.82, 0.68, 0.44), 0.10, 256, 4)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.22, 3.0, 256, 3)
		m.roughness = 0.94
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.025, 0.025, 0.025)
		return m
	)

func get_snow_peak() -> StandardMaterial3D:
	return _get_or_create("snow_peak", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.82, 0.86, 0.92), Color(0.95, 0.97, 1.0), 0.14, 128, 3)
		m.roughness = 0.82
		m.metallic = 0.02
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.04, 0.04, 0.04)
		return m
	)

func get_red_mesa() -> StandardMaterial3D:
	return _get_or_create("red_mesa", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.56, 0.27, 0.16), Color(0.72, 0.40, 0.24), 0.12, 128, 4)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.20, 5.2, 128, 4)
		m.roughness = 0.92
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.04, 0.04, 0.04)
		return m
	)

func get_cactus_green() -> StandardMaterial3D:
	return _get_or_create("cactus_green", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.22, 0.42, 0.19)
		m.roughness = 0.86
		return m
	)

func get_alpine_water() -> StandardMaterial3D:
	return _get_or_create("alpine_water", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.10, 0.46, 0.56, 0.86)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.05
		m.metallic = 0.30
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.20, 1.2, 128, 3)
		return m
	)

func get_waterfall_foam() -> StandardMaterial3D:
	return _get_or_create("waterfall_foam", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.84, 0.93, 1.0, 0.78)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.68, 0.84, 1.0)
		m.emission_energy_multiplier = 0.42
		m.roughness = 0.25
		return m
	)

func get_pine_foliage() -> StandardMaterial3D:
	return _get_or_create("pine_foliage", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.10, 0.24, 0.12)
		m.roughness = 0.86
		return m
	)

func get_rainforest_foliage() -> StandardMaterial3D:
	return _get_or_create("rainforest_foliage", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.11, 0.28, 0.10)
		m.roughness = 0.84
		return m
	)

func get_bark_material() -> StandardMaterial3D:
	return _get_or_create("tree_bark", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.17, 0.12, 0.08), Color(0.29, 0.22, 0.16), 0.22, 128, 4)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.32, 4.8, 128, 4)
		m.roughness = 0.94
		m.uv1_scale = Vector3(2, 4, 2)
		return m
	)

func get_foliage_material(is_palm: bool = false) -> Material:
	var key := "foliage_wind_palm" if is_palm else "foliage_wind_trop"
	if _mat_cache.has(key):
		return _mat_cache[key] as Material
	var c_dark := Color(0.09, 0.20, 0.08) if not is_palm else Color(0.11, 0.25, 0.09)
	var c_light := Color(0.18, 0.32, 0.12) if not is_palm else Color(0.24, 0.37, 0.14)
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_WIND_SHADER
	sm.set_shader_parameter("albedo_tex", _make_foliage_cluster_texture(c_dark, c_light))
	sm.set_shader_parameter("normal_tex", _make_normal_noise(0.28, 2.0, 128, 3))
	sm.set_shader_parameter("alpha_scissor", 0.42)
	sm.set_shader_parameter("wind_speed", 1.75 if is_palm else 1.45)
	sm.set_shader_parameter("wind_strength", 0.14 if is_palm else 0.08)
	sm.set_shader_parameter("root_anchor", 0.35 if is_palm else 0.20)
	sm.set_shader_parameter("roughness_val", 0.78)
	_mat_cache[key] = sm
	return sm

func get_grass_tuft_material() -> Material:
	var key := "grass_tuft_wind"
	if _mat_cache.has(key):
		return _mat_cache[key] as Material
	var sm := ShaderMaterial.new()
	sm.shader = FOLIAGE_WIND_SHADER
	sm.set_shader_parameter("albedo_tex", _make_grass_tuft_texture())
	sm.set_shader_parameter("normal_tex", _make_normal_noise(0.32, 1.6, 64, 2))
	sm.set_shader_parameter("alpha_scissor", 0.40)
	sm.set_shader_parameter("wind_speed", 1.95)
	sm.set_shader_parameter("wind_strength", 0.13)
	sm.set_shader_parameter("root_anchor", 1.0)
	sm.set_shader_parameter("roughness_val", 0.85)
	_mat_cache[key] = sm
	return sm

func get_beach_rock_material() -> StandardMaterial3D:
	return _get_or_create("beach_rock_karang", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.20, 0.19, 0.18), Color(0.38, 0.36, 0.32), 0.16, 128, 4)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.26, 6.2, 128, 4)
		m.roughness = 0.88
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.35, 0.35, 0.35)
		return m
	)

func get_dirt_trail_material() -> StandardMaterial3D:
	return _get_or_create("dirt_trail_gravel", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(Color(0.28, 0.22, 0.16), Color(0.42, 0.35, 0.26), 0.24, 256, 5)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.36, 4.5, 256, 4)
		m.roughness = 0.94
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.25, 0.25, 0.25)
		_road_mats.append(m)
		return m
	)

func get_fabric_normal() -> NoiseTexture2D:
	return _make_normal_noise(0.65, 1.8, 128, 3)

func get_skyscraper_glass(tint: Color, repeat_uv: Vector3 = Vector3(3, 7, 1)) -> StandardMaterial3D:
	var key := "facade_sky_%s_%s" % [tint.to_html(false), str(repeat_uv)]
	return _get_or_create(key, func() -> StandardMaterial3D:
		var texs := _make_facade_textures(tint.darkened(0.45), tint, 6, 8, true)
		var m := StandardMaterial3D.new()
		m.albedo_texture = texs["albedo"]
		m.roughness_texture = texs["roughness"]
		m.roughness = 1.0
		m.metallic = 0.62
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.18, 1.5, 128)
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = texs["emission"]
		m.emission = Color(1.0, 1.0, 1.0)
		m.emission_energy_multiplier = 0.0
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.07 * repeat_uv.x, 0.035 * repeat_uv.y, 0.07 * repeat_uv.x)
		_window_emissive_mats.append(m)
		return m
	)

func get_urban_facade(wall_col: Color, cols: int = 5, rows: int = 4) -> StandardMaterial3D:
	var key := "facade_urb_%s_%d_%d" % [wall_col.to_html(false), cols, rows]
	return _get_or_create(key, func() -> StandardMaterial3D:
		var desat_wall := wall_col.lerp(Color(wall_col.get_luminance(), wall_col.get_luminance(), wall_col.get_luminance()), 0.25)
		var texs := _make_facade_textures(desat_wall, Color(0.14, 0.22, 0.29), cols, rows, false)
		var m := StandardMaterial3D.new()
		m.albedo_texture = texs["albedo"]
		m.roughness_texture = texs["roughness"]
		m.roughness = 1.0
		m.metallic = 0.14
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.19, 2.1, 128)
		m.emission_enabled = true
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission_texture = texs["emission"]
		m.emission = Color(1.0, 1.0, 1.0)
		m.emission_energy_multiplier = 0.0
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.11, 0.11, 0.11)
		_window_emissive_mats.append(m)
		return m
	)

func get_building_concrete(col: Color) -> StandardMaterial3D:
	var key := "concrete_" + col.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var photo := _load_photo_tex("res://assets/textures/tex_concrete_panel.jpg")
		var m := StandardMaterial3D.new()
		if photo != null:
			m.albedo_color = col
			m.albedo_texture = photo
		else:
			m.albedo_texture = _make_albedo_noise(col.darkened(0.16), col.lightened(0.05), 0.16, 128)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.20, 2.8, 128)
		m.roughness = 0.82
		m.metallic = 0.04
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.18, 0.18, 0.18)
		return m
	)

func get_travertine_stone(col: Color = Color(0.95, 0.92, 0.86)) -> StandardMaterial3D:
	var key := "travertine_" + col.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var photo := _load_photo_tex("res://assets/textures/tex_travertine_stone.jpg")
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.albedo_texture = photo if photo != null else _make_albedo_noise(col.darkened(0.14), col.lightened(0.04), 0.14, 128)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.18, 2.2, 128)
		m.roughness = 0.62
		m.metallic = 0.04
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.20, 0.20, 0.20)
		return m
	)

func get_teak_wood(col: Color = Color(0.92, 0.84, 0.74)) -> StandardMaterial3D:
	var key := "teak_" + col.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var photo := _load_photo_tex("res://assets/textures/tex_teak_slats.jpg")
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.albedo_texture = photo if photo != null else _make_albedo_noise(Color(0.42, 0.26, 0.14), Color(0.58, 0.38, 0.22), 0.22, 128)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.24, 2.6, 128)
		m.roughness = 0.56
		m.metallic = 0.02
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.32, 0.32, 0.32)
		return m
	)

func get_perforated_leather(col: Color = Color(0.20, 0.20, 0.22)) -> StandardMaterial3D:
	var key := "leather_perf_" + col.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var photo := _load_photo_tex("res://assets/textures/tex_perforated_leather.jpg")
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.albedo_texture = photo
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.45, 2.2, 128)
		m.roughness = 0.58
		m.metallic = 0.02
		m.uv1_scale = Vector3(2.4, 2.4, 2.4)
		return m
	)

func get_simple(col: Color, rough: float = 0.78, metal: float = 0.0) -> StandardMaterial3D:
	var key := "s_%s_%.2f_%.2f" % [col.to_html(false), rough, metal]
	return _get_or_create(key, func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = rough
		m.metallic = metal
		return m
	)

func get_corrugated_metal(col: Color) -> StandardMaterial3D:
	var key := "metal_cor_%s" % col.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_albedo_noise(col.darkened(0.18), col.lightened(0.06), 0.24, 128, 3)
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.55, 3.6, 128, 2)
		m.roughness = 0.56
		m.metallic = 0.68
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.45, 0.45, 0.45)
		return m
	)

func get_brick_wall(col: Color) -> StandardMaterial3D:
	var key := "brick_%s" % col.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_paving_texture(col, col.darkened(0.28))
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.30, 3.4, 128, 3)
		m.roughness = 0.88
		m.metallic = 0.02
		m.uv1_triplanar = true
		m.uv1_scale = Vector3(0.28, 0.28, 0.28)
		return m
	)

func get_alley_cobble() -> StandardMaterial3D:
	return _get_or_create("alley_cobble", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_texture = _make_paving_texture(Color(0.20, 0.21, 0.22), Color(0.10, 0.11, 0.12))
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.32, 3.5, 128, 3)
		m.roughness = 0.72
		m.uv1_scale = Vector3(8, 22, 8)
		_road_mats.append(m)
		return m
	)

func get_canal_water() -> StandardMaterial3D:
	return _get_or_create("canal_water", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.06, 0.22, 0.26, 0.86)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.06
		m.metallic = 0.35
		m.normal_enabled = true
		m.normal_texture = _make_normal_noise(0.22, 1.4, 128, 3)
		m.uv1_scale = Vector3(6, 28, 6)
		return m
	)

func get_street_lamp_bulb() -> StandardMaterial3D:
	return _get_or_create("street_lamp_bulb", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.90, 0.78)
		m.roughness = 0.18
		m.metallic = 0.1
		m.emission_enabled = true
		m.emission = Color(1.0, 0.84, 0.56)
		m.emission_energy_multiplier = 0.15
		_night_bulb_mats.append(m)
		return m
	)

func set_rain_wetness(wet: bool, puddle_strength: float = 1.0) -> void:
	if _asphalt_main_mat != null and _asphalt_dry_rough != null and _asphalt_wet_rough != null:
		_asphalt_main_mat.roughness_texture = _asphalt_wet_rough if wet else _asphalt_dry_rough
		_asphalt_main_mat.roughness = 1.0 if not wet else lerpf(0.95, 0.82, puddle_strength)
		_asphalt_main_mat.metallic = lerpf(0.0, 0.36, puddle_strength) if wet else 0.0
	for m in _road_mats:
		if m == _asphalt_main_mat:
			continue
		m.roughness = lerpf(0.75, 0.22, puddle_strength) if wet else 0.92
		m.metallic = lerpf(0.0, 0.34, puddle_strength) if wet else 0.0

func get_emissive_beacon() -> StandardMaterial3D:
	return _get_or_create("aviation_beacon_red", func() -> StandardMaterial3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.14, 0.12)
		m.emission_enabled = true
		m.emission = Color(1.0, 0.18, 0.12)
		m.emission_energy_multiplier = 2.8
		return m
	)

func get_window_glass(tint: Color) -> StandardMaterial3D:
	var key := "civic_glass_" + tint.to_html(false)
	return _get_or_create(key, func() -> StandardMaterial3D:
		var g := StandardMaterial3D.new()
		g.albedo_color = Color(tint.r, tint.g, tint.b, 0.28)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		g.roughness = 0.08
		g.metallic = 0.18
		g.cull_mode = BaseMaterial3D.CULL_DISABLED
		return g
	)

func set_night_windows(intensity: float) -> void:
	var enable_emis := intensity > 0.015
	for m in _window_emissive_mats:
		m.emission_enabled = enable_emis
		m.emission_energy_multiplier = intensity * 0.92 if enable_emis else 0.0
	for b in _night_bulb_mats:
		b.emission_energy_multiplier = 0.14 + intensity * 2.65

func set_storm_wind(wind_mult: float) -> void:
	for key in _mat_cache.keys():
		var sm := _mat_cache[key] as ShaderMaterial
		if sm == null:
			continue
		var k_str := str(key)
		if "palm" in k_str:
			sm.set_shader_parameter("wind_speed", 1.75 * wind_mult)
			sm.set_shader_parameter("wind_strength", 0.14 * wind_mult)
		elif "trop" in k_str:
			sm.set_shader_parameter("wind_speed", 1.45 * wind_mult)
			sm.set_shader_parameter("wind_strength", 0.08 * wind_mult)
		elif "grass" in k_str:
			sm.set_shader_parameter("wind_speed", 1.95 * wind_mult)
			sm.set_shader_parameter("wind_strength", 0.13 * wind_mult)

func apply_quality_tier(quality: int) -> void:
	var allow_normals := (quality >= GraphicsPresets.Quality.MEDIUM)
	var filt := BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC if quality >= GraphicsPresets.Quality.HIGH else BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for m: StandardMaterial3D in _cache.values():
		if m == null:
			continue
		if m.normal_texture != null:
			m.normal_enabled = allow_normals
		m.texture_filter = filt
	var fol_q := 0 if quality <= GraphicsPresets.Quality.LOW else (1 if quality == GraphicsPresets.Quality.MEDIUM else 2)
	for sm_v: Variant in _mat_cache.values():
		var sm := sm_v as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("foliage_quality", fol_q)

func _get_or_create(key: String, factory: Callable) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D = factory.call()
	_cache[key] = mat
	return mat
