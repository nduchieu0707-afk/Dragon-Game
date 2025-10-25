extends CharacterBody2D

const SPEED = 300.0
const JUMP_VELOCITY = -400.0
const FLY_SPEED = 250.0

var skill_cooldowns := [0.0, 0.0, 0.0, 0.0]
var skill_times := [1.0, 1.0, 1.0, 1.0]

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")
var is_flying = false
var is_preparing_fly = false
var is_landing = false
var is_attacking = false
var space_press_count = 0
var space_press_timer = 0.0
var double_tap_threshold = 0.3

# Biến Sprite và Animation
@onready var animation_tree = $AnimationTree
@onready var sprite = $Sprite2D           # Sprite cho ground animations (Idle/Walk)
@onready var ready_fly_sprite = $Sprite2D2 # Sprite cho chuẩn bị bay
@onready var flying_sprite = $Sprite2D3    # Sprite cho flying
@onready var landing_sprite = $Sprite2D4   # Sprite cho landing
@onready var attack_fly_sprite = $Sprite2D5 # Sprite cho Attack_Fly
@onready var attack_ground = $Sprite2D6 # Sprite cho Attack ground
@onready var attack_ground_2 = $Sprite2D7 # Sprite cho Attack ground
@onready var animation_player = $AnimationPlayer
@onready var player_hit_area = $Marker2D2/PlayerHit  # THÊM MỚI
@onready var hit_collision_shape = $Marker2D2/PlayerHit/CollisionShape2D  # THÊM MỚI
@onready var enemy_hit_area = $Marker2D/EnemyHit # Area2D để nhận damage từ enemy

# 🆚 THÊM DÒNG NÀY
@onready var health_bar = $UI/HealthLabel

# Biến combat
var attack_power: int = 10  # Sát thương
var knockback_strength: float = 300.0  # Lực đẩy lùi

# Thêm các biến mới
var health: int = 300
var is_hit: bool = false
var hit_timer: float = 0.0
const HIT_DURATION: float = 0.5

func _ready():
	add_to_group("player")
	print("Player đã được thêm vào group!")
	animation_tree.active = true
	
	# 🆚 THAY DÒNG NÀY
	if health_bar:
		health_bar.value = health  # Set giá trị ban đầu
	
	# Chỉ hiện ground sprite ban đầu
	sprite.visible = true
	ready_fly_sprite.visible = false
	flying_sprite.visible = false
	landing_sprite.visible = false
	attack_fly_sprite.visible = false
	
	# THÊM DÒNG NÀY: Ẩn hit area ban đầu
	player_hit_area.monitoring = false
	
	# THÊM: Kích hoạt enemy hit area
	enemy_hit_area.monitoring = true
	
	enemy_hit_area.add_to_group("player")  # QUAN TRỌNG: thêm vào group "player"
	

func _physics_process(delta):
	# Xử lý hit timer
	if is_hit:
		hit_timer -= delta
		if hit_timer <= 0:
			is_hit = false
			
	for i in 4:
		if skill_cooldowns[i] > 0: skill_cooldowns[i] -= delta
	
	if Input.is_key_pressed(KEY_1) and skill_cooldowns[0] <= 0: create_fireball()
	
	# SỬA: Chỉ chặn movement input khi bị hit, không chặn attack input
	handle_space_input(delta)
	handle_attack_input()
	
	if is_flying:
		fly_movement(delta)
	else:
		normal_movement(delta)
	
	move_and_slide()
	update_animation()

func create_fireball():
	skill_cooldowns[0] = skill_times[0]
	var fb = preload("res://fireball.tscn").instantiate()
	get_parent().add_child(fb)
	fb.global_position = global_position
	fb.set_target()

func handle_space_input(delta):
	if Input.is_action_just_pressed("ui_accept"):
		if space_press_timer > 0:
			# Double tap detected
			if not is_flying and not is_preparing_fly and not is_landing and not is_attacking:
				# Bắt đầu chuẩn bị bay
				start_prepare_fly()
			elif is_flying and not is_landing and not is_attacking:
				# Bắt đầu hạ cánh
				start_landing()
			
			space_press_count = 0
			space_press_timer = 0.0
		else:
			# First tap
			space_press_count = 1
			space_press_timer = double_tap_threshold
	
	if space_press_timer > 0:
		space_press_timer -= delta
		if space_press_timer <= 0:
			space_press_count = 0

