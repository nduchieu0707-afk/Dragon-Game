extends Area2D

func _on_body_entered(_body):
	Global.from_level = get_parent().name
	call_deferred("change_scene")

func change_scene():
	get_tree().change_scene_to_file("res://map_222.tscn")  # Đổi thành map muốn đến
