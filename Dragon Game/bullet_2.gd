extends Area2D

var direction : Vector2 = Vector2.RIGHT
var speed: float = 300
var attack_power: int = 5

func _physics_process(delta):
	position += direction * speed * delta

func _on_body_entered(body):
	# Kiểm tra nếu chạm vào player
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(attack_power)
		body.start_hit_animation()
		print("Bullet gây damage cho player!")
		queue_free()  # BIẾN MẤT
	
	# Nếu chạm vào tường hoặc vật thể khác
	else:
		queue_free()  # BIẾN MẤT

func _on_visible_on_screen_enabler_2d_screen_exited():
	queue_free()  # BIẾN MẤT
