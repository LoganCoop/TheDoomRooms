extends Node3D

@export var enemy_scene: PackedScene
@export var health_potion_scene: PackedScene
@export var spawn_count: int = 1
@export var health_potion_count: int = 8
@export var min_spawn_distance: float = 5.0
@export var max_spawn_distance: float = 15.0
@export var spawn_height: float = 0.0

# Ground plane boundaries (based on tile room size)
@export var ground_width: float = 6.0
@export var ground_depth: float = 6.0

@onready var player: CharacterBody3D = get_tree().get_first_node_in_group("Player")
@onready var grid_map: GridMap = get_parent().get_node("GridMap")

# Prevent multiple simultaneous spawns
var is_spawning: bool = false

# Cache floor tile positions
var floor_tile_positions: Array[Vector3] = []

signal enemy_spawned(enemy: CharacterBody3D)

func _ready():
	# Load the enemy scene if not set in the editor
	if enemy_scene == null:
		enemy_scene = preload("res://enemy.tscn")
	
	# Load the health potion scene
	if health_potion_scene == null:
		health_potion_scene = preload("res://health_potion.tscn")
	
	# Scan for floor tiles in the GridMap
	scan_floor_tiles()
	
	# Defer health potion spawning to avoid busy parent node error
	print("DEBUG: About to call spawn_health_potions deferred")
	spawn_health_potions.call_deferred()
	
	# Connect to existing enemies' death signals
	connect_to_existing_enemies()

func connect_to_existing_enemies():
	# Find all existing enemies and connect to their death signals
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if enemy.has_signal("enemy_died"):
			enemy.enemy_died.connect(_on_enemy_died)

func spawn_enemy() -> CharacterBody3D:
	if enemy_scene == null:
		print("Error: No enemy scene assigned to spawner!")
		return null
	
	# Prevent multiple simultaneous spawns
	if is_spawning:
		print("Already spawning, skipping...")
		return null
	
	# Check if enemy already exists - only allow one enemy at a time
	var existing_enemies = get_tree().get_nodes_in_group("enemies")
	if existing_enemies.size() > 0:
		print("Enemy already exists, not spawning another. Current enemies: ", existing_enemies.size())
		return null
	
	is_spawning = true
	print("Starting enemy spawn process...")
	
	var spawn_position = get_random_spawn_position()
	
	# Create spawn particles first
	create_spawn_particles(spawn_position)
	
	var new_enemy = enemy_scene.instantiate()
	
	# Add the enemy to the scene
	get_parent().add_child(new_enemy)
	new_enemy.global_position = spawn_position
	
	# Ensure the enemy is properly set up
	if not new_enemy.is_in_group("enemies"):
		new_enemy.add_to_group("enemies")
	
	# IMPORTANT: Set collision layer to 4 so raycast can detect it
	new_enemy.collision_layer = 4
	
	# Debug: Verify enemy setup
	print("Spawned enemy setup:")
	print("  - Name: ", new_enemy.name)
	print("  - Position: ", new_enemy.global_position)
	print("  - Groups: ", new_enemy.get_groups()) 
	print("  - Collision Layer: ", new_enemy.collision_layer)
	print("  - Has take_damage: ", new_enemy.has_method("take_damage"))
	
	# Apply spawn effect
	apply_spawn_effect(new_enemy)
	
	# Connect to the enemy's death signal (check if not already connected)
	if new_enemy.has_signal("enemy_died"):
		if not new_enemy.enemy_died.is_connected(_on_enemy_died):
			new_enemy.enemy_died.connect(_on_enemy_died)
			print("Connected new enemy signal")
		else:
			print("Signal already connected for new enemy")
	
	enemy_spawned.emit(new_enemy)
	print("Enemy spawned at position: ", spawn_position)
	
	is_spawning = false
	return new_enemy

func spawn_multiple_enemies(count: int = -1):
	if count == -1:
		count = spawn_count
	
	for i in count:
		spawn_enemy()

func scan_floor_tiles():
	"""Scan the GridMap for floor tiles and cache their world positions"""
	floor_tile_positions.clear()
	
	if not grid_map:
		print("Error: GridMap not found!")
		return
	
	print("Scanning GridMap for floor tiles...")
	
	# Get all used cells in the GridMap
	var used_cells = grid_map.get_used_cells()
	print("Found ", used_cells.size(), " used cells in GridMap")
	
	for cell_pos in used_cells:
		var item_id = grid_map.get_cell_item(cell_pos)
		
		# Check if this is a floor tile (item ID 2 based on your tileset)
		if item_id == 2:  # Floor tile ID
			# Convert grid position to world position
			var world_pos = grid_map.map_to_local(cell_pos)
			# Add the GridMap's transform
			world_pos = grid_map.to_global(world_pos)
			# Set spawn height
			world_pos.y = spawn_height
			
			floor_tile_positions.append(world_pos)
	
	print("Found ", floor_tile_positions.size(), " floor tiles for spawning")
	if floor_tile_positions.size() > 0:
		print("First few floor positions: ", floor_tile_positions.slice(0, 3))

