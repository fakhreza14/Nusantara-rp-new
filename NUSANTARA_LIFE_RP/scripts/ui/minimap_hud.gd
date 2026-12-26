class_name NusantaraMinimap
extends Control

## Peta Maps Kecil (Radar Mini ala GTA V):
## Menampilkan posisi pemain secara real-time, arah pandang, jalan raya 5 distrik,
## garis pantai & laut, bangunan utama, titik Roleplay (RS, Polisi, Bank, Bengkel),
## pemain lain (Multiplayer), rute GPS pilihan pemain, dan rute garis misi aktif.

const MAP_SPAN_METERS := 260.0

var _player_pos: Vector3 = Vector3.ZERO
var _player_yaw: float = 0.0
var _mission_active: bool = false
var _mission_target: Vector3 = Vector3.ZERO
var _gps_active: bool = false
var _gps_target: Vector3 = Vector3.ZERO
var _remote_positions: Array[Vector3] = []
var _last_bus_route: String = ""
var _last_sw_route: String = ""
var _dirty_init: bool = false

func update_radar(
	pos: Vector3,
	yaw_rad: float,
	mission_on: bool,
	mission_pos: Vector3,
	remote_nodes: Array[Vector3],
	gps_on: bool = false,
	gps_pos: Vector3 = Vector3.ZERO
) -> void:
	var bus_rid := str(RoleplayManager.bus_job_state.get("route_id", ""))
	var sw_rid := str(RoleplayManager.sweeper_job_state.get("route_id", ""))
	var changed := not _dirty_init
	if not changed:
		if pos.distance_squared_to(_player_pos) > 0.025:
			changed = true
		elif absf(angle_difference(yaw_rad, _player_yaw)) > 0.012:
			changed = true
		elif mission_on != _mission_active or (mission_on and mission_pos.distance_squared_to(_mission_target) > 0.25):
			changed = true
		elif gps_on != _gps_active or (gps_on and gps_pos.distance_squared_to(_gps_target) > 0.25):
			changed = true
		elif bus_rid != _last_bus_route or sw_rid != _last_sw_route:
			changed = true
		elif remote_nodes.size() != _remote_positions.size():
			changed = true
		else:
			for i: int in range(remote_nodes.size()):
				if remote_nodes[i].distance_squared_to(_remote_positions[i]) > 0.5:
					changed = true
					break
	if not changed:
		return
	_dirty_init = true
	_player_pos = pos
	_player_yaw = yaw_rad
	_mission_active = mission_on
	_mission_target = mission_pos
	_gps_active = gps_on
	_gps_target = gps_pos
	_remote_positions = remote_nodes
	_last_bus_route = bus_rid
	_last_sw_route = sw_rid
	queue_redraw()

func _world_to_local(wx: float, wz: float) -> Vector2:
	var scale_px := size.x / MAP_SPAN_METERS
	return Vector2(
		(wx - _player_pos.x) * scale_px,
		(wz - _player_pos.z) * scale_px
	)

func _world_rect_to_local(r: Rect2) -> Rect2:
	var tl := _world_to_local(r.position.x, r.position.y)
	var br := _world_to_local(r.position.x + r.size.x, r.position.y + r.size.y)
	return Rect2(tl, br - tl)

func _rotate_local_to_screen(local_pt: Vector2) -> Vector2:
	var c := cos(_player_yaw)
	var s := sin(_player_yaw)
	var center := size * 0.5
	return Vector2(
		center.x + local_pt.x * c - local_pt.y * s,
		center.y + local_pt.x * s + local_pt.y * c
	)

func _world_to_map(wx: float, wz: float) -> Vector2:
	return _rotate_local_to_screen(_world_to_local(wx, wz))

