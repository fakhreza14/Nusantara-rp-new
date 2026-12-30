class_name NusantaraMapData
extends RefCounted

## Katalog & Geometri Peta Kota Nusantara Terpusat:
## Digunakan bersama oleh Radar Minimap sudut kiri atas dan Peta Kota Layar Penuh
## agar koordinat jalan raya, bangunan 5 distrik, pantai, dan titik lokasi (POI) 100% sinkron.

const ROADS := [
	{"rect": Rect2(-8.0, -247.5, 16.0, 405.0), "col": Color(0.24, 0.27, 0.31)},   # HighwayNS
	{"rect": Rect2(-270.0, -28.0, 540.0, 16.0), "col": Color(0.24, 0.27, 0.31)},  # HighwayEW
	{"rect": Rect2(-220.0, 139.0, 440.0, 14.0), "col": Color(0.24, 0.27, 0.31)},  # CoastalBoulevard
	{"rect": Rect2(-280.0, -70.5, 140.0, 11.0), "col": Color(0.26, 0.29, 0.34)},  # ResRoadN
	{"rect": Rect2(-280.0, 19.5, 140.0, 11.0), "col": Color(0.26, 0.29, 0.34)},   # ResRoadS
	{"rect": Rect2(-149.0, -70.5, 10.0, 101.0), "col": Color(0.26, 0.29, 0.34)},  # ResRoadConnE
	{"rect": Rect2(-280.0, -70.5, 10.0, 101.0), "col": Color(0.26, 0.29, 0.34)},  # ResRoadConnW
	{"rect": Rect2(-68.0, -217.6, 136.0, 7.2), "col": Color(0.38, 0.32, 0.23)},   # VillageDirtRoadEW
	{"rect": Rect2(-3.25, 154.0, 6.5, 54.5), "col": Color(0.45, 0.30, 0.17)},     # PierDeck Kayu
	# Ekspansi Jalan Raya 9,8 km
	{"rect": Rect2(-4900.0, -28.0, 4630.0, 16.0), "col": Color(0.24, 0.27, 0.31)}, # HighwayEW_WestExt
	{"rect": Rect2(270.0, -28.0, 4630.0, 16.0), "col": Color(0.24, 0.27, 0.31)},   # HighwayEW_EastExt
	{"rect": Rect2(-8.0, -4900.0, 16.0, 4652.5), "col": Color(0.24, 0.27, 0.31)},  # HighwayNS_NorthExt
	{"rect": Rect2(-2807.0, -1400.0, 14.0, 2800.0), "col": Color(0.26, 0.29, 0.34)}, # RoadForestNS
	{"rect": Rect2(2793.0, -1400.0, 14.0, 2800.0), "col": Color(0.26, 0.29, 0.34)},  # RoadDesertNS
	{"rect": Rect2(-4200.0, -1407.0, 8400.0, 14.0), "col": Color(0.24, 0.27, 0.31)}, # RoadNorthAlpineEW
	{"rect": Rect2(-3600.0, -4207.0, 7200.0, 14.0), "col": Color(0.24, 0.27, 0.31)}, # RoadFarNorthEW
	# Outer Ring Road Kota Besar
	{"rect": Rect2(-1120.0, -687.0, 2240.0, 14.0), "col": Color(0.23, 0.26, 0.30)},  # RingRoadNorth
	{"rect": Rect2(-1120.0, -1127.0, 2240.0, 14.0), "col": Color(0.23, 0.26, 0.30)}, # RingRoadOuterN
	{"rect": Rect2(-1120.0, 673.0, 2240.0, 14.0), "col": Color(0.23, 0.26, 0.30)},   # RingRoadSouth
	{"rect": Rect2(-687.0, -1120.0, 14.0, 1800.0), "col": Color(0.23, 0.26, 0.30)},  # RingRoadW1
	{"rect": Rect2(673.0, -1120.0, 14.0, 1800.0), "col": Color(0.23, 0.26, 0.30)},   # RingRoadE1
	{"rect": Rect2(-1127.0, -1120.0, 14.0, 1800.0), "col": Color(0.23, 0.26, 0.30)}, # RingRoadW2
	{"rect": Rect2(1113.0, -1120.0, 14.0, 1800.0), "col": Color(0.23, 0.26, 0.30)},  # RingRoadE2
	# Terminal Bus Utama Nusantara (1 Jalan Keluar-Masuk + Pelataran)
	{"rect": Rect2(7.0, -305.0, 12.0, 18.0), "col": Color(0.24, 0.27, 0.31)},       # Gerbang Tunggal Terminal
	{"rect": Rect2(18.0, -340.0, 100.0, 88.0), "col": Color(0.21, 0.24, 0.28)},     # Apron Terminal Bus
	# Depo Sweeper Utama Nusantara (1 Jalan Keluar-Masuk + Pelataran Barat HighwayNS)
	{"rect": Rect2(-18.5, -306.0, 11.5, 16.0), "col": Color(0.24, 0.27, 0.31)},     # Gerbang Tunggal Depo Sweeper
	{"rect": Rect2(-98.0, -336.0, 80.0, 76.0), "col": Color(0.19, 0.24, 0.23)},     # Apron Depo Sweeper
]

const LAKES := [
	{"pos": Vector2(-2945.0, -265.0), "r": 68.0, "col": Color(0.10, 0.48, 0.62, 0.92)}, # Danau Rimba
	{"pos": Vector2(2945.0, -255.0), "r": 64.0, "col": Color(0.12, 0.56, 0.68, 0.92)},  # Oasis Lagoon
	{"pos": Vector2(-148.0, -1840.0), "r": 38.0, "col": Color(0.18, 0.62, 0.78, 0.94)}, # Alpine Pool
]

const PEAKS := [
	Vector2(-340.0, -310.0), Vector2(340.0, -310.0), Vector2(-520.0, 260.0), Vector2(520.0, 260.0),
	Vector2(-560.0, -280.0), Vector2(560.0, -280.0),
	Vector2(-420.0, -1960.0), Vector2(440.0, -1980.0), Vector2(-920.0, -2380.0), Vector2(940.0, -2420.0),
	Vector2(-460.0, -2960.0), Vector2(480.0, -3040.0), Vector2(-1280.0, -3350.0), Vector2(1320.0, -3380.0),
	Vector2(-310.0, -3720.0), Vector2(330.0, -3740.0),
]

const DISTRICTS := [
	{"name": "DEPO SWEEPER", "pos": Vector2(-58.0, -342.0), "col": Color(0.18, 0.90, 0.58, 0.88)},
	{"name": "TERMINAL BUS", "pos": Vector2(68.0, -346.0), "col": Color(0.98, 0.80, 0.24, 0.88)},
	{"name": "COUNTRYSIDE", "pos": Vector2(0.0, -238.0), "col": Color(0.48, 0.78, 0.45, 0.72)},
	{"name": "RESIDENTIAL", "pos": Vector2(-212.0, -108.0), "col": Color(0.95, 0.78, 0.35, 0.72)},
	{"name": "DOWNTOWN", "pos": Vector2(0.0, -86.0), "col": Color(0.62, 0.84, 0.98, 0.75)},
	{"name": "INDUSTRIAL", "pos": Vector2(210.0, -90.0), "col": Color(0.95, 0.62, 0.28, 0.72)},
	{"name": "COASTAL", "pos": Vector2(0.0, 188.0), "col": Color(0.24, 0.86, 0.95, 0.75)},
	{"name": "DESA RIMBA • HUTAN", "pos": Vector2(-2800.0, -220.0), "col": Color(0.48, 0.92, 0.52, 0.88)},
	{"name": "KOTA OASIS • GURUN", "pos": Vector2(2800.0, -220.0), "col": Color(0.98, 0.82, 0.42, 0.88)},
	{"name": "PEGUNUNGAN NUSANTARA", "pos": Vector2(0.0, -2550.0), "col": Color(0.84, 0.94, 1.0, 0.90)},
]

