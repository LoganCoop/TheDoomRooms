extends CharacterBody3D

@onready var animated_sprite_3d = $AnimatedSprite3D

@export var move_speed = 2.0
@export var attack_range = 2.0
@export var attack_cooldown = 1.5  # Increased to prevent double hits
@export var max_health = 100
@export var headshot_damage = 999  # Instant kill
@export var body_damage = 25  # Regular gun takes 4 shots to kill

@onready var player : CharacterBody3D = get_tree().get_first_node_in_group("Player")
var current_health : int
var dead = false
var last_attack_time = 0.0

signal enemy_died
signal enemy_damaged(damage_amount: int, hit_type: String)

func _ready():
	current_health = max_health

func _physics_process(_delta):
	if dead:
		return
	if player == null:
		return
		
	var dir = player.global_position - global_position
	dir.y = 0.0
	dir = dir.normalized()
	
	velocity = dir * move_speed
	move_and_slide()
	attempt_to_kill_player()
	
func attempt_to_kill_player():
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if current_time - last_attack_time < attack_cooldown:
		return
	
	var dist_to_player = global_position.distance_to(player.global_position)
	if dist_to_player > attack_range:
		return

	# Check if there's a clear line of sight to the player
	var eye_line = Vector3.UP * 1.5
	var query = PhysicsRayQueryParameters3D.create(global_position + eye_line, player.global_position + eye_line, 1)  # Check walls only
	var result = get_world_3d().direct_space_state.intersect_ray(query)
	
	# If no obstacle between enemy and player, attack
	if result.is_empty() or result.collider == player:
		last_attack_time = current_time
		attack_player()

func attack_player():
	"""Attack the player with health and sanity damage"""
	print("Enemy ", name, " attacking player!")
	
	# Check if player is already dead
	if player.has_method("is_alive") and not player.is_alive():
		return
	
	# Deal exactly 25 health damage
	if player.has_method("take_damage"):
		player.take_damage(25)
		print("Enemy dealt exactly 25 health damage")
	
	# Deal exactly 10 sanity damage  
	if player.has_method("lose_sanity"):
		player.lose_sanity(10)
		print("Enemy dealt exactly 10 sanity damage")

func take_damage(damage: int, hit_type: String = "body"):
	if dead:
		return
	
	current_health -= damage
	enemy_damaged.emit(damage, hit_type)
	
	# Visual feedback for different hit types
	if hit_type == "headshot":
		print("HEADSHOT! Enemy took ", damage, " damage")
		flash_hit_effect(Color.YELLOW)  # Yellow flash for headshots
	else:
		print("Body shot! Enemy took ", damage, " damage. Health: ", current_health, "/", max_health)
		flash_hit_effect(Color.RED)  # Red flash for body shots
	
	# Check if enemy should die
	if current_health <= 0:
		kill_enemy()

# Legacy function for compatibility - maintains old behavior for shooting
func kill():
	take_damage(999, "legacy")

# New kill function that handles death animation
func kill_enemy():
	if dead:
		return  # Prevent multiple kills
	
	dead = true
	$AudioStreamPlayer3D.play()
	animated_sprite_3d.play("death")
	# Use call_deferred to avoid physics query conflicts
	call_deferred("disable_collision")
	
	# Emit signal so spawner knows this enemy died
	enemy_died.emit()
	
	# Wait for death animation to finish, then remove the enemy
	await animated_sprite_3d.animation_finished
	queue_free()

func disable_collision():
	"""Safely disable collision shape when not in physics query"""
	if $CollisionShape3D:
		$CollisionShape3D.disabled = true

# Flash effect when enemy takes damage
func flash_hit_effect(flash_color: Color):
	if dead:
		return
	
	# Store original modulate color
	var original_color = animated_sprite_3d.modulate
	
	# Flash the enemy with the hit color
	animated_sprite_3d.modulate = flash_color
	
	# Create a tween to fade back to normal
	var tween = create_tween()
	tween.tween_property(animated_sprite_3d, "modulate", original_color, 0.15)
	tween.set_ease(Tween.EASE_OUT)
