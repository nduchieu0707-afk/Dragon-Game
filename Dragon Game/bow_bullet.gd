extends Area2D

var direction : Vector2 = Vector2.RIGHT
var speed: float = 300
var launch_velocity: Vector2 = Vector2.ZERO
var use_gravity: bool = false  # ĐỔI TÊN THÀNH use_gravity
var gravity_strength: float = 500.0
var velocity: Vector2 = Vector2.ZERO

var attack_power: int = 5

func _ready():
	if launch_velocity != Vector2.ZERO:
		velocity = launch_velocity

func _physics_process(delta):
	if use_gravity:  # SỬA THÀNH use_gravity
		# Áp dụng trọng lực
		velocity.y += gravity_strength * delta
		position += velocity * delta
		
		# Xoay bullet theo hướng di chuyển (tùy chọn)
		rotation = velocity.angle()
	else:
		# Di chuyển thẳng bình thường
		position += direction * speed * delta

func _on_visible_on_screen_notifier_2d_screen_exited():
	queue_free()

func _on_body_entered(body):
	if body.is_in_group("player") or body.is_in_group("walls"):
		queue_free()
		
	# Kiểm tra nếu chạm vào player
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage(attack_power)
		body.start_hit_animation()
		print("Bullet gây damage cho player!")
		queue_free()  # BIẾN MẤT
	
	# Nếu chạm vào tường hoặc vật thể khác
	else:
		queue_free()  # BIẾN MẤT