const ZONES := [
	{"rect": Rect2(142.5, -72.5, 135.0, 41.0), "col": Color(0.18, 0.20, 0.22, 0.75)}, # IndYardNorth
	{"rect": Rect2(142.5, -8.5, 135.0, 81.0), "col": Color(0.18, 0.20, 0.22, 0.75)},  # IndYardSouth
	{"rect": Rect2(74.0, -334.0, 26.0, 76.0), "col": Color(0.42, 0.36, 0.14, 0.58)}, # Parkiran Khusus Bus
	{"rect": Rect2(-84.0, -332.0, 22.0, 68.0), "col": Color(0.12, 0.42, 0.30, 0.58)}, # Parkiran Khusus Sweeper
]

const BUILDINGS := [
	{"rect": Rect2(-87.0, -67.0, 22.0, 22.0), "col": Color(0.28, 0.36, 0.46)},  # NusantaraTower
	{"rect": Rect2(32.0, -66.0, 24.0, 20.0), "col": Color(0.28, 0.36, 0.46)},   # MenaraGaruda
	{"rect": Rect2(-88.0, 35.0, 32.0, 26.0), "col": Color(0.38, 0.32, 0.46)},   # PlazaMall
	{"rect": Rect2(60.0, 34.0, 24.0, 24.0), "col": Color(0.32, 0.38, 0.48)},    # GrandHotel
	{"rect": Rect2(-49.0, 0.0, 22.0, 24.0), "col": Color(0.22, 0.46, 0.85)},    # Polres Nusantara
	{"rect": Rect2(27.0, 0.0, 22.0, 24.0), "col": Color(0.84, 0.24, 0.26)},     # Rumah Sakit Nusantara
	{"rect": Rect2(-47.0, -62.0, 22.0, 20.0), "col": Color(0.86, 0.65, 0.16)},  # Bank Nusantara
	{"rect": Rect2(-176.0, -6.0, 22.0, 16.0), "col": Color(0.36, 0.40, 0.46)},  # Apartemen
	{"rect": Rect2(-250.0, -6.0, 20.0, 16.0), "col": Color(0.56, 0.44, 0.32)},  # VillaKemang
	{"rect": Rect2(168.0, -65.0, 34.0, 22.0), "col": Color(0.42, 0.44, 0.48)},  # FactoryMain
	{"rect": Rect2(221.0, -66.0, 28.0, 24.0), "col": Color(0.45, 0.42, 0.36)},  # WarehouseA
	{"rect": Rect2(163.0, 7.0, 18.0, 14.0), "col": Color(0.68, 0.38, 0.18)},    # BengkelBuilding
	{"rect": Rect2(-65.0, 113.0, 26.0, 18.0), "col": Color(0.24, 0.56, 0.62)},  # ResortPantaiGaruda
	{"rect": Rect2(37.0, 116.0, 14.0, 12.0), "col": Color(0.55, 0.34, 0.22)},   # RestoranLaut
	{"rect": Rect2(14.0, -101.0, 20.0, 18.0), "col": Color(0.92, 0.78, 0.22)},  # Balaikota Nusantara
	{"rect": Rect2(45.0, -91.3, 14.0, 10.6), "col": Color(0.88, 0.34, 0.60)},   # Toko Pakaian & Aksesoris (Walk-in)
	{"rect": Rect2(192.0, -86.0, 24.0, 16.0), "col": Color(0.94, 0.66, 0.14)},  # Dealer Kendaraan Nusantara
	{"rect": Rect2(32.0, -334.0, 16.0, 12.0), "col": Color(0.22, 0.46, 0.76)},  # Loket Terminal Bus
	{"rect": Rect2(95.0, -332.0, 6.0, 16.0), "col": Color(0.95, 0.76, 0.16)},   # Halte Terminal 1
	{"rect": Rect2(95.0, -304.0, 6.0, 16.0), "col": Color(0.22, 0.76, 0.98)},   # Halte Terminal 2
	{"rect": Rect2(95.0, -276.0, 6.0, 16.0), "col": Color(0.98, 0.44, 0.24)},   # Halte Terminal 3
	{"rect": Rect2(-43.0, -330.0, 14.0, 8.0), "col": Color(0.14, 0.72, 0.48)},  # Loket Depo Sweeper
	# Bangunan Tambahan Pengisi Lahan Kosong
	{"rect": Rect2(-48.0, 38.0, 16.0, 18.0), "col": Color(0.36, 0.40, 0.46)},   # Parkir Mall
	{"rect": Rect2(34.0, 38.0, 18.0, 16.0), "col": Color(0.46, 0.36, 0.30)},    # Cafe Plasa SE
	{"rect": Rect2(-70.0, 5.0, 14.0, 14.0), "col": Color(0.34, 0.42, 0.50)},    # Galeri Kota W
	{"rect": Rect2(-217.0, -1.0, 18.0, 16.0), "col": Color(0.24, 0.56, 0.32)},  # Taman Warga Residen
	{"rect": Rect2(251.0, -95.0, 22.0, 14.0), "col": Color(0.32, 0.48, 0.68)},  # East Showroom (dipindahkan)
	{"rect": Rect2(254.0, -64.0, 20.0, 20.0), "col": Color(0.44, 0.42, 0.36)},  # Warehouse B
	{"rect": Rect2(256.0, 24.0, 18.0, 16.0), "col": Color(0.38, 0.44, 0.50)},   # Kantor Logistik
	{"rect": Rect2(196.0, 52.0, 28.0, 14.0), "col": Color(0.46, 0.40, 0.34)},   # Gudang Selatan
	{"rect": Rect2(162.0, 42.0, 18.0, 16.0), "col": Color(0.58, 0.38, 0.24)},   # Bengkel Alat Berat
	{"rect": Rect2(-2860.0, 69.0, 12.0, 14.0), "col": Color(0.14, 0.68, 0.92)}, # Asuransi Kota Hutan
	{"rect": Rect2(2848.0, 69.0, 12.0, 14.0), "col": Color(0.14, 0.68, 0.92)},  # Asuransi Kota Gurun
	{"rect": Rect2(-44.0, -145.0, 32.0, 26.0), "col": Color(0.08, 0.78, 0.48)}, # Garkot Kota Besar
	{"rect": Rect2(-2780.0, 66.0, 24.0, 20.0), "col": Color(0.08, 0.78, 0.48)}, # Garkot Kota Hutan
	{"rect": Rect2(2756.0, 66.0, 24.0, 20.0), "col": Color(0.08, 0.78, 0.48)},  # Garkot Kota Gurun
]

const BUS_TERMINAL_CENTER := Vector3(68.0, 0.0, -296.0)
const BUS_TERMINAL_GATE_POS := Vector3(13.0, 0.0, -296.0)
const BUS_TERMINAL_KIOSK_POS := Vector3(40.0, 0.0, -322.0)

const BUS_STOP_DURATION_SEC := 30.0
const BUS_STOP_RADIUS_M := 11.5

const SWEEPER_DEPOT_CENTER := Vector3(-58.0, 0.0, -298.0)
const SWEEPER_DEPOT_GATE_POS := Vector3(-13.0, 0.0, -298.0)
const SWEEPER_DEPOT_KIOSK_POS := Vector3(-36.0, 0.0, -318.0)
const SWEEPER_CHECKPOINT_RADIUS_M := 12.0