func handle_attack_input():
	if is_flying:
		# Bay: Giữ E tấn công, thả E dừng
		is_attacking = Input.is_key_pressed(KEY_E)
		
		# Luôn cập nhật hit area theo trạng thái tấn công
		if is_attacking:
			activate_hit_area()
		else:
			deactivate_hit_area()
		
		# Hiển thị sprite tương ứng
		hide_all_sprites()
		if is_attacking:
			attack_fly_sprite.visible = true
		else:
			flying_sprite.visible = true
		
		animation_tree.get("parameters/playback").travel("Attack_Fly" if is_attacking else "Flying")
	else:
		# Mặt đất: Q cho Attack1, W cho Attack2
		if Input.is_action_just_pressed("attack1") and not is_attacking:
			start_attack("Attack1", attack_ground)  # TRUYỀN SPRITE RIÊNG
		elif Input.is_action_just_pressed("attack2") and not is_attacking:
			start_attack("Attack2", attack_ground_2)  # TRUYỀN SPRITE RIÊNG

# SỬA HÀM - THÊM THAM SỐ SPRITE
func start_attack(attack_name, attack_sprite):
	is_attacking = true
	
	# KÍCH HOẠT HIT AREA KHI BẮT ĐẦU TẤN CÔNG
	activate_hit_area()
	
	# Ẩn sprite hiện tại, hiện sprite tương ứng
	hide_all_sprites()
	attack_sprite.visible = true
	
	# Play attack animation
	animation_tree.get("parameters/playback").travel(attack_name)
	
	# Chờ animation kết thúc
	await get_tree().create_timer(0.5).timeout
	
	# TẮT HIT AREA SAU KHI TẤN CÔNG
	deactivate_hit_area()
	
	# Quay lại ground state
	is_attacking = false
	hide_all_sprites()
	sprite.visible = true
	animation_tree.get("parameters/playback").travel("Idle")

# XÓA HÀM NÀY ĐI
# func start_ground_attack():

func start_prepare_fly():
	is_preparing_fly = true
	
	# Ẩn tất cả sprites, chỉ hiện ready_fly_sprite
	hide_all_sprites()
	ready_fly_sprite.visible = true
	
	# Play prepare fly animation trong AnimationTree
	animation_tree.get("parameters/playback").travel("Fly")
	
	# Chờ animation kết thúc
	await get_tree().create_timer(0.8).timeout
	
	# Chuyển sang flying
	is_preparing_fly = false
	is_flying = true
	
	# Ẩn ready_fly_sprite, hiện flying_sprite
	hide_all_sprites()
	flying_sprite.visible = true
	
	# Chuyển sang flying animation
	animation_tree.get("parameters/playback").travel("Flying")

func start_landing():
	is_flying = false
	is_landing = true
	
	# Kích hoạt hit area khi tấn công
	activate_hit_area()
	
	# Ẩn flying_sprite, hiện landing_sprite
	hide_all_sprites()
	landing_sprite.visible = true
	
	# Play landing animation
	animation_tree.get("parameters/playback").travel("Landing")
	
	# Chờ animation kết thúc
	await get_tree().create_timer(0.8).timeout
	
	# TẮT HIT AREA SAU KHI TẤN CÔNG
	deactivate_hit_area()
	
	# Chuyển về ground state
	is_landing = false
	hide_all_sprites()
	sprite.visible = true
	
	# Quay lại Idle/Walk
	animation_tree.get("parameters/playback").travel("Idle")

func hide_all_sprites():
	sprite.visible = false
	ready_fly_sprite.visible = false
	flying_sprite.visible = false
	landing_sprite.visible = false
	attack_fly_sprite.visible = false
	attack_ground.visible = false  # THÊM DÒNG NÀY
	attack_ground_2.visible = false  # THÊM DÒNG NÀY

func normal_movement(delta):
	if not is_on_floor():
		velocity.y += gravity * delta
		
	if Input.is_action_just_pressed("ui_accept") and is_on_floor() and not is_preparing_fly and not is_landing and not is_attacking:
		velocity.y = JUMP_VELOCITY
		
	var direction = Input.get_axis("ui_left", "ui_right")
	if direction and not is_preparing_fly and not is_landing and not is_attacking:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

func fly_movement(delta):
	var direction : Vector2 = Vector2.ZERO
	direction.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	direction.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	
	# CHO PHÉP DI CHUYỂN NGAY CẢ KHI ĐANG TẤN CÔNG
	velocity = direction * FLY_SPEED

