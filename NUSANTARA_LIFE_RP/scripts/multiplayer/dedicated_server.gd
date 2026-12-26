extends Node

## Scene Dedicated Server untuk dijalankan pada Cloud VPS atau perangkat Host Android.

func _ready() -> void:
	var res := NetworkManager.host_server(NetworkManager.DEFAULT_PORT)
	if res["ok"]:
		print("[NUSANTARA SERVER] Berjalan di port %d" % NetworkManager.DEFAULT_PORT)
	else:
		print("[NUSANTARA SERVER] Gagal: %s" % res["error"])
