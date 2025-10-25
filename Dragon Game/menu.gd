extends Control

func _ready():
	print("🎮 MENU START - Nhấn PHÍM TẤN CÔNG để chơi")
	# 🎯 DÒNG QUAN TRỌNG DUY NHẤT - XÓA DANH SÁCH ENEMY ĐÃ CHẾT
	Global.defeated_enemies.clear()

func _process(_delta: float) -> void:
	# 🆕 DÙNG INPUT "attack" THAY VÌ "begin"
	if Input.is_action_just_pressed("begin"):
		print("🚀 Đang chuyển sang màn hình chơi...")
		get_tree().change_scene_to_file("res://node_2d.tscn")

func _draw():
	# 🆕 CẬP NHẬT TEXT
	draw_string(ThemeDB.fallback_font, Vector2(50, 100), "NHẤN PHÍM TẤN CÔNG ĐỂ BẮT ĐẦU", HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