const SWEEPER_ROUTES: Array[Dictionary] = [
	{
		"id": "sw_route_1",
		"bay": 1,
		"name": "Sweeper 1 • Desa & Komplek Barat",
		"short_name": "Sweeper 1 (6 Titik Acak)",
		"reward": 45000,
		"color": Color(0.14, 0.88, 0.56),
		"bay_center": Vector3(-74.0, 0.0, -322.0),
		"return_pos": Vector3(-50.0, 0.0, -322.0),
		"return_label": "Parkiran Depo Sweeper 1",
		"path": [
			Vector3(-74.0, 0.0, -322.0), Vector3(-18.0, 0.0, -322.0), Vector3(-18.0, 0.0, -298.0), Vector3(0.0, 0.0, -298.0),
			Vector3(0.0, 0.0, -214.0), Vector3(-52.0, 0.0, -214.0), Vector3(52.0, 0.0, -214.0), Vector3(0.0, 0.0, -214.0),
			Vector3(0.0, 0.0, -20.0), Vector3(-144.0, 0.0, -20.0), Vector3(-144.0, 0.0, -65.0), Vector3(-248.0, 0.0, -65.0),
			Vector3(-275.0, 0.0, -65.0), Vector3(-275.0, 0.0, 25.0), Vector3(-190.0, 0.0, 25.0), Vector3(-144.0, 0.0, 25.0),
			Vector3(-144.0, 0.0, -20.0), Vector3(0.0, 0.0, -20.0), Vector3(0.0, 0.0, -298.0), Vector3(-18.0, 0.0, -298.0),
			Vector3(-50.0, 0.0, -298.0), Vector3(-50.0, 0.0, -322.0),
		],
		"stops": [
			{"id": "sw1_1", "label": "Jl. Desa Barat", "pos": Vector3(-52.0, 0.0, -214.0)},
			{"id": "sw1_2", "label": "Jl. Desa Timur", "pos": Vector3(52.0, 0.0, -214.0)},
			{"id": "sw1_3", "label": "Jl. Komplek Utara", "pos": Vector3(-248.0, 0.0, -65.0)},
			{"id": "sw1_4", "label": "Jl. Komplek Barat", "pos": Vector3(-275.0, 0.0, -20.0)},
			{"id": "sw1_5", "label": "Jl. Komplek Selatan", "pos": Vector3(-190.0, 0.0, 25.0)},
			{"id": "sw1_6", "label": "Jl. Komplek Timur", "pos": Vector3(-144.0, 0.0, -40.0)},
		],
	},
	{
		"id": "sw_route_2",
		"bay": 2,
		"name": "Sweeper 2 • Sabuk Ring Road Dalam",
		"short_name": "Sweeper 2 (8 Titik Acak)",
		"reward": 65000,
		"color": Color(0.16, 0.82, 0.88),
		"bay_center": Vector3(-74.0, 0.0, -298.0),
		"return_pos": Vector3(-50.0, 0.0, -298.0),
		"return_label": "Parkiran Depo Sweeper 2",
		"path": [
			Vector3(-74.0, 0.0, -298.0), Vector3(0.0, 0.0, -298.0), Vector3(0.0, 0.0, -680.0),
			Vector3(-340.0, 0.0, -680.0), Vector3(340.0, 0.0, -680.0), Vector3(680.0, 0.0, -680.0),
			Vector3(680.0, 0.0, -340.0), Vector3(680.0, 0.0, 340.0), Vector3(680.0, 0.0, 680.0),
			Vector3(340.0, 0.0, 680.0), Vector3(-340.0, 0.0, 680.0), Vector3(-680.0, 0.0, 680.0),
			Vector3(-680.0, 0.0, 340.0), Vector3(-680.0, 0.0, -340.0), Vector3(-680.0, 0.0, -680.0),
			Vector3(0.0, 0.0, -680.0), Vector3(0.0, 0.0, -298.0), Vector3(-50.0, 0.0, -298.0),
		],
		"stops": [
			{"id": "sw2_1", "label": "Ring Utara Barat", "pos": Vector3(-340.0, 0.0, -680.0)},
			{"id": "sw2_2", "label": "Ring Utara Timur", "pos": Vector3(340.0, 0.0, -680.0)},
			{"id": "sw2_3", "label": "Ring Timur Utara", "pos": Vector3(680.0, 0.0, -340.0)},
			{"id": "sw2_4", "label": "Ring Timur Selatan", "pos": Vector3(680.0, 0.0, 340.0)},
			{"id": "sw2_5", "label": "Ring Selatan Timur", "pos": Vector3(340.0, 0.0, 680.0)},
			{"id": "sw2_6", "label": "Ring Selatan Barat", "pos": Vector3(-340.0, 0.0, 680.0)},
			{"id": "sw2_7", "label": "Ring Barat Selatan", "pos": Vector3(-680.0, 0.0, 340.0)},
			{"id": "sw2_8", "label": "Ring Barat Utara", "pos": Vector3(-680.0, 0.0, -340.0)},
		],
	},
	{
		"id": "sw_route_3",
		"bay": 3,
		"name": "Sweeper 3 • Lingkar Luar & Bioma",
		"short_name": "Sweeper 3 (10 Titik Acak)",
		"reward": 95000,
		"color": Color(0.64, 0.90, 0.20),
		"bay_center": Vector3(-74.0, 0.0, -274.0),
		"return_pos": Vector3(-50.0, 0.0, -274.0),
		"return_label": "Parkiran Depo Sweeper 3",
		"path": [
			Vector3(-74.0, 0.0, -274.0), Vector3(-18.0, 0.0, -274.0), Vector3(-18.0, 0.0, -298.0), Vector3(0.0, 0.0, -298.0),
			Vector3(0.0, 0.0, -1120.0), Vector3(-560.0, 0.0, -1120.0), Vector3(560.0, 0.0, -1120.0), Vector3(1120.0, 0.0, -1120.0),
			Vector3(1120.0, 0.0, -560.0), Vector3(1120.0, 0.0, 360.0), Vector3(1120.0, 0.0, 680.0), Vector3(-1120.0, 0.0, 680.0),
			Vector3(-1120.0, 0.0, 360.0), Vector3(-1120.0, 0.0, -560.0), Vector3(-1120.0, 0.0, -1120.0), Vector3(0.0, 0.0, -1120.0),
			Vector3(0.0, 0.0, -1400.0), Vector3(-2800.0, 0.0, -1400.0), Vector3(-2800.0, 0.0, -760.0), Vector3(-2800.0, 0.0, -1400.0),
			Vector3(0.0, 0.0, -1400.0), Vector3(0.0, 0.0, -4200.0), Vector3(-1200.0, 0.0, -4200.0), Vector3(1200.0, 0.0, -4200.0),
			Vector3(0.0, 0.0, -4200.0), Vector3(0.0, 0.0, -1400.0), Vector3(2800.0, 0.0, -1400.0), Vector3(2800.0, 0.0, -760.0),
			Vector3(2800.0, 0.0, -1400.0), Vector3(0.0, 0.0, -1400.0), Vector3(0.0, 0.0, -298.0), Vector3(-18.0, 0.0, -298.0),
			Vector3(-50.0, 0.0, -298.0), Vector3(-50.0, 0.0, -274.0),
		],
		"stops": [
			{"id": "sw3_1", "label": "Ring Luar Utara Barat", "pos": Vector3(-560.0, 0.0, -1120.0)},
			{"id": "sw3_2", "label": "Ring Luar Utara Timur", "pos": Vector3(560.0, 0.0, -1120.0)},
			{"id": "sw3_3", "label": "Ring Luar Timur Utara", "pos": Vector3(1120.0, 0.0, -560.0)},
			{"id": "sw3_4", "label": "Ring Luar Timur Selatan", "pos": Vector3(1120.0, 0.0, 360.0)},
			{"id": "sw3_5", "label": "Ring Luar Barat Selatan", "pos": Vector3(-1120.0, 0.0, 360.0)},
			{"id": "sw3_6", "label": "Ring Luar Barat Utara", "pos": Vector3(-1120.0, 0.0, -560.0)},
			{"id": "sw3_7", "label": "Jalur Hutan Utara", "pos": Vector3(-2800.0, 0.0, -760.0)},
			{"id": "sw3_8", "label": "Tol Puncak Utara Barat", "pos": Vector3(-1200.0, 0.0, -4200.0)},
			{"id": "sw3_9", "label": "Tol Puncak Utara Timur", "pos": Vector3(1200.0, 0.0, -4200.0)},
			{"id": "sw3_10", "label": "Jalur Gurun Utara", "pos": Vector3(2800.0, 0.0, -760.0)},
		],
	},
]

