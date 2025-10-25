extends CharacterBody2D

var speed = 100
var health := 50
var player_chase = false
var player = null
var knockback = Vector2.ZERO

# THÊM BIẾN combat cho enemy
var attack_power: int = 5
var knockback_strength: float = 200.0

# 🆕 THÊM SPRITE CHO FLIP
@onready var sprite = $Sprite2D  # Thay bằng tên sprite thực tế

func _ready():
	add_to_group("enemies")
	$HitBox.add_to_group("enemies")
	$HitEnemy.add_to_group("enemy_attack")
	# Kiểm tra nếu enemy này đã chết trước đó
	if name in Global.defeated_enemies:
		queue_free()  # Xóa enemy

func _physics_process(delta):
	# Giảm dần knockback
	knockback = knockback.move_toward(Vector2.ZERO, 500 * delta)
	
	# Di chuyển
	if player_chase and player != null:
		velocity = (player.position - position).normalized() * speed + knockback
		# 🆕 FLIP SPRITE THEO HƯỚNG PLAYER
		update_sprite_flip()
	else:
		velocity = knockback
	
	move_and_slide()

# 🆕 HÀM FLIP SPRITE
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
	if health <= 0:
		#queue_free()
		die()  # 🚨 SỬA THÀNH die() thay vì queue_free()

func apply_knockback(direction: Vector2, strength: float):
	knockback = direction * strength

# KHI PLAYER TẤN CÔNG ENEMY (Area2D của player chạm HitBox của enemy)
func _on_hit_box_area_entered(area: Area2D) -> void:
	if area.is_in_group("player_attack"):
		print("Enemy hit by player attack!")
		var player = area.get_parent().get_parent()
		take_damage(player.attack_power)

# KHI ENEMY CHẠM PLAYER (HitEnemy của enemy chạm Area2D của player)
func _on_hit_enemy_area_entered(area: Area2D) -> void:
	# 🆚 THÊM KIỂM TRA - CHỈ XỬ LÝ KHI CHẠM PLAYER, KHÔNG PHẢI ENEMY KHÁC
	if area.is_in_group("player") and area.get_parent().has_method("take_damage"):
		var player = area.get_parent()
		# 🆚 THÊM KIỂM TRA - ĐẢM BẢO ĐÚNG LÀ PLAYER
		if player.is_in_group("player"):
			player.take_damage(attack_power)
			print("Enemy gây damage cho player!")

func die():
	# Đánh dấu enemy đã chết
	Global.defeated_enemies.append(name)
	queue_free()
