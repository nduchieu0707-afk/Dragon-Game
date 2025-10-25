extends CharacterBody2D

var speed = 100
var health := 50
var player_chase = false
var player = null
var knockback = Vector2.ZERO
var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

var attack_power: int = 5

@onready var sprite = $Sprite2D

func _ready():
	add_to_group("enemies")
	$HitBox.add_to_group("enemies")
	$HitEnemy.add_to_group("enemy_attack")
	# Kiểm tra nếu enemy này đã chết trước đó
	if name in Global.defeated_enemies:
		queue_free()  # Xóa enemy

func _physics_process(delta):
	# Áp dụng gravity
	if not is_on_floor():
		velocity.y += gravity * delta
	
	# Giảm dần knockback
	knockback = knockback.move_toward(Vector2.ZERO, 500 * delta)
	
	# Di chuyển theo player (chỉ trục X)
	if player_chase and player != null:
		var direction_x = sign(player.position.x - position.x)
		velocity.x = direction_x * speed + knockback.x
		
		# 🆕 FLIP ĐƠN GIẢN THEO VỊ TRÍ PLAYER
		update_sprite_flip()
	else:
		velocity.x = knockback.x
	
	# Giữ knockback cho trục Y
	velocity.y += knockback.y
	
	move_and_slide()

# 🆕 HÀM FLIP ĐƠN GIẢN
func update_sprite_flip():
	if player != null:
		var direction = player.position - position
		sprite.flip_h = (direction.x > 0)

func _on_detection_area_body_entered(body):
	if body.is_in_group("player"):
		player = body
		player_chase = true

func _on_detection_area_body_exited(body):
	if body.is_in_group("player"):
		player = null
		player_chase = false

func take_damage(damage: int):
	health -= damage
	print("Enemy nhận ", damage, " damage. Health còn: ", health)
	if health <= 0:
		#queue_free()
		die()  # 🚨 SỬA THÀNH die() thay vì queue_free()

func apply_knockback(direction: Vector2, strength: float):
	knockback = direction * strength

func _on_hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_attack"):
		print("Enemy hit by player attack!")
		var player = area.get_parent().get_parent()
		var knockback_dir = (global_position - player.global_position).normalized()
		take_damage(player.attack_power)
		apply_knockback(knockback_dir, player.knockback_strength)

func _on_hit_enemy_area_entered(area: Area2D) -> void:
	if area.is_in_group("player") and area.get_parent().has_method("take_damage"):
		var player = area.get_parent()
		player.take_damage(attack_power)
		player.start_hit_animation()
		print("Enemy gây damage cho player!")

func die():
	# Đánh dấu enemy đã chết
	Global.defeated_enemies.append(name)
	queue_free()
