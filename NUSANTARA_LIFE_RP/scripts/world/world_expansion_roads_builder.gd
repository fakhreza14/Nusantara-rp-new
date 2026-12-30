class_name NusantaraExpansionRoads
extends RefCounted

## Ekspansi Jaringan Jalan Meliuk (Liter L, Liter U, Persimpangan Y),
## Pengisian Lahan Kosong (Ruko, Minimarket, Musholla, Klinik, Sekolah, Warung, Taman, Kantor),
## Perumahan 3 Kelas (Rendah, Menengah, Mewah), serta Rambu Lalu Lintas & Petunjuk Arah.
## Seluruh chunk didaftarkan ke WorldStreamer agar perangkat Android hanya merender area terdekat.

static func build_all(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	_build_downtown_fillers_and_signs(world, streamer, mats)
	_build_west_y_loop_and_housing(world, streamer, mats)
	_build_east_l_u_loop_and_housing(world, streamer, mats)
	_build_coastal_u_loops_and_villas(world, streamer, mats)
	_build_regional_signs_and_curves(world, streamer, mats)

static func _build_downtown_fillers_and_signs(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var dt := Node3D.new()
	dt.name = "Expansion_DOWNTOWN"
	world.add_child(dt)

	# --- Pengisi Lahan Kosong Downtown (aman dari HighwayNS x=±8, HighwayEW z=-28..-12, SPBU (52,-112), Flyover z=70) ---
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_TamanKota_NW", Vector3(-80.0, 0.0, -104.0), 0.0, "taman", mats, true)
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_Klinik_NW", Vector3(-44.0, 0.0, -104.0), 0.0, "klinik", mats)
	NusantaraDistrictHelper.add_ruko_row(dt, "DT_RukoUtara_NW", Vector3(-76.0, 0.0, -138.0), 4, false, 1.0, mats)
	NusantaraDistrictHelper.add_urban_building(dt, "DT_KantorUtara_NE", Vector3(84.0, 0.0, -56.0), Vector3(18.0, 20.0, 16.0), Color(0.70, 0.74, 0.78), mats, Color(0.14, 0.46, 0.78))
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_Minimarket_NE", Vector3(84.0, 0.0, -98.0), -90.0, "minimarket", mats)
	NusantaraDistrictHelper.add_ruko_row(dt, "DT_RukoUtara_NE", Vector3(66.0, 0.0, -148.0), 4, false, 1.0, mats)

	# Blok Tengah-Barat & Tengah-Timur (aman dari Polres (-38,12), RS (38,12), Kanal (±112))
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_Musholla_W", Vector3(-82.0, 0.0, 12.0), 90.0, "musholla", mats)
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_Sekolah_E", Vector3(80.0, 0.0, 10.0), -90.0, "sekolah", mats)
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_Warung_SW", Vector3(-80.0, 0.0, 96.0), 90.0, "warung", mats)
	NusantaraDistrictHelper.add_landmark_filler(dt, "DT_Minimarket_SE", Vector3(82.0, 0.0, 98.0), -90.0, "minimarket", mats)
	NusantaraDistrictHelper.add_urban_building(dt, "DT_Kantor_SW", Vector3(-24.0, 0.0, -72.0), Vector3(12.0, 14.0, 12.0), Color(0.78, 0.75, 0.68), mats, Color(0.82, 0.56, 0.16))

	# Jalur penghubung melengkung L-bend Barat & Timur di belakang blok Downtown Utara (aman dari kanal ±112)
	var dt_nw_curve: Array = [
		Vector3(-92.0, 0.0, -122.0),
		Vector3(-68.0, 0.0, -122.0),
		Vector3(-42.0, 0.0, -122.0),
		Vector3(-22.0, 0.0, -130.0),
		Vector3(-8.0, 0.0, -148.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(dt, "DowntownNorthBend_W", dt_nw_curve, 9.0, mats, false, 0.028)

	var dt_ne_curve: Array = [
		Vector3(8.0, 0.0, -148.0),
		Vector3(24.0, 0.0, -134.0),
		Vector3(52.0, 0.0, -128.0),
		Vector3(78.0, 0.0, -128.0),
		Vector3(94.0, 0.0, -118.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(dt, "DowntownNorthBend_E", dt_ne_curve, 9.0, mats, false, 0.028)

	# --- Rambu Lalu Lintas Lengkap Downtown ---
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Stop_NW", Vector3(-11.5, 0.18, -32.0), 0.0, "stop", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Stop_SE", Vector3(11.5, 0.18, -8.0), 180.0, "stop", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Speed40_N", Vector3(11.5, 0.18, -56.0), 180.0, "speed_40", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Speed40_S", Vector3(-11.5, 0.18, 42.0), 0.0, "speed_40", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Zebra_Plaza", Vector3(-11.5, 0.18, 22.0), 0.0, "crosswalk", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Zebra_Coast", Vector3(11.5, 0.18, 134.0), 180.0, "crosswalk", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_NoPark_Hosp", Vector3(11.8, 0.18, 12.0), 180.0, "no_park", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_NoPark_Police", Vector3(-11.8, 0.18, 12.0), 0.0, "no_park", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Yield_School", Vector3(68.0, 0.0, 10.0), -90.0, "yield", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Curve_NW", Vector3(-42.0, 0.0, -114.0), -30.0, "curve_r", mats)
	NusantaraDistrictHelper.add_traffic_sign(dt, "Sign_Curve_NE", Vector3(24.0, 0.0, -126.0), 40.0, "curve_l", mats)

	# --- Papan Petunjuk Arah Hijau Khas Indonesia ---
	NusantaraDistrictHelper.add_direction_board(dt, "Dir_Downtown_N", Vector3(13.0, 0.0, -82.0), 180.0, "↑ PEGUNUNGAN  |  SPBU 25m →", "← HUTAN RIMBA   |   GURUN →", mats)
	NusantaraDistrictHelper.add_direction_board(dt, "Dir_Downtown_S", Vector3(-13.0, 0.0, 56.0), 0.0, "↑ PUSAT KOTA  |  RS / POLRES", "← RESIDENSI   |   INDUSTRI →", mats)
	NusantaraDistrictHelper.add_direction_board(dt, "Dir_Downtown_W", Vector3(-62.0, 0.0, -31.5), 90.0, "↑ DESA RIMBA  |  BUKIT MEWAH", "← KAMPUNG ASRI  |  PANTAI", mats)
	NusantaraDistrictHelper.add_direction_board(dt, "Dir_Downtown_E", Vector3(62.0, 0.0, -8.5), -90.0, "↑ KOTA OASIS  |  INDUSTRI", "← PELABUHAN  |  KOTA BARU", mats)

	streamer.register_chunk("CITY_EXP_DT", dt, Vector3(0.0, 0.0, -18.0))

static func _build_west_y_loop_and_housing(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var west := Node3D.new()
	west.name = "Expansion_WEST_HOUSING"
	world.add_child(west)

	# Persimpangan Y di Barat HighwayEW (x=-275) bercabang ke NW (U-Loop Mewah) & SW (L-Bend Kampung Subsidi)
	var y_nw_loop: Array = [
		Vector3(-275.0, 0.0, -20.0),
		Vector3(-312.0, 0.0, -32.0),
		Vector3(-350.0, 0.0, -56.0),
		Vector3(-378.0, 0.0, -96.0),
		Vector3(-366.0, 0.0, -138.0),
		Vector3(-324.0, 0.0, -150.0),
		Vector3(-284.0, 0.0, -126.0),
		Vector3(-275.0, 0.0, -70.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(west, "WestLuxuryULoop", y_nw_loop, 10.5, mats, true, 0.028)

	var y_sw_bend: Array = [
		Vector3(-275.0, 0.0, -20.0),
		Vector3(-312.0, 0.0, -8.0),
		Vector3(-350.0, 0.0, 22.0),
		Vector3(-368.0, 0.0, 68.0),
		Vector3(-336.0, 0.0, 102.0),
		Vector3(-282.0, 0.0, 106.0),
		Vector3(-220.0, 0.0, 98.0),
		Vector3(-164.0, 0.0, 98.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(west, "WestSubsidiLBend", y_sw_bend, 10.0, mats, true, 0.028)

	# Penghubung Lengkung dari Residensi Utara mengitari ujung utara WestCanal (z=-172) menuju Tol Utara
	var nw_country_link: Array = [
		Vector3(-275.0, 0.0, -118.0),
		Vector3(-232.0, 0.0, -158.0),
		Vector3(-170.0, 0.0, -172.0),
		Vector3(-104.0, 0.0, -172.0),
		Vector3(-54.0, 0.0, -162.0),
		Vector3(-8.0, 0.0, -152.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(west, "NorthWestScenicConnector", nw_country_link, 9.5, mats, false, 0.024)

	# --- Perumahan Kelas MEWAH (NW U-Loop — "Bukit Mewah Residence") ---
	var luxury_plots: Array = [
		{"pos": Vector3(-348.0, 0.0, -114.0), "yaw": 120.0},
		{"pos": Vector3(-324.0, 0.0, -126.0), "yaw": 180.0},
		{"pos": Vector3(-298.0, 0.0, -104.0), "yaw": -105.0},
		{"pos": Vector3(-396.0, 0.0, -96.0), "yaw": 90.0},
		{"pos": Vector3(-376.0, 0.0, -40.0), "yaw": -55.0},
		{"pos": Vector3(-326.0, 0.0, -172.0), "yaw": 0.0},
	]
	for i in range(luxury_plots.size()):
		var p: Dictionary = luxury_plots[i]
		NusantaraDistrictHelper.add_house_tiered(west, "RumahMewah_%d" % i, p["pos"], 2, float(p["yaw"]), mats, i)

	# --- Perumahan Kelas MENENGAH (Utara Residensi & Dekat U-Loop) ---
	var mid_plots: Array = [
		{"pos": Vector3(-254.0, 0.0, -112.0), "yaw": 0.0},
		{"pos": Vector3(-232.0, 0.0, -112.0), "yaw": 0.0},
		{"pos": Vector3(-206.0, 0.0, -112.0), "yaw": 0.0},
		{"pos": Vector3(-184.0, 0.0, -112.0), "yaw": 0.0},
		{"pos": Vector3(-156.0, 0.0, -112.0), "yaw": 0.0},
		{"pos": Vector3(-262.0, 0.0, 72.0), "yaw": 0.0},
		{"pos": Vector3(-238.0, 0.0, 72.0), "yaw": 0.0},
		{"pos": Vector3(-214.0, 0.0, 72.0), "yaw": 0.0},
	]
	for i in range(mid_plots.size()):
		var p: Dictionary = mid_plots[i]
		NusantaraDistrictHelper.add_house_tiered(west, "RumahMenengah_W_%d" % i, p["pos"], 1, float(p["yaw"]), mats, i)

	# --- Perumahan Kelas RENDAH / Subsidi (SW L-Bend Kampung Asri) ---
	var low_plots: Array = [
		{"pos": Vector3(-344.0, 0.0, 58.0), "yaw": 85.0},
		{"pos": Vector3(-344.0, 0.0, 76.0), "yaw": 95.0},
		{"pos": Vector3(-322.0, 0.0, 86.0), "yaw": 180.0},
		{"pos": Vector3(-302.0, 0.0, 86.0), "yaw": 180.0},
		{"pos": Vector3(-282.0, 0.0, 86.0), "yaw": 180.0},
		{"pos": Vector3(-390.0, 0.0, 48.0), "yaw": -85.0},
		{"pos": Vector3(-390.0, 0.0, 68.0), "yaw": -90.0},
		{"pos": Vector3(-188.0, 0.0, 76.0), "yaw": 0.0},
		{"pos": Vector3(-168.0, 0.0, 76.0), "yaw": 0.0},
		{"pos": Vector3(-148.0, 0.0, 76.0), "yaw": 0.0},
	]
	for i in range(low_plots.size()):
		var p: Dictionary = low_plots[i]
		NusantaraDistrictHelper.add_house_tiered(west, "RumahRendah_W_%d" % i, p["pos"], 0, float(p["yaw"]), mats, i)

	# --- Fasilitas Umum Lengkap di Area Perumahan Barat ---
	NusantaraDistrictHelper.add_landmark_filler(west, "West_TamanWarga", Vector3(-332.0, 0.0, -82.0), 0.0, "taman", mats)
	NusantaraDistrictHelper.add_landmark_filler(west, "West_Musholla", Vector3(-296.0, 0.0, 52.0), 0.0, "musholla", mats)
	NusantaraDistrictHelper.add_landmark_filler(west, "West_Sekolah", Vector3(-196.0, 0.0, -140.0), 0.0, "sekolah", mats)
	NusantaraDistrictHelper.add_landmark_filler(west, "West_Minimarket", Vector3(-308.0, 0.0, 26.0), -90.0, "minimarket", mats)
	NusantaraDistrictHelper.add_landmark_filler(west, "West_Warung", Vector3(-326.0, 0.0, 120.0), 180.0, "warung", mats)
	NusantaraDistrictHelper.add_ruko_row(west, "West_RukoKomplek", Vector3(-162.0, 0.0, -51.0), 3, true, -1.0, mats)

	# --- Rambu & Petunjuk Arah Persimpangan Y & Tikungan U/L ---
	NusantaraDistrictHelper.add_traffic_sign(west, "Sign_Y_West", Vector3(-268.0, 0.0, -30.5), 90.0, "fork_y", mats)
	NusantaraDistrictHelper.add_traffic_sign(west, "Sign_Curve_NW1", Vector3(-336.0, 0.0, -38.0), 40.0, "curve_r", mats)
	NusantaraDistrictHelper.add_traffic_sign(west, "Sign_Curve_NW2", Vector3(-354.0, 0.0, -155.0), -110.0, "curve_r", mats)
	NusantaraDistrictHelper.add_traffic_sign(west, "Sign_Speed40_Lux", Vector3(-306.0, 0.0, -38.0), 65.0, "speed_40", mats)
	NusantaraDistrictHelper.add_traffic_sign(west, "Sign_Curve_SW1", Vector3(-358.0, 0.0, 18.0), 130.0, "curve_l", mats)
	NusantaraDistrictHelper.add_traffic_sign(west, "Sign_Stop_SW", Vector3(-334.0, 0.0, 96.0), -90.0, "stop", mats)
	NusantaraDistrictHelper.add_direction_board(west, "Dir_West_Y", Vector3(-288.0, 0.0, -2.0), 90.0, "↖ BUKIT MEWAH (U-LOOP)", "↙ KAMPUNG ASRI  |  ← RIMBA", mats)

	streamer.register_chunk("CITY_EXP_WEST", west, Vector3(-285.0, 0.0, -15.0))

static func _build_east_l_u_loop_and_housing(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var east := Node3D.new()
	east.name = "Expansion_EAST_DISTRICT"
	world.add_child(east)

	# Persimpangan Y di Timur HighwayEW (x=275) menuju NE U-Loop Logistik & SE L-Bend Perumahan Pekerja
	var ne_u_loop: Array = [
		Vector3(275.0, 0.0, -20.0),
		Vector3(310.0, 0.0, -34.0),
		Vector3(352.0, 0.0, -64.0),
		Vector3(378.0, 0.0, -110.0),
		Vector3(346.0, 0.0, -148.0),
		Vector3(294.0, 0.0, -148.0),
		Vector3(228.0, 0.0, -158.0),
		Vector3(162.0, 0.0, -172.0),
		Vector3(96.0, 0.0, -172.0),
		Vector3(48.0, 0.0, -162.0),
		Vector3(8.0, 0.0, -152.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(east, "EastIndustrialULoop", ne_u_loop, 10.5, mats, true, 0.028)

	var se_l_bend: Array = [
		Vector3(275.0, 0.0, -20.0),
		Vector3(308.0, 0.0, 12.0),
		Vector3(340.0, 0.0, 56.0),
		Vector3(328.0, 0.0, 100.0),
		Vector3(274.0, 0.0, 108.0),
		Vector3(212.0, 0.0, 102.0),
		Vector3(156.0, 0.0, 98.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(east, "EastResidentialLBend", se_l_bend, 10.0, mats, true, 0.028)

	# --- Pengisi Lahan Kosong Industri & Perkantoran Timur ---
	NusantaraDistrictHelper.add_urban_building(east, "East_LogisticsHub", Vector3(316.0, 0.0, -88.0), Vector3(26.0, 11.0, 18.0), Color(0.42, 0.44, 0.46), mats, Color(0.92, 0.52, 0.12))
	NusantaraDistrictHelper.add_urban_building(east, "East_Showroom", Vector3(262.0, 0.0, -88.0), Vector3(22.0, 8.5, 14.0), Color(0.76, 0.78, 0.80), mats, Color(0.14, 0.48, 0.84))
	NusantaraDistrictHelper.add_ruko_row(east, "East_RukoEkspedisi", Vector3(148.0, 0.0, -88.0), 4, false, 1.0, mats)
	NusantaraDistrictHelper.add_landmark_filler(east, "East_Minimarket", Vector3(294.0, 0.0, 28.0), -90.0, "minimarket", mats)
	NusantaraDistrictHelper.add_landmark_filler(east, "East_Warung", Vector3(182.0, 0.0, 82.0), 0.0, "warung", mats)
	NusantaraDistrictHelper.add_landmark_filler(east, "East_Musholla", Vector3(254.0, 0.0, 84.0), 0.0, "musholla", mats)
	NusantaraDistrictHelper.add_landmark_filler(east, "East_Klinik", Vector3(146.0, 0.0, 44.0), 90.0, "klinik", mats)
	NusantaraDistrictHelper.add_landmark_filler(east, "East_Taman", Vector3(308.0, 0.0, 62.0), 0.0, "taman", mats)

	# --- Perumahan 3 Kelas di Area Timur ---
	NusantaraDistrictHelper.add_house_tiered(east, "RumahRendah_E_0", Vector3(228.0, 0.0, 122.0), 0, 180.0, mats, 10)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahRendah_E_1", Vector3(246.0, 0.0, 122.0), 0, 180.0, mats, 11)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahRendah_E_2", Vector3(264.0, 0.0, 122.0), 0, 180.0, mats, 12)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahMenengah_E_0", Vector3(286.0, 0.0, 84.0), 1, 0.0, mats, 13)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahMenengah_E_1", Vector3(308.0, 0.0, 126.0), 1, 180.0, mats, 14)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahMenengah_E_2", Vector3(332.0, 0.0, 126.0), 1, 180.0, mats, 15)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahMewah_E_0", Vector3(346.0, 0.0, -172.0), 2, 0.0, mats, 16)
	NusantaraDistrictHelper.add_house_tiered(east, "RumahMewah_E_1", Vector3(294.0, 0.0, -168.0), 2, 0.0, mats, 17)

	# --- Rambu & Petunjuk Arah Timur ---
	NusantaraDistrictHelper.add_traffic_sign(east, "Sign_Y_East", Vector3(268.0, 0.0, -9.5), -90.0, "fork_y", mats)
	NusantaraDistrictHelper.add_traffic_sign(east, "Sign_Speed60_East", Vector3(322.0, 0.0, -34.0), -60.0, "speed_60", mats)
	NusantaraDistrictHelper.add_traffic_sign(east, "Sign_Curve_IndNE", Vector3(362.0, 0.0, -112.0), 130.0, "curve_l", mats)
	NusantaraDistrictHelper.add_traffic_sign(east, "Sign_Curve_SE", Vector3(336.0, 0.0, 92.0), -135.0, "curve_r", mats)
	NusantaraDistrictHelper.add_traffic_sign(east, "Sign_Stop_EastL", Vector3(276.0, 0.0, 102.0), 90.0, "stop", mats)
	NusantaraDistrictHelper.add_direction_board(east, "Dir_East_Y", Vector3(286.0, 0.0, -38.0), -90.0, "↗ LOGISTIK & VILLA (U-LOOP)", "↘ PERUMAHAN  |  → GURUN OASIS", mats)

	streamer.register_chunk("CITY_EXP_EAST", east, Vector3(275.0, 0.0, -15.0))

static func _build_coastal_u_loops_and_villas(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	var coast := Node3D.new()
	coast.name = "Expansion_COASTAL"
	world.add_child(coast)

	# Jalan Pesisir Berkelok (U-Loop Barat & Timur, aman dari Headland ±278,166 dan Boulevard z=146)
	var coast_u_west: Array = [
		Vector3(-214.0, 0.0, 146.0),
		Vector3(-210.0, 0.0, 124.0),
		Vector3(-186.0, 0.0, 104.0),
		Vector3(-156.0, 0.0, 100.0),
		Vector3(-130.0, 0.0, 118.0),
		Vector3(-128.0, 0.0, 146.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(coast, "CoastalScenicULoop_W", coast_u_west, 9.0, mats, true, 0.038)

	var coast_u_east: Array = [
		Vector3(128.0, 0.0, 146.0),
		Vector3(130.0, 0.0, 118.0),
		Vector3(156.0, 0.0, 100.0),
		Vector3(186.0, 0.0, 104.0),
		Vector3(210.0, 0.0, 124.0),
		Vector3(214.0, 0.0, 146.0),
	]
	NusantaraDistrictHelper.add_curved_road_chain(coast, "CoastalScenicULoop_E", coast_u_east, 9.0, mats, true, 0.038)

	# Pengisi Lahan Kosong Pesisir + 2 Villa Mewah Menghadap Laut
	NusantaraDistrictHelper.add_house_tiered(coast, "VillaPesisir_W", Vector3(-168.0, 0.0, 122.0), 2, 0.0, mats, 21)
	NusantaraDistrictHelper.add_house_tiered(coast, "VillaPesisir_E", Vector3(168.0, 0.0, 122.0), 2, 0.0, mats, 22)
	NusantaraDistrictHelper.add_landmark_filler(coast, "Coast_Minimarket_W", Vector3(-84.0, 0.0, 124.0), 0.0, "minimarket", mats)
	NusantaraDistrictHelper.add_landmark_filler(coast, "Coast_KafePantai_W", Vector3(-110.0, 0.0, 124.0), 0.0, "warung", mats)
	NusantaraDistrictHelper.add_landmark_filler(coast, "Coast_SurfShop_E", Vector3(60.0, 0.0, 124.0), 0.0, "warung", mats)
	NusantaraDistrictHelper.add_landmark_filler(coast, "Coast_Taman_E", Vector3(78.0, 0.0, 124.0), 0.0, "taman", mats)
	NusantaraDistrictHelper.add_landmark_filler(coast, "Coast_Warung_E", Vector3(106.0, 0.0, 124.0), 0.0, "warung", mats)

	# Rambu Pesisir
	NusantaraDistrictHelper.add_traffic_sign(coast, "Sign_Coast_CurveW", Vector3(-206.0, 0.0, 134.0), 180.0, "curve_r", mats)
	NusantaraDistrictHelper.add_traffic_sign(coast, "Sign_Coast_CurveE", Vector3(206.0, 0.0, 134.0), 180.0, "curve_l", mats)
	NusantaraDistrictHelper.add_direction_board(coast, "Dir_Coast_Center", Vector3(18.0, 0.0, 135.8), 180.0, "← VILLA PESISIR BARAT", "VILLA TIMUR & TAMAN →", mats)

	streamer.register_chunk("CITY_EXP_COAST", coast, Vector3(0.0, 0.0, 132.0))

static func _build_regional_signs_and_curves(world: Node3D, streamer: NusantaraWorldStreamer, mats: NusantaraPBRMaterials) -> void:
	# Rambu & papan arah di Desa Rimba (Hutan) + Kota Oasis (Gurun) + tikungan U pengaman
	var f_signs := Node3D.new()
	f_signs.name = "Expansion_SIGNS_FOREST"
	world.add_child(f_signs)
	NusantaraDistrictHelper.add_direction_board(f_signs, "Dir_Forest_Gate", Vector3(-2784.0, 0.0, -34.0), 90.0, "DESA RIMBA • HUTAN", "RS | RESTORAN | SPBU →", mats)
	NusantaraDistrictHelper.add_traffic_sign(f_signs, "Sign_Forest_Speed40", Vector3(-2788.0, 0.0, -10.0), 90.0, "speed_40", mats)
	NusantaraDistrictHelper.add_traffic_sign(f_signs, "Sign_Forest_Stop", Vector3(-2812.0, 0.0, -32.0), -90.0, "stop", mats)
	NusantaraDistrictHelper.add_house_tiered(f_signs, "Forest_MidHouse_1", Vector3(-2842.0, 0.0, -68.0), 1, 0.0, mats, 31)
	NusantaraDistrictHelper.add_house_tiered(f_signs, "Forest_LowHouse_1", Vector3(-2756.0, 0.0, 68.0), 0, 180.0, mats, 32)
	NusantaraDistrictHelper.add_landmark_filler(f_signs, "Forest_Musholla", Vector3(-2756.0, 0.0, -64.0), 0.0, "musholla", mats)
	streamer.register_chunk("EXP_FOREST_SIGNS", f_signs, Vector3(-2800.0, 0.0, 0.0), 520.0, 680.0)

	var d_signs := Node3D.new()
	d_signs.name = "Expansion_SIGNS_DESERT"
	world.add_child(d_signs)
	NusantaraDistrictHelper.add_direction_board(d_signs, "Dir_Desert_Gate", Vector3(2784.0, 0.0, -34.0), -90.0, "KOTA OASIS • GURUN", "← RS | RESTORAN | SPBU", mats)
	NusantaraDistrictHelper.add_traffic_sign(d_signs, "Sign_Desert_Speed60", Vector3(2788.0, 0.0, -10.0), -90.0, "speed_60", mats)
	NusantaraDistrictHelper.add_traffic_sign(d_signs, "Sign_Desert_Stop", Vector3(2812.0, 0.0, -32.0), 90.0, "stop", mats)
	NusantaraDistrictHelper.add_house_tiered(d_signs, "Desert_Villa_1", Vector3(2844.0, 0.0, -70.0), 2, 0.0, mats, 41)
	NusantaraDistrictHelper.add_house_tiered(d_signs, "Desert_MidHouse_1", Vector3(2756.0, 0.0, 68.0), 1, 180.0, mats, 42)
	NusantaraDistrictHelper.add_landmark_filler(d_signs, "Desert_Minimarket", Vector3(2756.0, 0.0, -72.0), 0.0, "minimarket", mats)
	streamer.register_chunk("EXP_DESERT_SIGNS", d_signs, Vector3(2800.0, 0.0, 0.0), 520.0, 680.0)
