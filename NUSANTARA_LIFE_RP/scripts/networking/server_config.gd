class_name ServerConfig
extends RefCounted

## Daftar node server regional Nusantara Life RP.
## Status koneksi real-time dan sinkronisasi pemain akan diaktifkan pada Phase 6 (Multiplayer).

static func get_server_list() -> Array[Dictionary]:
	return [
		{
			"id": "id_jkt_01",
			"name": "ID-JKT-01 • Nusantara Alpha",
			"region": "Jakarta (Asia Tenggara)",
			"mode": "Roleplay Ekonomi Penuh",
			"capacity": 200,
			"online_players": 0,
			"status": "PHASE 6 PENDING",
			"host": "ws-jkt-01.nusantaralife.example",
			"port": 7777,
			"is_ready": false,
		},
		{
			"id": "id_sby_02",
			"name": "ID-SBY-02 • Garuda Harbour",
			"region": "Surabaya (Indonesia Timur)",
			"mode": "Roleplay Industri & Logistik",
			"capacity": 150,
			"online_players": 0,
			"status": "PHASE 6 PENDING",
			"host": "ws-sby-02.nusantaralife.example",
			"port": 7778,
			"is_ready": false,
		},
		{
			"id": "id_dps_03",
			"name": "ID-DPS-03 • Bali Coastal RP",
			"region": "Denpasar (Pariwisata & Pantai)",
			"mode": "Roleplay Santai & Bisnis",
			"capacity": 120,
			"online_players": 0,
			"status": "PHASE 6 PENDING",
			"host": "ws-dps-03.nusantaralife.example",
			"port": 7779,
			"is_ready": false,
		},
		{
			"id": "dev_local",
			"name": "LAN-DEV • Uji Coba Lokal Android",
			"region": "Jaringan Wi-Fi / Hotspot Lokal",
			"mode": "Testing Multiplayer Lokal",
			"capacity": 32,
			"online_players": 0,
			"status": "LOCAL TARGET",
			"host": "127.0.0.1",
			"port": 7777,
			"is_ready": false,
		},
	]

static func get_default_server() -> Dictionary:
	return get_server_list()[0]

static func get_server_by_id(server_id: String) -> Dictionary:
	for srv in get_server_list():
		if srv["id"] == server_id:
			return srv
	return get_default_server()