func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 2.0 or h <= 2.0:
		return

	var center := size * 0.5
	var px_per_m := w / MAP_SPAN_METERS
	var cull_r := Vector2(w, h).length() * 0.55
	var cull_rect := Rect2(-cull_r, -cull_r, cull_r * 2.0, cull_r * 2.0)

	# Latar daratan gelap & bioma (tetap penuh tanpa celah saat peta berputar)
	draw_rect(Rect2(0, 0, w, h), Color(0.11, 0.15, 0.13, 0.94))

	# Transformasi rotasi mengikuti arah hadap karakter (depan karakter selalu di ATAS)
	draw_set_transform(center, _player_yaw, Vector2.ONE)

	var big_ext := cull_r + 120.0
	var forest_r_x := _world_to_local(-1600.0, 0.0).x
	if forest_r_x > -big_ext:
		var rx := minf(big_ext, forest_r_x)
		draw_rect(Rect2(-big_ext, -big_ext, rx + big_ext, big_ext * 2.0), Color(0.07, 0.19, 0.09, 0.94))
	var desert_l_x := _world_to_local(1600.0, 0.0).x
	if desert_l_x < big_ext:
		var lx := maxf(-big_ext, desert_l_x)
		draw_rect(Rect2(lx, -big_ext, big_ext - lx, big_ext * 2.0), Color(0.36, 0.29, 0.16, 0.94))
	var alpine_bot := _world_to_local(0.0, -1400.0).y
	if alpine_bot > -big_ext:
		var ay := minf(big_ext, alpine_bot)
		draw_rect(Rect2(-big_ext, -big_ext, big_ext * 2.0, ay + big_ext), Color(0.19, 0.24, 0.29, 0.92))

	# Pantai pasir & teluk laut selatan (hanya di area teluk -420..+420, z 148..445)
	var bay_rect := _world_rect_to_local(Rect2(-420.0, 148.0, 840.0, 297.0))
	if bay_rect.intersects(cull_rect):
		draw_rect(bay_rect, Color(0.56, 0.50, 0.34, 0.90))
		var sea_rect := _world_rect_to_local(Rect2(-420.0, 162.0, 840.0, 283.0))
		draw_rect(sea_rect, Color(0.06, 0.25, 0.44, 0.96))

	# Danau & Lagoon
	for lk: Dictionary in NusantaraMapData.LAKES:
		var lpos: Vector2 = lk["pos"] as Vector2
		var lr: float = float(lk["r"]) * px_per_m
		var lmp := _world_to_local(lpos.x, lpos.y)
		if cull_rect.grow(lr).has_point(lmp):
			draw_circle(lmp, maxf(3.0, lr), lk["col"] as Color)

	# Segitiga Puncak Gunung
	for pk: Vector2 in NusantaraMapData.PEAKS:
		var pmp := _world_to_local(pk.x, pk.y)
		if cull_rect.grow(10.0).has_point(pmp):
			draw_colored_polygon(PackedVector2Array([pmp + Vector2(0, -5), pmp + Vector2(5, 4), pmp + Vector2(-5, 4)]), Color(0.76, 0.84, 0.90, 0.85))

	# Zona industri & area khusus
	for z_item in NusantaraMapData.ZONES:
		var zr: Rect2 = _world_rect_to_local(z_item["rect"] as Rect2)
		if zr.intersects(cull_rect):
			draw_rect(zr, z_item["col"] as Color)

	# Jalan Raya Utama & Jalan Komplek
	for r_item in NusantaraMapData.ROADS:
		var rr: Rect2 = _world_rect_to_local(r_item["rect"] as Rect2)
		if rr.intersects(cull_rect):
			draw_rect(rr, r_item["col"] as Color)

	# Bangunan & Blok Kota
	for b in NusantaraMapData.BUILDINGS:
		var mr: Rect2 = _world_rect_to_local(b["rect"] as Rect2)
		if mr.intersects(cull_rect):
			draw_rect(mr, b["col"] as Color)

	# Rute Bus Aktif pada Radar Minimap (mengikuti jalan & persimpangan)
	var active_b_rid := str(RoleplayManager.bus_job_state.get("route_id", ""))
	if not active_b_rid.is_empty():
		var r_data := NusantaraMapData.find_bus_route(active_b_rid)
		if not r_data.is_empty():
			var r_col: Color = r_data["color"] as Color
			r_col.a = 0.88
			var r_pts := PackedVector2Array()
			var path_arr: Variant = r_data.get("path", [])
			if path_arr is Array and (path_arr as Array).size() >= 2:
				for wp_v: Variant in (path_arr as Array):
					var wp := wp_v as Vector3
					r_pts.append(_world_to_local(wp.x, wp.z))
			else:
				var bay_c: Vector3 = r_data["bay_center"] as Vector3
				r_pts.append(_world_to_local(bay_c.x, bay_c.z))
				for s_item: Variant in (r_data["stops"] as Array):
					var sd := s_item as Dictionary
					var sp3: Vector3 = sd["pos"] as Vector3
					r_pts.append(_world_to_local(sp3.x, sp3.z))
				var ret_p: Vector3 = r_data["return_pos"] as Vector3
				r_pts.append(_world_to_local(ret_p.x, ret_p.z))
			if r_pts.size() >= 2:
				draw_polyline(r_pts, r_col, 2.2, true)

	# Rute Sweeper Aktif pada Radar Minimap (mengikuti koridor jalan khusus Sweeper)
	var active_sw_rid := str(RoleplayManager.sweeper_job_state.get("route_id", ""))
	if not active_sw_rid.is_empty():
		var sw_data := NusantaraMapData.find_sweeper_route(active_sw_rid)
		if not sw_data.is_empty():
			var sw_col: Color = sw_data["color"] as Color
			sw_col.a = 0.88
			var sw_pts := PackedVector2Array()
			var sw_path_arr: Variant = sw_data.get("path", [])
			if sw_path_arr is Array and (sw_path_arr as Array).size() >= 2:
				for sw_wp_v: Variant in (sw_path_arr as Array):
					var sw_wp := sw_wp_v as Vector3
					sw_pts.append(_world_to_local(sw_wp.x, sw_wp.z))
			else:
				var sbay_c: Vector3 = sw_data["bay_center"] as Vector3
				sw_pts.append(_world_to_local(sbay_c.x, sbay_c.z))
				for s_item: Variant in (sw_data["stops"] as Array):
					var sd := s_item as Dictionary
					var sp3: Vector3 = sd["pos"] as Vector3
					sw_pts.append(_world_to_local(sp3.x, sp3.z))
				var sret_p: Vector3 = sw_data["return_pos"] as Vector3
				sw_pts.append(_world_to_local(sret_p.x, sret_p.z))
			if sw_pts.size() >= 2:
				draw_polyline(sw_pts, sw_col, 2.2, true)

	# Reset transform agar ikon teks, panah pemain, kompas Utara & badge selalu tegak lurus
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Blips Layanan Kota & Pekerjaan (posisi sudah ikut berputar, label tetap tegak)
	var font := ThemeDB.fallback_font
	var screen_rect := Rect2(Vector2.ZERO, size)
	for poi: Dictionary in NusantaraMapData.POIS:
		var p3: Vector3 = poi["pos"] as Vector3
		var mp := _world_to_map(p3.x, p3.z)
		if screen_rect.has_point(mp):
			var tag_txt := str(poi["tag"])
			var br := 5.8 if tag_txt.length() >= 2 else 4.2
			draw_circle(mp, br + 1.4, Color(0.05, 0.07, 0.10, 0.92))
			draw_circle(mp, br, poi["col"] as Color)
			if font != null:
				var bw := br * 2.4
				draw_string(font, Vector2(mp.x - bw * 0.5, mp.y + 3.2), tag_txt, HORIZONTAL_ALIGNMENT_CENTER, bw, 8 if tag_txt.length() >= 2 else 9, Color.WHITE)

	# Pemain lain (Multiplayer)
	for rp: Vector3 in _remote_positions:
		var rmp: Vector2 = _world_to_map(rp.x, rp.z)
		if screen_rect.has_point(rmp):
			draw_circle(rmp, 4.5, Color(0.20, 0.85, 1.0))

	# Garis & Target GPS Pilihan Pemain (Cyan Terang)
	if _gps_active:
		var g_pt := _world_to_map(_gps_target.x, _gps_target.z)
		var g_clamped := Vector2(clampf(g_pt.x, 8.0, w - 8.0), clampf(g_pt.y, 8.0, h - 8.0))
		draw_line(center, g_clamped, Color(0.14, 0.84, 0.96, 0.92), 2.4, true)
		draw_circle(g_clamped, 6.2, Color(0.04, 0.08, 0.12, 0.95))
		draw_circle(g_clamped, 4.4, Color(0.14, 0.84, 0.96, 1.0))

	# Garis & Target Misi Roleplay Aktif (Hijau Zamrud)
	if _mission_active:
		var m_pt := _world_to_map(_mission_target.x, _mission_target.z)
		var clamped := Vector2(clampf(m_pt.x, 8.0, w - 8.0), clampf(m_pt.y, 8.0, h - 8.0))
		draw_line(center, clamped, Color(0.08, 0.90, 0.54, 0.88), 2.0, true)
		draw_circle(clamped, 6.0, Color(0.08, 0.90, 0.54))

	# Panah Arah Pemain di tengah Peta (selalu menghadap ke ATAS seiring peta berputar)
	var pts := PackedVector2Array([
		center + Vector2(0.0, -9.0),
		center + Vector2(5.5, 5.2),
		center + Vector2(0.0, 2.5),
		center + Vector2(-5.5, 5.2),
	])
	draw_colored_polygon(pts, Color(0.98, 0.72, 0.14))
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.06, 0.08, 0.12), 1.5)

	# Penunjuk Utara (U) dinamis mengikuti rotasi karakter & Badge Tap Buka Peta Penuh
	if font != null:
		var north_dir := Vector2(sin(_player_yaw), -cos(_player_yaw))
		var edge_pad := 12.0
		var max_nx := (w * 0.5) - edge_pad
		var max_ny := (h * 0.5) - edge_pad
		var t_x := max_nx / maxf(absf(north_dir.x), 0.001)
		var t_y := max_ny / maxf(absf(north_dir.y), 0.001)
		var n_pos := center + north_dir * minf(t_x, t_y)
		draw_circle(n_pos, 7.5, Color(0.04, 0.06, 0.10, 0.90))
		draw_string(font, n_pos + Vector2(-5.5, 3.8), "U", HORIZONTAL_ALIGNMENT_CENTER, 11.0, 10, Color(0.98, 0.66, 0.10))
		draw_rect(Rect2(w - 58.0, h - 18.0, 56.0, 16.0), Color(0.04, 0.06, 0.10, 0.84), true)
		draw_string(font, Vector2(w - 54.0, h - 5.0), "PETA [+]", HORIZONTAL_ALIGNMENT_LEFT, 52.0, 10, Color(0.96, 0.75, 0.24))