func get_random_spawn_position() -> Vector3:
	if floor_tile_positions.is_empty():
		print("Error: No floor tiles found for spawning!")
		return Vector3(0, spawn_height, 0)
	
	var attempts = 0
	var max_attempts = 20
	
	while attempts < max_attempts:
		# Pick a random floor tile
		var random_floor_pos = floor_tile_positions[randi() % floor_tile_positions.size()]
		
		print("Attempt ", attempts + 1, ": trying floor tile at ", random_floor_pos)
		
		# Check distance from player
		if player != null:
			var distance_to_player = random_floor_pos.distance_to(player.global_position)
			
			if distance_to_player >= min_spawn_distance and distance_to_player <= max_spawn_distance:
				print("Valid spawn position found at: ", random_floor_pos)
				return random_floor_pos
		else:
			# If no player found, use any floor tile
			return random_floor_pos
		
		attempts += 1
	
	# If no valid position with distance constraints, just use any floor tile
	var fallback_pos = floor_tile_positions[randi() % floor_tile_positions.size()]
	print("Using fallback floor position: ", fallback_pos)
	return fallback_pos

func is_position_valid(pos: Vector3) -> bool:
	# Create a simple physics query to check if the position is clear
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		pos + Vector3.UP * 2, 
		pos + Vector3.DOWN * 0.5,
		1  # Check collision layer 1 (walls/obstacles)
	)
	var result = space_state.intersect_ray(query)
	
	# Position is valid if the ray doesn't hit anything (empty result means no obstacles)
	return result.is_empty()

func _on_enemy_died():
	print("Enemy died! Scheduling new enemy spawn...")
	
	# Check if we're already spawning
	if is_spawning:
		print("Already spawning, ignoring enemy death")
		return
	
	# Wait a short moment before spawning to avoid spawning on top of death animation
	await get_tree().create_timer(1.0).timeout
	
	# Double-check spawn lock after delay
	if not is_spawning:
		spawn_enemy()

func create_spawn_particles(pos: Vector3):
	# Create particle effect
	var particles = GPUParticles3D.new()
	particles.name = "SpawnParticles"
	
	# Load and apply the script
	var particles_script = preload("res://spawn_particles.gd")
	particles.set_script(particles_script)
	
	# Add to scene and position
	get_parent().add_child(particles)
	particles.global_position = pos
	
	print("Spawn particles created at: ", pos)

func apply_spawn_effect(enemy: CharacterBody3D):
	# Create spawn effect node
	var spawn_effect = Node3D.new()
	spawn_effect.name = "SpawnEffect"
	
	# Load and apply the script
	var effect_script = preload("res://spawn_effect.gd")
	spawn_effect.set_script(effect_script)
	
	# Add effect to the scene first
	get_parent().add_child(spawn_effect)
	spawn_effect.global_position = enemy.global_position
	
	# Wait a frame to ensure the effect is ready, then start
	await get_tree().process_frame
	spawn_effect.play_spawn_effect(enemy)
	
	print("Spawn effect applied to enemy")

# Public function to manually trigger enemy spawning (useful for testing)
func force_spawn_enemy():
	spawn_enemy()

func spawn_health_potions():
	"""Spawn health potions scattered around floor tiles"""
	print("DEBUG: spawn_health_potions called")
	print("DEBUG: health_potion_scene = ", health_potion_scene)
	print("DEBUG: health_potion_count = ", health_potion_count)
	print("DEBUG: floor_tile_positions.size() = ", floor_tile_positions.size())
	
	if not health_potion_scene:
		print("ERROR: No health potion scene loaded")
		return
	
	if floor_tile_positions.is_empty():
		print("ERROR: No floor tiles found for health potion spawning")
		return
	
	print("SUCCESS: Starting to spawn ", health_potion_count, " health potions...")
	
	var spawned_count = 0
	var max_attempts = health_potion_count * 3  # Prevent infinite loops
	var attempts = 0
	
	while spawned_count < health_potion_count and attempts < max_attempts:
		attempts += 1
		
		# Pick a random floor tile position
		var random_tile = floor_tile_positions[randi() % floor_tile_positions.size()]
		var spawn_pos = random_tile + Vector3(0, 2.0, 0)  # Lowered slightly
		
		# Check if position is clear (not too close to other objects)
		if is_position_clear_for_potion(spawn_pos):
			# Spawn health potion
			print("DEBUG: Instantiating health potion...")
			var potion = health_potion_scene.instantiate()
			print("DEBUG: Potion created: ", potion)
			print("DEBUG: Adding to parent: ", get_parent().name)
			get_parent().add_child(potion)
			# Set position after adding to tree
			potion.global_position = spawn_pos
			print("DEBUG: Position set to: ", spawn_pos)
			
			spawned_count += 1
			print("SUCCESS: Health potion #", spawned_count, " spawned at: ", spawn_pos)
		else:
			print("Position occupied, trying another tile...")
	
	print("Successfully spawned ", spawned_count, " health potions")

func is_position_clear_for_potion(pos: Vector3) -> bool:
	"""Check if a position is clear for health potion spawning"""
	# Check if too close to player spawn
	if player and pos.distance_to(player.global_position) < 3.0:
		return false
	
	# Check if too close to enemies (basic check)
	var enemies = get_tree().get_nodes_in_group("enemies")
	for enemy in enemies:
		if pos.distance_to(enemy.global_position) < 2.0:
			return false
	
	return true
