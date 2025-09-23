extends Node3D

var player = null
var at_crack = false
var wall_crack = null
var finger_gun_enabled = false
var sparkle_tile = null
var is_falling = false

func _ready():
	print("Floor 0 Origin - The Doom Rooms story begins...")
	
	# Find the player node (could be anywhere in the scene)
	player = find_player()
	if not player:
		print("Warning: No player found in scene")
	
	# Look for a wall crack area (optional)
	wall_crack = find_child("WallCrack")
	if wall_crack and wall_crack is Area3D:
		print("Found wall crack area - connecting signals")
		wall_crack.body_entered.connect(_on_crack_entered)
		wall_crack.body_exited.connect(_on_crack_exited)
	else:
		print("No wall crack found - finger gun will be enabled immediately")
		# Enable finger gun right away if no crack interaction
		call_deferred("enable_finger_gun_immediately")
	
	# Create the sparkly transition tile
	create_sparkle_tile()
	
	print("Floor 0 ready!")

func find_player():
	# Look for player node in the scene tree
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		return players[0]
	
	# Try to find by name
	var player_node = find_child("Player")
	if player_node:
		return player_node
	
	return null

func enable_finger_gun_immediately():
	print("STORY: You wake up in the Doom Rooms with mysterious finger gun powers!")
	transform_player()

func _on_crack_entered(body):
	if body == player:
		at_crack = true
		print("Near the crack - Press SPACE to reach in...")

func _on_crack_exited(body):
	if body == player:
		at_crack = false
		print("Moved away from crack")

func _input(_event):
	# Crack interaction
	if at_crack and Input.is_action_just_pressed("ui_accept"):
		transform_player()
	
	# Fallback: Press F to enable finger gun anywhere
	if not finger_gun_enabled and Input.is_action_just_pressed("ui_cancel"):
		print("DEBUG: Enabling finger gun with F key")
		transform_player()
	
	# Test fallback: Press T to test transition (for debugging)
	if finger_gun_enabled and Input.is_action_just_pressed("restart"):
		print("DEBUG: Testing transition with T key")
		start_fall_transition()

func transform_player():
	if finger_gun_enabled:
		return
		
	print("TRANSFORMATION: Your hand is stuck in finger gun position!")
	print("You can now shoot! Left click to fire.")
	print("Welcome to Floor 0 of the Doom Rooms!")
	
	# Enable player shooting
	if player and player.has_method("enable_finger_gun"):
		player.enable_finger_gun()
	else:
		print("Warning: Player doesn't have enable_finger_gun method")
	
	# Mark as complete
	finger_gun_enabled = true
	at_crack = false

func create_sparkle_visual():
	"""Create a visible glowing floor tile"""
	var mesh_instance = MeshInstance3D.new()
	mesh_instance.name = "SparkleFloor"
	
	# Create a flat box mesh for the floor tile
	var box_mesh = BoxMesh.new()
	box_mesh.size = Vector3(0.9, 0.1, 0.9)  # Slightly smaller than collision area
	mesh_instance.mesh = box_mesh
	
	# Create glowing material
	var material = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.8, 0.2, 0.8)  # Golden color
	material.emission_enabled = true
	material.emission = Color(1.0, 0.7, 0.0, 1.0)  # Bright golden emission
	material.emission_energy = 2.0  # Make it glow brightly
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	
	mesh_instance.material_override = material
	mesh_instance.position = Vector3(0, 0.01, 0)  # Just barely above ground
	
	sparkle_tile.add_child(mesh_instance)
	
	# Add a pulsing effect
	var tween = create_tween()
	tween.set_loops()
	tween.tween_property(material, "emission", Color(1.5, 1.0, 0.0, 1.0), 1.0)
	tween.tween_property(material, "emission", Color(1.0, 0.7, 0.0, 1.0), 1.0)
	
	print("Glowing sparkle floor tile created")

func create_sparkle_particles():
	"""Create pixelated sparkle particle effects on the tile"""
	var particles = CPUParticles3D.new()
	particles.name = "SparkleParticles"
	particles.position = Vector3(0, 0.3, 0)  # Above the tile
	sparkle_tile.add_child(particles)
	
	# Configure CPU particle settings (more reliable)
	particles.emitting = true
	particles.amount = 30
	particles.lifetime = 2.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(0.4, 0.1, 0.4)
	
	# Movement settings
	particles.direction = Vector3(0, 1, 0)
	particles.initial_velocity_min = 1.0
	particles.initial_velocity_max = 2.5
	particles.gravity = Vector3(0, -2, 0)
	
	# Visual settings
	particles.scale_amount_min = 0.1
	particles.scale_amount_max = 0.2
	particles.color = Color(1.0, 0.9, 0.3, 0.8)  # Golden yellow
	
	print("CPU Sparkle particles created - should be visible now!")

