class_name NusantaraTerrainBuilder
extends RefCounted

## Pembangun Medan, Pegunungan Bertingkat, Bukit Pesisir, Batu Karang, & Rumput 3D.
## Menggunakan ArrayMesh + SurfaceTool + FastNoiseLite dengan pewarnaan tebing berbasis kemiringan (slope).

static func add_mountain_range(
	parent: Node3D,
	m_name: String,
	center_pos: Vector3,
	span_size: Vector2,
	max_height: float,
	mats: NusantaraPBRMaterials,
	seed_val: int = 10472,
	lod_end: float = 2400.0
) -> StaticBody3D:
	var n_ridge := FastNoiseLite.new()
	n_ridge.seed = seed_val
	n_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	n_ridge.fractal_octaves = 4
	n_ridge.frequency = 0.0082

	var n_detail := FastNoiseLite.new()
	n_detail.seed = seed_val + 91
	n_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n_detail.fractal_octaves = 2
	n_detail.frequency = 0.030

	var seg_x: int = 30
	var seg_z: int = 22
	var stride: int = seg_x + 1
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var cols: Array[Color] = []

	for iz in range(seg_z + 1):
		var tz: float = float(iz) / float(seg_z)
		var lz: float = (tz - 0.5) * span_size.y
		var edge_z: float = sin(tz * PI)
		for ix in range(seg_x + 1):
			var tx: float = float(ix) / float(seg_x)
			var lx: float = (tx - 0.5) * span_size.x
			var edge_x: float = sin(tx * PI)
			# Kaki bukit landai (smoothstep) agar menyatu alami dengan dataran rumput
			var mask: float = pow(clampf(edge_x * edge_z, 0.0, 1.0), 0.92)

			var wx: float = center_pos.x + lx
			var wz: float = center_pos.z + lz
			var h_ridge: float = clampf((n_ridge.get_noise_2d(wx, wz) + 0.58) * 0.76, 0.0, 1.0)
			var h_det: float = n_detail.get_noise_2d(wx, wz) * 0.14
			# Lapisan strata geologi halus
			var raw_h: float = maxf(-0.35, (h_ridge + h_det) * max_height * mask)
			var strata: float = sin(raw_h * 0.48) * 0.45 * mask
			var h_val: float = maxf(-0.35, raw_h + strata)

			verts.append(Vector3(lx, h_val, lz))
			uvs.append(Vector2(tx * 10.0, tz * 10.0))
			cols.append(Color.WHITE)

	# Hitung warna vertex berbasis ketinggian DAN kemiringan lereng (tebing curam -> batu basalt)
	var dx_step: float = span_size.x / float(seg_x)
	var dz_step: float = span_size.y / float(seg_z)
	for iz in range(seg_z + 1):
		for ix in range(seg_x + 1):
			var idx: int = iz * stride + ix
			var h_c: float = verts[idx].y
			var h_l: float = verts[iz * stride + maxi(0, ix - 1)].y
			var h_r: float = verts[iz * stride + mini(seg_x, ix + 1)].y
			var h_u: float = verts[maxi(0, iz - 1) * stride + ix].y
			var h_d: float = verts[mini(seg_z, iz + 1) * stride + ix].y
			var slope_x: float = absf(h_r - h_l) / (2.0 * dx_step)
			var slope_z: float = absf(h_d - h_u) / (2.0 * dz_step)
			var steepness: float = clampf(sqrt(slope_x * slope_x + slope_z * slope_z), 0.0, 1.6)

			var height_t: float = clampf(h_c / maxf(max_height * 0.56, 1.0), 0.0, 1.0)
			var grass_col := Color(0.20, 0.27, 0.12)
			var moss_col := Color(0.26, 0.30, 0.16)
			var basalt_col := Color(0.24, 0.23, 0.22)
			var peak_col := Color(0.42, 0.40, 0.37)

			var rock_mix: float = clampf(smoothstep(0.18, 0.58, height_t) * 0.65 + smoothstep(0.32, 0.78, steepness) * 0.72, 0.0, 1.0)
			var vcol: Color = grass_col.lerp(moss_col, clampf(height_t * 1.4, 0.0, 1.0))
			vcol = vcol.lerp(basalt_col, rock_mix)
			vcol = vcol.lerp(peak_col, smoothstep(0.76, 1.0, height_t) * 0.75)
			cols[idx] = vcol

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(seg_z):
		for ix in range(seg_x):
			var i0: int = iz * stride + ix
			var i1: int = i0 + 1
			var i2: int = i0 + stride
			var i3: int = i2 + 1

			st.set_uv(uvs[i0])
			st.set_color(cols[i0])
			st.add_vertex(verts[i0])
			st.set_uv(uvs[i1])
			st.set_color(cols[i1])
			st.add_vertex(verts[i1])
			st.set_uv(uvs[i2])
			st.set_color(cols[i2])
			st.add_vertex(verts[i2])

			st.set_uv(uvs[i1])
			st.set_color(cols[i1])
			st.add_vertex(verts[i1])
			st.set_uv(uvs[i3])
			st.set_color(cols[i3])
			st.add_vertex(verts[i3])
			st.set_uv(uvs[i2])
			st.set_color(cols[i2])
			st.add_vertex(verts[i2])

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()

	var body := StaticBody3D.new()
	body.name = m_name
	body.position = center_pos
	body.collision_layer = 1
	body.collision_mask = 0

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats.get_rock_mountain()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = lod_end
	body.add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)

	parent.add_child(body)
	return body