const BUS_ROUTES: Array[Dictionary] = [
	{
		"id": "route_1",
		"bay": 1,
		"name": "Rute 1 • Dalam Kota & Pantai",
		"short_name": "Rute 1 (6 Halte)",
		"reward": 65000,
		"color": Color(0.98, 0.78, 0.16),
		"bay_center": Vector3(86.0, 0.0, -324.0),
		"return_pos": Vector3(64.0, 0.0, -324.0),
		"return_label": "Halte Terminal 1",
		"path": [
			Vector3(86.0, 0.0, -324.0), Vector3(18.0, 0.0, -324.0), Vector3(18.0, 0.0, -296.0), Vector3(0.0, 0.0, -296.0),
			Vector3(0.0, 0.0, -92.0), Vector3(0.0, 0.0, -39.0), Vector3(0.0, 0.0, 12.0), Vector3(0.0, 0.0, 48.0),
			Vector3(0.0, 0.0, 130.0), Vector3(0.0, 0.0, 146.0), Vector3(-58.0, 0.0, 146.0),
			Vector3(0.0, 0.0, 146.0), Vector3(0.0, 0.0, -296.0), Vector3(18.0, 0.0, -296.0),
			Vector3(18.0, 0.0, -324.0), Vector3(64.0, 0.0, -324.0),
		],
		"stops": [
			{"id": "halte_balaikota", "label": "Halte Balaikota", "pos": Vector3(13.5, 0.0, -92.0)},
			{"id": "halte_downtown", "label": "Halte Downtown", "pos": Vector3(14.0, 0.0, -39.0)},
			{"id": "halte_rs", "label": "Halte Rumah Sakit", "pos": Vector3(13.5, 0.0, 12.0)},
			{"id": "halte_mall", "label": "Halte Plaza Mall", "pos": Vector3(-13.5, 0.0, 48.0)},
			{"id": "halte_pantai", "label": "Halte Pantai Garuda", "pos": Vector3(-14.6, 0.0, 130.0)},
			{"id": "halte_pesisir_barat", "label": "Halte Boulevard Pantai", "pos": Vector3(-58.0, 0.0, 135.5)},
		],
	},
	{
		"id": "route_2",
		"bay": 2,
		"name": "Rute 2 • Lintas Distrik Kota",
		"short_name": "Rute 2 (8 Halte)",
		"reward": 95000,
		"color": Color(0.22, 0.76, 1.0),
		"bay_center": Vector3(86.0, 0.0, -296.0),
		"return_pos": Vector3(64.0, 0.0, -296.0),
		"return_label": "Halte Terminal 2",
		"path": [
			Vector3(86.0, 0.0, -296.0), Vector3(0.0, 0.0, -296.0), Vector3(0.0, 0.0, -104.0), Vector3(0.0, 0.0, -20.0),
			Vector3(-144.0, 0.0, -20.0), Vector3(-144.0, 0.0, -65.0), Vector3(-190.0, 0.0, -65.0), Vector3(-275.0, 0.0, -65.0),
			Vector3(-275.0, 0.0, 25.0), Vector3(-240.0, 0.0, 25.0), Vector3(-144.0, 0.0, 25.0), Vector3(-144.0, 0.0, -20.0),
			Vector3(172.0, 0.0, -20.0), Vector3(204.0, 0.0, -20.0), Vector3(235.0, 0.0, -20.0), Vector3(0.0, 0.0, -20.0),
			Vector3(0.0, 0.0, 12.0), Vector3(0.0, 0.0, 146.0), Vector3(82.0, 0.0, 146.0),
			Vector3(0.0, 0.0, 146.0), Vector3(0.0, 0.0, -296.0), Vector3(64.0, 0.0, -296.0),
		],
		"stops": [
			{"id": "halte_taman_kota", "label": "Halte Taman Kota", "pos": Vector3(-13.5, 0.0, -104.0)},
			{"id": "halte_residen_barat", "label": "Halte Perumahan Barat", "pos": Vector3(-190.0, 0.0, -56.0)},
			{"id": "halte_bukit_mewah", "label": "Halte Villa Kemang", "pos": Vector3(-240.0, 0.0, 34.0)},
			{"id": "halte_industri", "label": "Halte Kawasan Industri", "pos": Vector3(172.0, 0.0, -8.5)},
			{"id": "halte_dealer", "label": "Halte Dealer Kendaraan", "pos": Vector3(204.0, 0.0, -32.0)},
			{"id": "halte_pelabuhan", "label": "Halte Pelabuhan Timur", "pos": Vector3(235.0, 0.0, -8.5)},
			{"id": "halte_polres", "label": "Halte Polres", "pos": Vector3(-13.5, 0.0, 12.0)},
			{"id": "halte_pesisir_timur", "label": "Halte Pesisir Timur", "pos": Vector3(82.0, 0.0, 135.5)},
		],
	},
	{
		"id": "route_3",
		"bay": 3,
		"name": "Rute 3 • Rimba, Oasis & Gunung",
		"short_name": "Rute 3 (10 Halte)",
		"reward": 130000,
		"color": Color(0.98, 0.44, 0.24),
		"bay_center": Vector3(86.0, 0.0, -268.0),
		"return_pos": Vector3(64.0, 0.0, -268.0),
		"return_label": "Halte Terminal 3",
		"path": [
			Vector3(86.0, 0.0, -268.0), Vector3(18.0, 0.0, -268.0), Vector3(18.0, 0.0, -296.0), Vector3(0.0, 0.0, -296.0),
			Vector3(0.0, 0.0, -680.0), Vector3(0.0, 0.0, -1388.0), Vector3(0.0, 0.0, -1556.0), Vector3(0.0, 0.0, -1400.0),
			Vector3(-2800.0, 0.0, -1400.0), Vector3(-2800.0, 0.0, -36.0), Vector3(-2800.0, 0.0, 46.0), Vector3(-2800.0, 0.0, -20.0),
			Vector3(-1120.0, 0.0, -20.0), Vector3(1120.0, 0.0, -20.0), Vector3(2800.0, 0.0, -20.0),
			Vector3(2800.0, 0.0, -36.0), Vector3(2800.0, 0.0, -62.0), Vector3(2800.0, 0.0, -1400.0),
			Vector3(0.0, 0.0, -1400.0), Vector3(0.0, 0.0, -206.0), Vector3(0.0, 0.0, -296.0),
			Vector3(18.0, 0.0, -296.0), Vector3(18.0, 0.0, -268.0), Vector3(64.0, 0.0, -268.0),
		],
		"stops": [
			{"id": "halte_ring_utara", "label": "Halte Ring Road Utara", "pos": Vector3(13.5, 0.0, -662.0)},
			{"id": "halte_gunung_bawah", "label": "Halte Kaki Gunung", "pos": Vector3(13.5, 0.0, -1386.0)},
			{"id": "halte_gardu_pandang", "label": "Halte Gardu Pandang", "pos": Vector3(-13.5, 0.0, -1556.0)},
			{"id": "halte_rimba_barat", "label": "Halte Desa Rimba", "pos": Vector3(-2786.0, 0.0, -36.0)},
			{"id": "halte_spbu_rimba", "label": "Halte SPBU Rimba", "pos": Vector3(-2814.0, 0.0, 46.0)},
			{"id": "halte_simpang_barat", "label": "Halte Simpang Hutan", "pos": Vector3(-1098.0, 0.0, -34.0)},
			{"id": "halte_logistik_timur", "label": "Halte Tol Timur", "pos": Vector3(1098.0, 0.0, -34.0)},
			{"id": "halte_oasis_gurun", "label": "Halte Kota Oasis", "pos": Vector3(2786.0, 0.0, -36.0)},
			{"id": "halte_rs_oasis", "label": "Halte RS Oasis", "pos": Vector3(2786.0, 0.0, -62.0)},
			{"id": "halte_desa", "label": "Halte Desa Pedesaan", "pos": Vector3(-14.0, 0.0, -206.0)},
		],
	},
]

