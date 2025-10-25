extends Area2D
var speed := 400.0
var direction := Vector2.RIGHT
var knockback_strength: float = 200

func _ready(): 
	$Timer.start(2.0)

func set_target():
	var enemies = get_tree().get_nodes_in_group("enemies")
	if enemies.size() > 0:
		var closest = enemies[0]
		direction = (closest.global_position - global_position).normalized()

func _physics_process(delta): 
	position += direction * speed * delta

func _on_area_entered(area):
	print("Bullet hit: ", area.name)
	if area.is_in_group("enemies"):
		var enemy = area.get_parent()
		# Đẩy lùi enemy
		var knockback_direction = (enemy.global_position - global_position).normalized()
		enemy.knockback = knockback_direction * knockback_strength
		print("Knockback applied!")
		queue_free()

func _on_timer_timeout():
	queue_free()