static func add_rolling_hill(
	parent: Node3D,
	h_name: String,
	center_pos: Vector3,
	span_size: Vector2,
	height_val: float,
	mats: NusantaraPBRMaterials,
	seed_val: int = 7721,
	is_coastal_bluff: bool = false
) -> StaticBody3D:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 3
	n.frequency = 0.022

	var seg_x: int = 14
	var seg_z: int = 12
	var stride: int = seg_x + 1
	var verts: Array[Vector3] = []
	var uvs: Array[Vector2] = []
	var cols: Array[Color] = []

	for iz in range(seg_z + 1):
		var tz: float = float(iz) / float(seg_z)
		var lz: float = (tz - 0.5) * span_size.y
		var ez: float = sin(tz * PI)
		for ix in range(seg_x + 1):
			var tx: float = float(ix) / float(seg_x)
			var lx: float = (tx - 0.5) * span_size.x
			var ex: float = sin(tx * PI)
			var mask: float = pow(clampf(ex * ez, 0.0, 1.0), 1.15)
			var nv: float = (n.get_noise_2d(center_pos.x + lx, center_pos.z + lz) + 0.65) * 0.62
			var hv: float = maxf(-0.25, nv * height_val * mask)
			verts.append(Vector3(lx, hv, lz))
			uvs.append(Vector2(tx * 4.0, tz * 4.0))
			if is_coastal_bluff:
				var c_sand := Color(0.56, 0.50, 0.36)
				var c_rock := Color(0.32, 0.30, 0.27)
				var c_grass := Color(0.22, 0.28, 0.13)
				var ht := clampf(hv / maxf(height_val * 0.65, 1.0), 0.0, 1.0)
				cols.append(c_sand.lerp(c_rock, smoothstep(0.10, 0.52, ht)).lerp(c_grass, smoothstep(0.62, 0.96, ht)))
			else:
				cols.append(Color(0.21, 0.27, 0.12).lerp(Color(0.28, 0.31, 0.16), clampf(hv / maxf(height_val, 1.0), 0.0, 1.0)))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in range(seg_z):
		for ix in range(seg_x):
			var i0: int = iz * stride + ix
			var i1: int = i0 + 1
			var i2: int = i0 + stride
			var i3: int = i2 + 1
			for idx: int in [i0, i1, i2, i1, i3, i2]:
				st.set_uv(uvs[idx])
				st.set_color(cols[idx])
				st.add_vertex(verts[idx])
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()

	var body := StaticBody3D.new()
	body.name = h_name
	body.position = center_pos
	body.collision_layer = 1
	body.collision_mask = 0

	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mats.get_rock_mountain()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 1100.0
	body.add_child(mi)

	var col := CollisionShape3D.new()
	col.shape = mesh.create_trimesh_shape()
	body.add_child(col)

	parent.add_child(body)
	return body

static func make_boulder_mesh(seed_val: int = 441, base_radius: float = 1.0) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_val
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 2
	n.frequency = 1.35

	var sph := SphereMesh.new()
	sph.radius = base_radius
	sph.height = base_radius * 1.45
	sph.radial_segments = 8
	sph.rings = 5

	var mdt := MeshDataTool.new()
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sph.get_mesh_arrays())
	mdt.create_from_surface(am, 0)
	for i in range(mdt.get_vertex_count()):
		var v := mdt.get_vertex(i)
		var disp := 1.0 + n.get_noise_3dv(v) * 0.34
		v *= Vector3(disp * 1.15, disp * 0.82, disp * 1.05)
		mdt.set_vertex(i, v)
	am.clear_surfaces()
	mdt.commit_to_surface(am)

	var st := SurfaceTool.new()
	st.create_from(am, 0)
	st.generate_normals()
	return st.commit()

static func make_cross_grass_mesh(width: float = 0.85, height: float = 0.65) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := width * 0.5
	# 3 bidang silang 60 derajat agar rumpun rumput terlihat penuh dari segala sudut kamera
	for k in range(3):
		var ang := (PI / 3.0) * float(k)
		var ca := cos(ang)
		var sa := sin(ang)
		var p_bl := Vector3(-hw * ca, 0.0, -hw * sa)
		var p_br := Vector3(hw * ca, 0.0, hw * sa)
		var p_tr := Vector3(hw * ca * 1.12, height, hw * sa * 1.12)
		var p_tl := Vector3(-hw * ca * 1.12, height, -hw * sa * 1.12)
		var n := Vector3(-sa, 0.35, ca).normalized()

		st.set_normal(n)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(p_bl)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 1.0))
		st.add_vertex(p_br)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p_tr)

		st.set_normal(n)
		st.set_uv(Vector2(0.0, 1.0))
		st.add_vertex(p_bl)
		st.set_normal(n)
		st.set_uv(Vector2(1.0, 0.0))
		st.add_vertex(p_tr)
		st.set_normal(n)
		st.set_uv(Vector2(0.0, 0.0))
		st.add_vertex(p_tl)

	return st.commit()
