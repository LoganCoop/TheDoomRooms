extends Area3D

@onready var sprite = $Sprite3D
@onready var collision_shape = $CollisionShape3D

@export var heal_amount = 50
var player = null
var initial_y = 0.0

func _ready():
	print("Health potion created at: ", global_position)
	# Don't set initial_y yet - wait for correct position to be set
	await get_tree().process_frame
	initial_y = global_position.y
	print("DEBUG: Initial Y set to: ", initial_y, " at position: ", global_position)
	
	# Hide the sprite since we're using 3D shapes instead
	if sprite:
		sprite.visible = false
		print("DEBUG: Hidden sprite3D")
	
	# Find player reference for manual facing
	player = get_tree().get_first_node_in_group("player")
	if not player:
		var players = get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			player = players[0]
	
	# Randomly choose between health sphere (red), sanity cube (cyan), or weapon pyramid (green)
	randomize()  # Ensure random seed
	var pickup_type = randi() % 10  # 0-4 = health sphere, 5-7 = sanity cube, 8-9 = weapon pyramid
	if pickup_type <= 4:
		pickup_type = 0  # Health sphere (50%)
	elif pickup_type <= 7:
		pickup_type = 1  # Sanity cube (30%)
	else:
		pickup_type = 2  # Weapon pyramid (20% - doubled chance)
	print("DEBUG: Pickup type selected: ", pickup_type, " (0=health, 1=sanity, 2=weapon)")
	
	# Additional debug for weapon pickups
	if pickup_type == 2:
		print("*** GREEN WEAPON PYRAMID SPAWNING! ***")
	
	if pickup_type == 0:
		# RED SPHERE - Heals 50 health
		var health_sphere = MeshInstance3D.new()
		var sphere_mesh = SphereMesh.new()
		sphere_mesh.radius = 0.3
		sphere_mesh.height = 0.6
		health_sphere.mesh = sphere_mesh
		
		var sphere_material = StandardMaterial3D.new()
		sphere_material.albedo_color = Color.RED
		sphere_material.emission_enabled = true
		sphere_material.emission = Color.RED
		sphere_material.emission_energy = 3.0
		health_sphere.material_override = sphere_material
		
		add_child(health_sphere)
		heal_amount = 50
		print("RED HEALTH SPHERE added - heals 50 health")
	elif pickup_type == 1:
		# CYAN CUBE - Heals 30 sanity
		var sanity_cube = MeshInstance3D.new()
		var box_mesh = BoxMesh.new()
		box_mesh.size = Vector3(0.3, 0.3, 0.3)
		sanity_cube.mesh = box_mesh
		
		var cube_material = StandardMaterial3D.new()
		cube_material.albedo_color = Color.CYAN
		cube_material.emission_enabled = true
		cube_material.emission = Color.CYAN
		cube_material.emission_energy = 3.0
		sanity_cube.material_override = cube_material
		
		add_child(sanity_cube)
		heal_amount = 30  # This will be sanity healing
		print("CYAN SANITY CUBE added - heals 30 sanity")
	else:
		# GREEN PYRAMID - Middle finger gun weapon
		var weapon_pyramid = MeshInstance3D.new()
		var pyramid_mesh = PrismMesh.new()
		pyramid_mesh.left_to_right = 0.0  # Makes it a pyramid
		pyramid_mesh.size = Vector3(0.4, 0.4, 0.4)
		weapon_pyramid.mesh = pyramid_mesh
		
		var pyramid_material = StandardMaterial3D.new()
		pyramid_material.albedo_color = Color.GREEN
		pyramid_material.emission_enabled = true
		pyramid_material.emission = Color.GREEN
		pyramid_material.emission_energy = 4.0
		weapon_pyramid.material_override = pyramid_material
		
		add_child(weapon_pyramid)
		heal_amount = 0  # No healing, this is a weapon
		print("GREEN WEAPON PYRAMID added - gives middle finger gun")
	
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask = 2

func _process(_delta):
	var bob_offset = sin(Time.get_ticks_msec() / 1000.0 * 2.0) * 0.3
	global_position.y = initial_y + bob_offset
	
	# Manual facing logic to ensure it always faces the player
	if player and sprite:
		var dir_to_player = player.global_position - global_position
		dir_to_player.y = 0.0  # Keep horizontal
		if dir_to_player.length() > 0.1:
			look_at(global_position + dir_to_player, Vector3.UP)

func _on_body_entered(body):
	if body.name.to_lower().contains("player"):
		# Check pickup type based on heal_amount and appearance
		if heal_amount == 50:
			print("RED HEALTH SPHERE PICKED UP!")
			if body.has_method("heal"):
				body.heal(heal_amount)
				print("Player healed 50 health")
		elif heal_amount == 30:
			print("CYAN SANITY CUBE PICKED UP!")
			if body.has_method("restore_sanity"):
				body.restore_sanity(heal_amount)
				print("Player restored 30 sanity")
			else:
				print("Warning: Player doesn't have restore_sanity method")
		else:
			# Weapon pickup
			print("GREEN WEAPON PYRAMID PICKED UP!")
			if body.has_method("give_middle_finger_gun"):
				body.give_middle_finger_gun()
				print("Player acquired middle finger gun!")
			else:
				print("Warning: Player doesn't have give_middle_finger_gun method")
		queue_free()
