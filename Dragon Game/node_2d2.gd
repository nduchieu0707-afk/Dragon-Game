extends Node2D

func _ready():
	# Reset camera limits để fit map mới
	$Player/Camera2D.limit_left = 0
	$Player/Camera2D.limit_top = -333
	$Player/Camera2D.limit_right = 1742  # Chiều rộng map mới
	$Player/Camera2D.limit_bottom = 450 # Chiều cao map mới
	
	if Global.from_level != null:
		var node_name = Global.from_level + "Pos"
		if has_node(node_name):
			$Player.position = get_node(node_name).position

func _on_win_body_entered(body: Node2D) -> void:
	print("entered")
	call_deferred("change_scene")
	
func change_scene():
	get_tree().change_scene_to_file("res://control.tscn")
