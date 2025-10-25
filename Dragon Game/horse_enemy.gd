extends CharacterBody2D

@export var speed = 100
@export var health = 50
@export var gravity = 980
@export var attack_delay = 1.0  # Thời gian chờ trước khi lao vào
@export var dash_speed = 300    # Tốc độ dash nhanh

var player_chase = false
var player = null
var attack_timer = 0.0
var is_attacking = false
var knockback = Vector2.ZERO

var attack_power: int = 5

# 🆕 THÊM SPRITE CHO FLIP
@onready var sprite = $Sprite2D  # Thay bằng tên sprite thực tế

func _ready():
	add_to_group("enemies")
	$HitEnemy.add_to_group("enemy_attack")
	# Kiểm tra nếu enemy này đã chết trước đó
	if name in Global.defeated_enemies:
		queue_free()  # Xóa enemy

func _physics_process(delta):
	# Giảm dần knockback
	knockback = knockback.move_toward(Vector2.ZERO, 500 * delta)
	# Áp dụng gravity
	if not is_on_floor():
		velocity.y += gravity * delta
	
	var players = get_tree().get_nodes_in_group("player")
	
	if player_chase and player != null:
		# Đếm thời gian chờ
		attack_timer += delta
		
		# 🆕 FLIP SPRITE THEO HƯỚNG PLAYER
		update_sprite_flip()
		
		if attack_timer >= attack_delay and not is_attacking:
			# DASH NHANH vào player sau khi chờ
			is_attacking = true
			var direction = (player.position - position).normalized()
			velocity.x = direction.x * dash_speed  # Dùng dash_speed thay vì speed
			
			# Reset timer cho lần sau
			attack_timer = 0.0
	else:
		# Reset khi không đuổi player
		attack_timer = 0.0
		is_attacking = false
		velocity.x = 0
	
	move_and_slide()

# 🆕 HÀM FLIP SPRITE
func update_sprite_flip():
	if player != null:
		var direction = player.position - position
		sprite.flip_h = (direction.x > 0)

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = body
		player_chase = true
		print("Enemy detected player, waiting to dash...")

func _on_area_2d_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		player = null
		player_chase = false
		is_attacking = false
		print("Enemy lost player")

func take_damage(damage: int):
	health -= damage
	if health <= 0:
		#queue_free()
		die()

func apply_knockback(direction: Vector2, strength: float):
	knockback = direction * strength

func _on_hit_box_area_entered(area):
	if area.is_in_group("player_attack"):
		print("Enemy hit by player attack!")
		var player = area.get_parent().get_parent()  # Lấy player từ hierarchy
		var knockback_dir = (global_position - player.global_position).normalized()
		take_damage(player.attack_power)
		apply_knockback(knockback_dir, player.knockback_strength)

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