const POIS: Array[Dictionary] = [
	{
		"id": "terminal_bus",
		"name": "Terminal Bus Utama Nusantara",
		"short": "Terminal Bus",
		"tag": "TB",
		"category": "bus",
		"categories": ["bus", "service", "job"],
		"district": "UTARA (BALAIKOTA & DESA)",
		"pos": Vector3(68.0, 0.0, -296.0),
		"col": Color(0.98, 0.78, 0.16),
		"desc": "Terminal Bus Utama dengan 1 gerbang keluar-masuk, 3 halte terminal (masing-masing 3 bus), & Parkiran Khusus Bus.",
		"rp_hint": "Ambil bus di Parkiran Khusus • 3 Rute: 6/8/10 Halte (Rp 65rb–130rb)",
	},
	{
		"id": "depo_sweeper",
		"name": "Depo Sweeper Utama Nusantara",
		"short": "Depo Sweeper",
		"tag": "SW",
		"category": "job",
		"categories": ["job", "service"],
		"district": "UTARA BARAT (SEBERANG TERMINAL)",
		"pos": Vector3(-58.0, 0.0, -298.0),
		"col": Color(0.14, 0.88, 0.56),
		"desc": "Depo pembersih jalan dengan 1 gerbang keluar-masuk & Parkiran Khusus Sweeper (3 jalur × 3 kendaraan). Tanpa halte & tanpa tunggu.",
		"rp_hint": "Ambil Sweeper di Parkiran Khusus • 3 Rute: 6/8/10 Titik (Rp 45rb–95rb)",
	},
	{
		"id": "balaikota_ktp",
		"name": "Balaikota Nusantara (Layanan KTP)",
		"short": "Balaikota KTP",
		"tag": "ID",
		"category": "service",
		"categories": ["service"],
		"district": "DOWNTOWN UTARA",
		"pos": Vector3(24.0, 0.0, -92.0),
		"col": Color(0.96, 0.80, 0.16),
		"desc": "Pusat pemerintahan & pembuatan KTP warga baru sebelum bekerja atau membeli kendaraan.",
		"rp_hint": "Wajib KTP warga baru • Rp 25.000",
	},
	{
		"id": "rs_nusantara",
		"name": "Rumah Sakit Nusantara",
		"short": "Rumah Sakit",
		"tag": "+",
		"category": "service",
		"categories": ["service", "job"],
		"district": "DOWNTOWN TIMUR",
		"pos": Vector3(38.0, 0.0, 12.0),
		"col": Color(0.95, 0.26, 0.28),
		"desc": "Fasilitas kesehatan IGD, Apotek & loker dinas Perawat (dapat dimasuki langsung).",
		"rp_hint": "Layanan Medis • On Duty Perawat (Rp 90.000/misi)",
	},
	{
		"id": "polres_nusantara",
		"name": "Kantor Polisi (Polres)",
		"short": "Polres",
		"tag": "P",
		"category": "service",
		"categories": ["service", "job"],
		"district": "DOWNTOWN BARAT SELATAN",
		"pos": Vector3(-38.0, 0.0, 12.0),
		"col": Color(0.28, 0.62, 0.98),
		"desc": "Markas Kepolisian lengkap dengan Loket SIM Satlantas, Loker Seragam, Sel Tahanan, & Papan Misi Patroli/Tilang/Buronan.",
		"rp_hint": "Loket SIM (Khusus Polisi) • On Duty Polisi • Patroli, Tilang, & Buronan",
	},
	{
		"id": "bank_nusantara",
		"name": "Bank Nusantara Pusat",
		"short": "Bank / ATM",
		"tag": "$",
		"category": "service",
		"categories": ["service"],
		"district": "DOWNTOWN BARAT UTARA",
		"pos": Vector3(-36.0, 0.0, -52.0),
		"col": Color(0.96, 0.72, 0.12),
		"desc": "Gedung Bank Nusantara dengan lobi ATM, loket Teller antipeluru, dan Ruang Brankas Emas.",
		"rp_hint": "Layanan Bank & ATM • Setor / Tarik Tunai",
	},
	{
		"id": "pangkalan_taksi",
		"name": "Pusat Kerja & Side Job Kota",
		"short": "Pusat Kerja",
		"tag": "J",
		"category": "job",
		"categories": ["job"],
		"district": "DOWNTOWN TENGAH",
		"pos": Vector3(-13.8, 0.0, -5.5),
		"col": Color(0.12, 0.84, 0.56),
		"desc": "Titik informasi pekerjaan utama (Polisi/Perawat/Mekanik) dan side job (Bus, Sweeper, Sampah).",
		"rp_hint": "Wajib KTP • Side Job jeda 3 menit",
	},
	{
		"id": "bengkel_mekanik",
		"name": "Bengkel Mekanik Industri",
		"short": "Bengkel",
		"tag": "W",
		"category": "job",
		"categories": ["job"],
		"district": "INDUSTRIAL",
		"pos": Vector3(172.0, 0.0, 24.5),
		"col": Color(0.95, 0.58, 0.15),
		"desc": "Bengkel servis kendaraan warga dan titik pos pekerjaan Mekanik (butuh persetujuan Admin).",
		"rp_hint": "Job Utama Mekanik (Rp 85.000/misi) • Izin Admin",
	},
	{
		"id": "gudang_kurir",
		"name": "TPS Pengolahan (Pengangkut Sampah)",
		"short": "Side Job Sampah",
		"tag": "TP",
		"category": "job",
		"categories": ["job"],
		"district": "INDUSTRIAL TIMUR",
		"pos": Vector3(235.0, 0.0, -36.5),
		"col": Color(0.16, 0.82, 0.62),
		"desc": "Titik side job Pengangkut Sampah kawasan industri timur.",
		"rp_hint": "Side Job Sampah (Rp 70.000) • Jeda 3 menit",
	},
	{
		"id": "agen_properti",
		"name": "Agen Properti & Perumahan",
		"short": "Properti",
		"tag": "PR",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "RESIDENTIAL",
		"pos": Vector3(-224.0, 0.0, -6.5),
		"col": Color(0.96, 0.68, 0.18),
		"desc": "Lokasi pembelian Rumah Tipe 45, Villa Tropis, dan akses kepemilikan hunian.",
		"rp_hint": "Properti & Hunian Pribadi • Komplek Barat",
	},
	{
		"id": "warung_pantai",
		"name": "Warung Pesisir & Toko Perlengkapan",
		"short": "Warung Pesisir",
		"tag": "WP",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "COASTAL",
		"pos": Vector3(32.0, 0.0, 138.0),
		"col": Color(0.14, 0.84, 0.56),
		"desc": "Menjual Nasi Padang, Air Mineral, Perban, Medkit, Rompi Armor, dan Pelampung.",
		"rp_hint": "Toko Kebutuhan & Perlengkapan • Boulevard Pesisir",
	},
	{
		"id": "plaza_mall",
		"name": "Plaza Mall Downtown",
		"short": "Plaza Mall",
		"tag": "M",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "DOWNTOWN BARAT DAYA",
		"pos": Vector3(-72.0, 0.0, 48.0),
		"col": Color(0.72, 0.52, 0.96),
		"desc": "Pusat perbelanjaan modern Downtown sekaligus titik tujuan antar penumpang Taksi.",
		"rp_hint": "Landmark Komersial & Titik Tujuan Misi",
	},
	{
		"id": "grand_hotel",
		"name": "Grand Hotel Nusantara",
		"short": "Grand Hotel",
		"tag": "G",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "DOWNTOWN TENGGARA",
		"pos": Vector3(72.0, 0.0, 46.0),
		"col": Color(0.45, 0.72, 0.96),
		"desc": "Hotel pencakar langit di sisi timur alun-alun Downtown Nusantara.",
		"rp_hint": "Landmark Komersial Downtown Timur",
	},
	{
		"id": "resort_pantai",
		"name": "Resort & Dermaga Pantai Garuda",
		"short": "Resort & Dermaga",
		"tag": "RS",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "COASTAL BARAT",
		"pos": Vector3(-52.0, 0.0, 136.0),
		"col": Color(0.24, 0.82, 0.88),
		"desc": "Area wisata tepi laut, dermaga kapal nelayan, dan kamar Penthouse Pantai.",
		"rp_hint": "Wisata Pantai, Dermaga & Properti Penthouse",
	},
	{
		"id": "desa_countryside",
		"name": "Desa Pegunungan Countryside",
		"short": "Desa Utara",
		"tag": "DS",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "COUNTRYSIDE",
		"pos": Vector3(0.0, 0.0, -205.0),
		"col": Color(0.46, 0.82, 0.42),
		"desc": "Perkampungan asri di kaki pegunungan utara beserta jalur tanah perbukitan.",
		"rp_hint": "Kawasan Pegunungan & Rute Pengiriman Utara",
	},
	{
		"id": "resto_kota_besar",
		"name": "Resto Nusantara (Kota Besar)",
		"short": "Resto Kota",
		"tag": "R",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "KOTA BESAR",
		"pos": Vector3(-62.0, 0.0, -98.0),
		"col": Color(0.94, 0.50, 0.16),
		"desc": "Restoran masakan Nusantara untuk memulihkan HP +40% seharga Rp 25.000.",
		"rp_hint": "Makan Hangat Rp 25.000 (+40% HP)",
	},
	{
		"id": "spbu_kota_besar",
		"name": "SPBU Nusantara (Kota Besar)",
		"short": "SPBU Kota",
		"tag": "F",
		"category": "service",
		"categories": ["service"],
		"district": "KOTA BESAR",
		"pos": Vector3(52.0, 0.0, -112.0),
		"col": Color(0.92, 0.22, 0.22),
		"desc": "Stasiun Pengisian Bahan Bakar Umum untuk kendaraan terdekat.",
		"rp_hint": "Isi BBM Penuh Rp 40.000 (100%)",
	},
	{
		"id": "rs_rimba",
		"name": "RS Desa Rimba",
		"short": "RS Rimba",
		"tag": "+",
		"category": "service",
		"categories": ["service", "job"],
		"district": "DESA RIMBA • HUTAN",
		"pos": Vector3(-2852.0, 0.0, -46.0),
		"col": Color(0.95, 0.26, 0.28),
		"desc": "Rumah Sakit lengkap di kawasan hutan barat (dapat dimasuki langsung).",
		"rp_hint": "Pulih HP & Armor • Loker Dinas Perawat",
	},
	{
		"id": "resto_rimba",
		"name": "Resto Rimba",
		"short": "Resto Rimba",
		"tag": "R",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "DESA RIMBA • HUTAN",
		"pos": Vector3(-2750.0, 0.0, -46.0),
		"col": Color(0.24, 0.78, 0.36),
		"desc": "Rumah makan kayu di Desa Rimba untuk mengisi ulang HP.",
		"rp_hint": "Makan Rp 25.000 (+40% HP)",
	},
	{
		"id": "spbu_rimba",
		"name": "SPBU Desa Rimba",
		"short": "SPBU Rimba",
		"tag": "F",
		"category": "service",
		"categories": ["service"],
		"district": "DESA RIMBA • HUTAN",
		"pos": Vector3(-2852.0, 0.0, 46.0),
		"col": Color(0.92, 0.22, 0.22),
		"desc": "SPBU di jalur hutan barat menuju Danau Rimba.",
		"rp_hint": "Isi BBM Penuh Rp 40.000 (100%)",
	},
	{
		"id": "rs_oasis",
		"name": "RS Kota Oasis",
		"short": "RS Oasis",
		"tag": "+",
		"category": "service",
		"categories": ["service", "job"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2750.0, 0.0, -46.0),
		"col": Color(0.95, 0.26, 0.28),
		"desc": "Rumah Sakit regional di tengah Gurun Timur.",
		"rp_hint": "Pulih HP & Armor • Loker Dinas Perawat",
	},
	{
		"id": "resto_oasis",
		"name": "Resto Oasis",
		"short": "Resto Oasis",
		"tag": "R",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2852.0, 0.0, -46.0),
		"col": Color(0.90, 0.58, 0.18),
		"desc": "Restoran gurun di Kota Oasis untuk istirahat & pulih HP.",
		"rp_hint": "Makan Rp 25.000 (+40% HP)",
	},
	{
		"id": "spbu_oasis",
		"name": "SPBU Kota Oasis",
		"short": "SPBU Oasis",
		"tag": "F",
		"category": "service",
		"categories": ["service"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2852.0, 0.0, 46.0),
		"col": Color(0.92, 0.22, 0.22),
		"desc": "SPBU kawasan gurun timur dekat Oasis Lagoon.",
		"rp_hint": "Isi BBM Penuh Rp 40.000 (100%)",
	},
	{
		"id": "asuransi_hutan",
		"name": "Asuransi Kendaraan — Kota Hutan",
		"short": "Asuransi Hutan",
		"tag": "AS",
		"category": "service",
		"categories": ["service"],
		"district": "DESA RIMBA • HUTAN",
		"pos": Vector3(-2854.0, 0.0, 76.0),
		"col": Color(0.14, 0.68, 0.92),
		"desc": "Kantor asuransi kendaraan cabang Kota Hutan. Klaim kendaraan meledak atau masuk air (maksimal 3x per kendaraan).",
		"rp_hint": "Klaim Asuransi Kendaraan • Maks 3x/Unit",
	},
	{
		"id": "asuransi_gurun",
		"name": "Asuransi Kendaraan — Kota Gurun",
		"short": "Asuransi Gurun",
		"tag": "AS",
		"category": "service",
		"categories": ["service"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2854.0, 0.0, 76.0),
		"col": Color(0.14, 0.68, 0.92),
		"desc": "Kantor asuransi kendaraan cabang Kota Gurun. Klaim kendaraan meledak atau masuk air (maksimal 3x per kendaraan).",
		"rp_hint": "Klaim Asuransi Kendaraan • Maks 3x/Unit",
	},
	{
		"id": "garkot_pusat",
		"name": "Garkot — Garasi Kota Besar",
		"short": "Garkot Pusat",
		"tag": "GK",
		"category": "service",
		"categories": ["service"],
		"district": "PUSAT KOTA • UTARA",
		"pos": Vector3(-28.0, 0.0, -132.0),
		"col": Color(0.08, 0.80, 0.50),
		"desc": "Lahan Garasi Kota (Garkot) dengan marka garis lane lengkap. Tekan klakson [H] saat berkendara untuk simpan otomatis & keluar, atau tekan klakson saat jalan kaki untuk mengambil kendaraan tersimpan.",
		"rp_hint": "Klakson [H] • Simpan & Ambil Kendaraan",
	},
	{
		"id": "garkot_hutan",
		"name": "Garkot — Garasi Kota Hutan",
		"short": "Garkot Hutan",
		"tag": "GK",
		"category": "service",
		"categories": ["service"],
		"district": "DESA RIMBA • HUTAN",
		"pos": Vector3(-2768.0, 0.0, 76.0),
		"col": Color(0.08, 0.80, 0.50),
		"desc": "Lahan Garasi Kota (Garkot) cabang Desa Rimba. Tekan klakson [H] untuk simpan/ambil kendaraan pribadi Anda.",
		"rp_hint": "Klakson [H] • Simpan & Ambil Kendaraan",
	},
	{
		"id": "garkot_gurun",
		"name": "Garkot — Garasi Kota Gurun",
		"short": "Garkot Gurun",
		"tag": "GK",
		"category": "service",
		"categories": ["service"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2768.0, 0.0, 76.0),
		"col": Color(0.08, 0.80, 0.50),
		"desc": "Lahan Garasi Kota (Garkot) cabang Kota Oasis. Tekan klakson [H] untuk simpan/ambil kendaraan pribadi Anda.",
		"rp_hint": "Klakson [H] • Simpan & Ambil Kendaraan",
	},
	{
		"id": "toko_senjata_gurun",
		"name": "Toko Senjata Gurun (Pasar Gelap)",
		"short": "Senjata Gurun",
		"tag": "SG",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2908.0, 0.0, 32.0),
		"col": Color(0.94, 0.24, 0.20),
		"desc": "Bunker penjualan senjata ilegal lengkap dengan kasir NPC & rak senjata di sisi timur Kota Oasis.",
		"rp_hint": "Beli Pistol 9mm (Rp 350.000) & Peluru 9mm",
	},
	{
		"id": "gardu_pandang",
		"name": "Gardu Pandang Pegunungan",
		"short": "Gardu Pandang",
		"tag": "GP",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "PEGUNUNGAN NUSANTARA",
		"pos": Vector3(-38.0, 0.0, -1560.0),
		"col": Color(0.84, 0.94, 1.0),
		"desc": "Dek kayu menghadap air terjun & puncak salju Pegunungan Nusantara.",
		"rp_hint": "Spot Wisata Alam & Bangku Santai",
	},
	{
		"id": "toko_downtown",
		"name": "Toko Nusantara Kota (Downtown)",
		"short": "Toko Kota",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "DOWNTOWN UTARA",
		"pos": Vector3(-24.0, 0.0, -92.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket serba ada: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_residensial",
		"name": "Toko Residensial",
		"short": "Toko Residen",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "RESIDENTIAL",
		"pos": Vector3(-190.0, 0.0, -40.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket perumahan: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_industri",
		"name": "Toko Kawasan Industri",
		"short": "Toko Industri",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "INDUSTRIAL",
		"pos": Vector3(162.0, 0.0, -34.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket pekerja industri: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_pantai",
		"name": "Toko Pantai Garuda",
		"short": "Toko Pantai",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "COASTAL",
		"pos": Vector3(18.0, 0.0, 122.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket pesisir: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_desa",
		"name": "Toko Pedesaan",
		"short": "Toko Desa",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "COUNTRYSIDE",
		"pos": Vector3(26.0, 0.0, -198.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket pedesaan: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_rimba",
		"name": "Toko Desa Rimba",
		"short": "Toko Rimba",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "DESA RIMBA • HUTAN",
		"pos": Vector3(-2782.0, 0.0, -76.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket kawasan hutan: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_oasis",
		"name": "Toko Kota Oasis",
		"short": "Toko Oasis",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "KOTA OASIS • GURUN",
		"pos": Vector3(2800.0, 0.0, -76.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket gurun timur: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "toko_alpine",
		"name": "Toko Pegunungan Nusantara",
		"short": "Toko Gunung",
		"tag": "S",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "PEGUNUNGAN NUSANTARA",
		"pos": Vector3(24.0, 0.0, -1382.0),
		"col": Color(0.08, 0.82, 0.58),
		"desc": "Minimarket puncak utara: Air Mineral, Nasi Padang, Jerigen Minyak, Rokok (+Armor), Toolkit.",
		"rp_hint": "Belanja Item Kebutuhan & Alat Kendaraan",
	},
	{
		"id": "dealer_kendaraan",
		"name": "Dealer Kendaraan Nusantara",
		"short": "Dealer Mobil",
		"tag": "DL",
		"category": "commercial",
		"categories": ["commercial", "service"],
		"district": "INDUSTRIAL UTARA",
		"pos": Vector3(204.0, 0.0, -77.5),
		"col": Color(0.96, 0.68, 0.14),
		"desc": "Showroom resmi pembelian kendaraan pribadi (mobil & motor). Wajib memiliki KTP.",
		"rp_hint": "Beli Kendaraan Pribadi • Kunci / Buka Otomatis",
	},
	{
		"id": "toko_pakaian",
		"name": "Toko Pakaian & Aksesoris Nusantara",
		"short": "Toko Pakaian",
		"tag": "PK",
		"category": "commercial",
		"categories": ["commercial"],
		"district": "DOWNTOWN UTARA",
		"pos": Vector3(52.0, 0.0, -86.0),
		"col": Color(0.92, 0.34, 0.62),
		"desc": "Butik walk-in berpintu kaca otomatis dengan Kasir & Ruang Ganti. Satu-satunya tempat membeli dan mengganti rambut, baju, celana, sepatu, dan aksesori.",
		"rp_hint": "Masuk • Kasir & Ruang Ganti Pakaian",
	},
	{
		"id": "taman_kota",
		"name": "Taman Kota Nusantara (Checkpoint)",
		"short": "Taman Kota",
		"tag": "TM",
		"category": "service",
		"categories": ["service"],
		"district": "DOWNTOWN BARAT UTARA",
		"pos": Vector3(-80.0, 0.0, -104.0),
		"col": Color(0.18, 0.86, 0.50),
		"desc": "Monumen utama NUSANTARA LIFE RP dan titik awal checkpoint warga baru.",
		"rp_hint": "Titik Awal Warga Baru",
	},
	# --- Halte Rute 1 (Terminal 1 • 6 Halte) ---
	{"id": "halte_balaikota", "name": "Halte Balaikota (Rute 1)", "short": "H. Balaikota", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DOWNTOWN UTARA", "pos": Vector3(13.5, 0.0, -92.0), "col": Color(0.98, 0.78, 0.16), "desc": "Pemberhentian Bus Rute 1 (30 detik) di dekat Balaikota.", "rp_hint": "Rute 1 • Halte 1/6"},
	{"id": "halte_downtown", "name": "Halte Downtown (Rute 1)", "short": "H. Downtown", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DOWNTOWN", "pos": Vector3(14.0, 0.0, -39.0), "col": Color(0.98, 0.78, 0.16), "desc": "Pemberhentian Bus Rute 1 (30 detik) di jantung Downtown.", "rp_hint": "Rute 1 • Halte 2/6"},
	{"id": "halte_rs", "name": "Halte Rumah Sakit (Rute 1)", "short": "H. RS Pusat", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DOWNTOWN TIMUR", "pos": Vector3(13.5, 0.0, 12.0), "col": Color(0.98, 0.78, 0.16), "desc": "Pemberhentian Bus Rute 1 (30 detik) di depan RS Nusantara.", "rp_hint": "Rute 1 • Halte 3/6"},
	{"id": "halte_mall", "name": "Halte Plaza Mall (Rute 1)", "short": "H. Plaza Mall", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DOWNTOWN SELATAN", "pos": Vector3(-13.5, 0.0, 48.0), "col": Color(0.98, 0.78, 0.16), "desc": "Pemberhentian Bus Rute 1 (30 detik) di depan Plaza Mall.", "rp_hint": "Rute 1 • Halte 4/6"},
	{"id": "halte_pantai", "name": "Halte Pantai Garuda (Rute 1)", "short": "H. Pantai", "tag": "H", "category": "bus", "categories": ["bus"], "district": "COASTAL", "pos": Vector3(-14.6, 0.0, 130.0), "col": Color(0.98, 0.78, 0.16), "desc": "Pemberhentian Bus Rute 1 (30 detik) di tepi Pantai Garuda.", "rp_hint": "Rute 1 • Halte 5/6"},
	{"id": "halte_pesisir_barat", "name": "Halte Boulevard Pantai (Rute 1)", "short": "H. Boulevard", "tag": "H", "category": "bus", "categories": ["bus"], "district": "COASTAL BARAT", "pos": Vector3(-58.0, 0.0, 135.5), "col": Color(0.98, 0.78, 0.16), "desc": "Pemberhentian Bus Rute 1 (30 detik) dekat Resort Pantai.", "rp_hint": "Rute 1 • Halte 6/6"},
	# --- Halte Rute 2 (Terminal 2 • 8 Halte) ---
	{"id": "halte_taman_kota", "name": "Halte Taman Kota (Rute 2)", "short": "H. Taman Kota", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DOWNTOWN BARAT", "pos": Vector3(-13.5, 0.0, -104.0), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) dekat Taman Kota.", "rp_hint": "Rute 2 • Halte 1/8"},
	{"id": "halte_residen_barat", "name": "Halte Perumahan Barat (Rute 2)", "short": "H. Residen", "tag": "H", "category": "bus", "categories": ["bus"], "district": "RESIDENTIAL", "pos": Vector3(-190.0, 0.0, -56.0), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) di komplek perumahan.", "rp_hint": "Rute 2 • Halte 2/8"},
	{"id": "halte_bukit_mewah", "name": "Halte Villa Kemang (Rute 2)", "short": "H. Villa", "tag": "H", "category": "bus", "categories": ["bus"], "district": "RESIDENTIAL SELATAN", "pos": Vector3(-240.0, 0.0, 34.0), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) dekat Villa Kemang.", "rp_hint": "Rute 2 • Halte 3/8"},
	{"id": "halte_industri", "name": "Halte Kawasan Industri (Rute 2)", "short": "H. Industri", "tag": "H", "category": "bus", "categories": ["bus"], "district": "INDUSTRIAL", "pos": Vector3(172.0, 0.0, -8.5), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) dekat Bengkel Industri.", "rp_hint": "Rute 2 • Halte 4/8"},
	{"id": "halte_dealer", "name": "Halte Dealer Kendaraan (Rute 2)", "short": "H. Dealer", "tag": "H", "category": "bus", "categories": ["bus"], "district": "INDUSTRIAL UTARA", "pos": Vector3(204.0, 0.0, -32.0), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) dekat Dealer Nusantara.", "rp_hint": "Rute 2 • Halte 5/8"},
	{"id": "halte_pelabuhan", "name": "Halte Pelabuhan Timur (Rute 2)", "short": "H. Pelabuhan", "tag": "H", "category": "bus", "categories": ["bus"], "district": "INDUSTRIAL TIMUR", "pos": Vector3(235.0, 0.0, -8.5), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) di Pelabuhan Kontainer.", "rp_hint": "Rute 2 • Halte 6/8"},
	{"id": "halte_polres", "name": "Halte Polres (Rute 2)", "short": "H. Polres", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DOWNTOWN BARAT", "pos": Vector3(-13.5, 0.0, 12.0), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) di depan Polres.", "rp_hint": "Rute 2 • Halte 7/8"},
	{"id": "halte_pesisir_timur", "name": "Halte Pesisir Timur (Rute 2)", "short": "H. Pesisir E", "tag": "H", "category": "bus", "categories": ["bus"], "district": "COASTAL TIMUR", "pos": Vector3(82.0, 0.0, 135.5), "col": Color(0.22, 0.76, 1.0), "desc": "Pemberhentian Bus Rute 2 (30 detik) di sisi timur pantai.", "rp_hint": "Rute 2 • Halte 8/8"},
	# --- Halte Rute 3 (Terminal 3 • 10 Halte) ---
	{"id": "halte_ring_utara", "name": "Halte Ring Road Utara (Rute 3)", "short": "H. Ring Utara", "tag": "H", "category": "bus", "categories": ["bus"], "district": "UTARA", "pos": Vector3(13.5, 0.0, -662.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di dekat persimpangan Ring Road.", "rp_hint": "Rute 3 • Halte 1/10"},
	{"id": "halte_gunung_bawah", "name": "Halte Kaki Gunung (Rute 3)", "short": "H. Gunung", "tag": "H", "category": "bus", "categories": ["bus"], "district": "PEGUNUNGAN NUSANTARA", "pos": Vector3(13.5, 0.0, -1386.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di gerbang Pegunungan.", "rp_hint": "Rute 3 • Halte 2/10"},
	{"id": "halte_gardu_pandang", "name": "Halte Gardu Pandang (Rute 3)", "short": "H. Pandang", "tag": "H", "category": "bus", "categories": ["bus"], "district": "PEGUNUNGAN NUSANTARA", "pos": Vector3(-13.5, 0.0, -1556.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) dekat Gardu Pandang.", "rp_hint": "Rute 3 • Halte 3/10"},
	{"id": "halte_rimba_barat", "name": "Halte Desa Rimba (Rute 3)", "short": "H. Rimba", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DESA RIMBA • HUTAN", "pos": Vector3(-2786.0, 0.0, -36.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di pusat Desa Rimba.", "rp_hint": "Rute 3 • Halte 4/10"},
	{"id": "halte_spbu_rimba", "name": "Halte SPBU Rimba (Rute 3)", "short": "H. SPBU Rimba", "tag": "H", "category": "bus", "categories": ["bus"], "district": "DESA RIMBA • HUTAN", "pos": Vector3(-2814.0, 0.0, 46.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) dekat SPBU Desa Rimba.", "rp_hint": "Rute 3 • Halte 5/10"},
	{"id": "halte_simpang_barat", "name": "Halte Simpang Hutan (Rute 3)", "short": "H. Simpang W", "tag": "H", "category": "bus", "categories": ["bus"], "district": "JALUR HUTAN BARAT", "pos": Vector3(-1098.0, 0.0, -34.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di tol Barat.", "rp_hint": "Rute 3 • Halte 6/10"},
	{"id": "halte_logistik_timur", "name": "Halte Tol Timur (Rute 3)", "short": "H. Tol Timur", "tag": "H", "category": "bus", "categories": ["bus"], "district": "JALUR GURUN TIMUR", "pos": Vector3(1098.0, 0.0, -34.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di tol Timur.", "rp_hint": "Rute 3 • Halte 7/10"},
	{"id": "halte_oasis_gurun", "name": "Halte Kota Oasis (Rute 3)", "short": "H. Oasis", "tag": "H", "category": "bus", "categories": ["bus"], "district": "KOTA OASIS • GURUN", "pos": Vector3(2786.0, 0.0, -36.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di pusat Kota Oasis.", "rp_hint": "Rute 3 • Halte 8/10"},
	{"id": "halte_rs_oasis", "name": "Halte RS Oasis (Rute 3)", "short": "H. RS Oasis", "tag": "H", "category": "bus", "categories": ["bus"], "district": "KOTA OASIS • GURUN", "pos": Vector3(2786.0, 0.0, -62.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) dekat RS Kota Oasis.", "rp_hint": "Rute 3 • Halte 9/10"},
	{"id": "halte_desa", "name": "Halte Desa Pedesaan (Rute 3)", "short": "H. Desa", "tag": "H", "category": "bus", "categories": ["bus"], "district": "COUNTRYSIDE", "pos": Vector3(-14.0, 0.0, -206.0), "col": Color(0.98, 0.44, 0.24), "desc": "Pemberhentian Bus Rute 3 (30 detik) di Desa Pedesaan.", "rp_hint": "Rute 3 • Halte 10/10"},
]

static func poi_matches_filter(poi: Dictionary, filter_key: String) -> bool:
	if filter_key == "all":
		return true
	var cats: Variant = poi.get("categories", [])
	if cats is Array and (cats as Array).has(filter_key):
		return true
	return str(poi.get("category", "")) == filter_key

static func find_poi(poi_id: String) -> Dictionary:
	for p: Dictionary in POIS:
		if str(p["id"]) == poi_id:
			return p
	return {}

static func find_bus_route(route_id: String) -> Dictionary:
	for r: Dictionary in BUS_ROUTES:
		if str(r["id"]) == route_id:
			return r
	return {}

static func get_route_for_bay(bay_num: int) -> Dictionary:
	for r: Dictionary in BUS_ROUTES:
		if int(r["bay"]) == bay_num:
			return r
	return {}

static func get_all_bus_stops() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in BUS_ROUTES:
		var col: Color = r["color"] as Color
		var rname := str(r["short_name"])
		var stops: Array = r["stops"] as Array
		for s: Variant in stops:
			var sd := s as Dictionary
			out.append({
				"id": str(sd["id"]),
				"label": str(sd["label"]),
				"pos": sd["pos"] as Vector3,
				"color": col,
				"route_id": str(r["id"]),
				"route_short": rname,
			})
	return out

static func find_sweeper_route(route_id: String) -> Dictionary:
	for r: Dictionary in SWEEPER_ROUTES:
		if str(r["id"]) == route_id:
			return r
	return {}

static func get_sweeper_route_for_bay(bay_num: int) -> Dictionary:
	for r: Dictionary in SWEEPER_ROUTES:
		if int(r["bay"]) == bay_num:
			return r
	return {}
