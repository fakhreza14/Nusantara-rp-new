extends Node3D

## Pengarah Otomatis: jika scene lama starter_city.tscn dijalankan langsung dari editor,
## langsung alihkan ke dunia terbuka penuh NusantaraWorld (5 Distrik + Minimap + Vitals).

func _ready() -> void:
	get_tree().change_scene_to_file.call_deferred("res://scenes/world/nusantara_world.tscn")
