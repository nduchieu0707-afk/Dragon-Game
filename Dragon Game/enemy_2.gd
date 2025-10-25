extends Node2D

@onready var ray_cast = $RayCast2D
@onready var timer = $Timer
@export var ammo : PackedScene  # DÙNG @export THAY VÌ @onready
var knockback = Vector2.ZERO
var health := 50

var player

var attack_power: int = 5

func _ready():
	add_to_group("enemies")  # QUAN TRỌNG
	player = get_parent().find_child("Player")
	$HitEnemy.add_to_group("enemy_attack")
	# Kiểm tra nếu enemy này đã chết trước đó
	if name in Global.defeated_enemies:
		queue_free()  # Xóa enemy
	
func _physics_process(delta):
	_aim()
	_check_player_collision()
	
func _aim():
	ray_cast.target_position = to_local(player.position)
	
func _check_player_collision():
	if ray_cast.get_collider() == player and timer.is_stopped():
		timer.start()
	elif ray_cast.get_collider() != player and not timer.is_stopped():
		timer.stop()

func _on_timer_timeout():
	_shoot()

func _shoot():
	var bullet_2 = ammo.instantiate()
	bullet_2.position = position
	bullet_2.direction = (ray_cast.target_position).normalized()
	get_tree().current_scene.add_child(bullet_2)


# CHỈ CẦN THÊM 3 HÀM NÀY
func take_damage(damage: int):
	health -= damage
	if health <= 0:
		#queue_free()
		die()  # 🚨 SỬA THÀNH die() thay vì queue_free()

func apply_knockback(direction: Vector2, strength: float):
	knockback = direction * strength

func _on_hitbox_area_entered(area):
	if area.is_in_group("player_attack"):
		print("Enemy hit by player attack!")
		var player = area.get_parent().get_parent()  # Lấy player từ hierarchy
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