func update_animation():
	var direction = Vector2(Input.get_axis("ui_left", "ui_right"), 0)
	
	# Cập nhật blend_position cho tất cả states
	animation_tree.set("parameters/Idle/blend_position", direction)
	animation_tree.set("parameters/Walk/blend_position", direction)
	animation_tree.set("parameters/Fly/blend_position", direction)
	animation_tree.set("parameters/Flying/blend_position", direction)
	animation_tree.set("parameters/Landing/blend_position", direction)
	animation_tree.set("parameters/Attack1/blend_position", direction)
	animation_tree.set("parameters/Attack2/blend_position", direction)
	animation_tree.set("parameters/Attack_Fly/blend_position", direction)
	animation_tree.set("parameters/Hit/blend_position", direction)  # THÊM DÒNG NÀY
	
	# Flip tất cả sprites theo hướng
	update_sprite_flip(direction.x)
	
	# Chỉ tự động chuyển giữa Idle/Walk khi ở ground state và không tấn công
	if not is_flying and not is_preparing_fly and not is_landing and not is_attacking:
		if direction == Vector2.ZERO:
			animation_tree.get("parameters/playback").travel("Idle")
		else:
			animation_tree.get("parameters/playback").travel("Walk")

# Hàm flip tất cả sprites cùng lúc
func update_sprite_flip(direction_x):
	if direction_x != 0:  # Chỉ flip khi có hướng di chuyển
		if direction_x < 0:
			sprite.flip_h = true
			ready_fly_sprite.flip_h = true
			flying_sprite.flip_h = true
			landing_sprite.flip_h = true
			attack_fly_sprite.flip_h = true
			attack_ground.flip_h = true  # THÊM DÒNG NÀY
			attack_ground_2.flip_h = true  # THÊM DÒNG NÀY
			
			
			# VỊ TRÍ KHI SANG TRÁI
			if is_flying:
				hit_collision_shape.position.x = -770  # Khi bay
			else:
				hit_collision_shape.position.x = -806  # Khi không bay
				hit_collision_shape.position.y = -326  # Giữ Y

		elif direction_x > 0:
			sprite.flip_h = false
			ready_fly_sprite.flip_h = false
			flying_sprite.flip_h = false
			landing_sprite.flip_h = false
			attack_fly_sprite.flip_h = false
			attack_ground.flip_h = false  # THÊM DÒNG NÀY
			attack_ground_2.flip_h = false  # THÊM DÒNG NÀY
			
			# Flip collision shape position (giữ Y, đảo X)
			hit_collision_shape.position.x = -684  # Giá trị dương
			hit_collision_shape.position.y = -326  # Giá trị dương

		# DEBUG: In ra để kiểm tra
		print("Direction: ", direction_x)
		print("PlayerHit global position: ", player_hit_area.global_position)

# PlayerHit
func _on_player_hit_body_entered(body):
	if body.is_in_group("enemies") and is_attacking:
		print("Player hit enemy: ", body.name)
		
		# Gây sát thương
		body.take_damage(attack_power)
		
		# Tính toán knockback
		var knockback_direction = (body.global_position - global_position).normalized()
		body.apply_knockback(knockback_direction, knockback_strength)
		
# HÀM MỚI: Kích hoạt vùng tấn công
func activate_hit_area():
	player_hit_area.monitoring = true
	print("Hit area activated")

# HÀM MỚI: Tắt vùng tấn công
func deactivate_hit_area():
	player_hit_area.monitoring = false
	print("Hit area deactivated")


func _on_enemy_hit_area_entered(area: Area2D) -> void:
	if area.is_in_group("enemy_attack") and not is_hit:
		print("Player bị tấn công bởi enemy!")
		
		# Lấy enemy từ area
		var enemy = area.get_parent()
		
		if enemy and enemy.is_in_group("enemies"):
			# Gây sát thương
			take_damage(enemy.attack_power)
			
			# Kích hoạt trạng thái hit
			start_hit_animation()
		else:
			print("Không tìm thấy enemy từ area")
		
# Hàm nhận sát thương và THÊM CẬP NHẬT LABEL
func take_damage(damage: int):
	health -= damage
	
	# 🆚 THAY DÒNG NÀY
	if health_bar:
		health_bar.value = health  # Cập nhật thanh máu
		
	print("Player nhận ", damage, " sát thương. Health còn: ", health)
	
	if health <= 0:
		die()

# Hàm bắt đầu animation hit
func start_hit_animation():
	is_hit = true
	hit_timer = HIT_DURATION
	
	# Play hit animation
	animation_tree.get("parameters/playback").travel("Hit")
	
	# Nhấp nháy sprite để thể hiện bị damage
	start_hit_flash()

# Hàm nhấp nháy sprite
func start_hit_flash():
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.RED, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	tween.set_loops(3)

# Hàm chết
func die():
	print("Player đã chết!")
	# Ẩn player hoặc reset level
	call_deferred("change_to_menu")
	# Hoặc: get_tree().reload_current_scene()
	
func change_to_menu():
	get_tree().change_scene_to_file("res://control2.tscn")
