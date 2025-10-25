extends Node2D

@onready var ray_cast = $RayCast2D
@onready var timer = $Timer
@export var ammo : PackedScene
var knockback = Vector2.ZERO
var health := 50

var player
var base_shoot_angle = 45.0  # Góc bắn cơ bản

var attack_power: int = 5

func _ready():
	add_to_group("enemies")
	player = get_parent().find_child("Player")
	$HitEnemy.add_to_group("enemy_attack")
	if name in Global.defeated_enemies:
		queue_free()
	
func _physics_process(delta):
	_aim()
	_check_player_collision()
	
func _aim():
	if player:
		ray_cast.target_position = to_local(player.position)
	
func _check_player_collision():
	if ray_cast.is_colliding() and ray_cast.get_collider() == player and timer.is_stopped():
		timer.start()
	elif (not ray_cast.is_colliding() or ray_cast.get_collider() != player) and not timer.is_stopped():
		timer.stop()

func _on_timer_timeout():
	_shoot()

func _shoot():
	if player:
		var bullet = ammo.instantiate()
		bullet.position = position
		
		# 🆚 TÍNH GÓC BẮN TỰ ĐỘNG THEO ĐỘ CAO CỦA PLAYER
		var dynamic_angle = calculate_dynamic_angle(global_position, player.global_position)
		var launch_velocity = calculate_arc_velocity(global_position, player.global_position, dynamic_angle)
		
		print("Bắn tên! Góc: ", dynamic_angle, " Vận tốc: ", launch_velocity)
		
		bullet.direction = launch_velocity.normalized()
		bullet.launch_velocity = launch_velocity
		bullet.use_gravity = true
		
		get_tree().current_scene.add_child(bullet)

# 🆚 HÀM MỚI: Tính góc bắn động theo vị trí player
func calculate_dynamic_angle(start_pos: Vector2, target_pos: Vector2) -> float:
	var horizontal_distance = abs(target_pos.x - start_pos.x)
	var vertical_distance = start_pos.y - target_pos.y  # Dương = player ở trên
	
	# 🆚 ĐIỀU CHỈNH GÓC THEO ĐỘ CAO
	var base_angle = 45.0
	
	if vertical_distance > 50:  # Player ở TRÊN cao
		# Player càng cao -> góc bắn càng dốc
		var height_ratio = vertical_distance / max(horizontal_distance, 1.0)
		return clamp(base_angle + height_ratio * 20, 45, 80)  # Góc từ 45-80 độ
	elif vertical_distance < -50:  # Player ở DƯỚI thấp
		# Player càng thấp -> góc bắn càng thoải
		var height_ratio = abs(vertical_distance) / max(horizontal_distance, 1.0)
		return clamp(base_angle - height_ratio * 20, 20, 45)  # Góc từ 20-45 độ
	else:  # Player ngang tầm
		return base_angle  # Góc 45 độ

# 🆚 HÀM TÍNH VẬN TỐC ĐƠN GIẢN VÀ ỔN ĐỊNH
func calculate_arc_velocity(start_pos: Vector2, target_pos: Vector2, angle_degrees: float) -> Vector2:
	var angle_rad = deg_to_rad(angle_degrees)
	var base_speed = 600.0  # Tăng tốc độ để bắn cao hơn
	
	var x_direction = 1.0 if target_pos.x > start_pos.x else -1.0
	
	# 🆚 ĐIỀU CHỈNH TỐC ĐỘ THEO GÓC - góc càng cao tốc độ càng mạnh
	var speed_multiplier = 1.0 + (angle_degrees - 45.0) * 0.002
	var adjusted_speed = base_speed * speed_multiplier
	
	var velocity_vector = Vector2(
		adjusted_speed * cos(angle_rad) * x_direction,
		-adjusted_speed * sin(angle_rad)  # Âm = bắn lên
	)
	
	return velocity_vector

# CÁC HÀM KHÁC GIỮ NGUYÊN
func take_damage(damage: int):
	health -= damage
	if health <= 0:
		die()

func apply_knockback(direction: Vector2, strength: float):
	knockback = direction * strength

func _on_hitbox_area_entered(area):
	if area.is_in_group("player_attack"):
		print("Enemy hit by player attack!")
		var player = area.get_parent().get_parent()
		var knockback_dir = (global_position - player.global_position).normalized()
		take_damage(player.attack_power)
		apply_knockback(knockback_dir, player.knockback_strength)

func _on_enemy_hit_area_entered(area: Area2D) -> void:
	if area.is_in_group("player") and area.get_parent().has_method("take_damage"):
		var player = area.get_parent()
		player.take_damage(attack_power)
		print("Enemy gây damage cho player!")

func die():
	Global.defeated_enemies.append(name)
	queue_free()