func create_sparkle_gradient() -> Gradient:
	"""Create a gradient for sparkle color transitions"""
	var gradient = Gradient.new()
	gradient.add_point(0.0, Color(1.0, 1.0, 0.3, 1.0))  # Bright yellow
	gradient.add_point(0.5, Color(1.0, 0.7, 0.2, 0.8))  # Orange
	gradient.add_point(1.0, Color(0.8, 0.4, 0.1, 0.0))  # Fade to transparent
	return gradient

func create_sparkle_tile():
	"""Create a sparkly floor tile that triggers the fall transition"""
	print("Creating sparkle tile for Level 1 transition...")
	
	# Create the sparkle tile area
	sparkle_tile = Area3D.new()
	sparkle_tile.name = "SparkleTile"
	
	# Position it near the player spawn (more likely to be visible)
	if player:
		sparkle_tile.position = Vector3(player.position.x + 2, 0, player.position.z)  # On ground level
	else:
		sparkle_tile.position = Vector3(0, 0, 0)  # Default center position on ground
	
	add_child(sparkle_tile)
	
	# Add collision detection
	var collision = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(1.2, 1.0, 1.2)  # Larger area, easier to trigger
	collision.shape = box_shape
	collision.position = Vector3(0, 0.5, 0)  # Center the collision box
	sparkle_tile.add_child(collision)
	
	# Set collision layers for proper detection
	sparkle_tile.collision_layer = 0  # Don't collide with anything
	sparkle_tile.collision_mask = 2   # Detect player (layer 2)
	sparkle_tile.monitoring = true
	sparkle_tile.monitorable = false
	
	# Create a visible glowing floor mesh
	create_sparkle_visual()
	
	# Create visual sparkle effect
	create_sparkle_particles()
	
	# Connect the trigger
	sparkle_tile.body_entered.connect(_on_sparkle_tile_entered)
	
	print("Sparkle tile created at position: ", sparkle_tile.position)
	print("Look for a glowing golden square on the floor!")
	print("DEBUG: Walk onto the glowing tile after getting finger gun to fall through!")
	print("DEBUG: Or press T key to test transition immediately")

func _on_sparkle_tile_entered(body):
	"""Player stepped on the sparkle tile - trigger fall transition"""
	print("Something entered the sparkle tile: ", body.name if body else "null")
	print("Player reference: ", player.name if player else "null")
	print("Is falling: ", is_falling)
	print("Finger gun enabled: ", finger_gun_enabled)
	
	if body == player and not is_falling and finger_gun_enabled:
		print("TRANSITION: Stepping on the sparkle tile...")
		print("The floor gives way beneath you!")
		start_fall_transition()
	elif body == player and not finger_gun_enabled:
		print("The tile sparkles, but nothing happens... you need the finger gun first.")
	elif body == player and is_falling:
		print("Already falling, ignoring tile trigger")
	else:
		print("Tile triggered but conditions not met")

func start_fall_transition():
	"""Begin the falling transition sequence"""
	is_falling = true
	
	# Disable player input
	if player:
		player.set_physics_process(false)
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Create fall effect
	create_fall_effect()
	
	# Start the fall sequence
	var fall_tween = create_tween()
	fall_tween.tween_method(update_fall_position, 0.0, 1.0, 2.0)
	fall_tween.tween_callback(complete_transition)

func create_fall_effect():
	"""Visual effects during the fall"""
	# Screen shake effect
	if player and player.has_method("shake_camera"):
		var shake_tween = create_tween()
		shake_tween.set_parallel(true)
		shake_tween.tween_method(player.shake_camera, 0.0, 0.5, 0.5)
		shake_tween.tween_method(player.shake_camera, 0.5, 0.0, 1.5)
	
	# Fade effect (optional - you can add a ColorRect overlay)
	print("FALLING: You're falling through the floor!")
	print("The Doom Rooms shift around you...")

func update_fall_position(progress: float):
	"""Update player position during fall"""
	if player:
		# Move player downward during fall
		var fall_distance = progress * 10.0  # Fall 10 units down
		player.position.y = 1.0 - fall_distance
		
		# Add some rotation for dramatic effect
		player.rotation_degrees.z = progress * 360.0 * 0.5

func complete_transition():
	"""Complete the transition to Level 1"""
	print("TRANSITION COMPLETE: Welcome to Level 1!")
	print("Loading the main level with enemies...")
	
	# Transition to the world scene (Level 1 with enemies)
	get_tree().change_scene_to_file("res://world.tscn")
