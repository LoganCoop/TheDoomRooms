extends RigidBody3D

@export var speed = 50.0
@export var damage = 999.0  # Instakill enemies
@export var lifetime = 5.0

var direction = Vector3.ZERO

func _ready():
	# Set up the projectile mesh and material
	var mesh_instance = MeshInstance3D.new()
	var quad_mesh = QuadMesh.new()
	quad_mesh.size = Vector2(0.5, 0.5)
	mesh_instance.mesh = quad_mesh
	
	# Create material with projectile.png texture
	var material = StandardMaterial3D.new()
	material.albedo_texture = load("res://projectile.png")
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.no_depth_test = false
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh_instance.material_override = material
	
	add_child(mesh_instance)
	
	# Set up collision
	var collision_shape = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = 0.1
	collision_shape.shape = sphere_shape
	add_child(collision_shape)
	
	# Set physics properties
	gravity_scale = 0  # No gravity for projectiles
	linear_damp = 0
	angular_damp = 10
	
	# Set collision layers - projectiles should collide with walls and enemies
	collision_layer = 8  # Projectiles are on layer 8 (bit 3)
	collision_mask = 5   # Collide with walls (layer 1) and enemies (layer 4): 1 + 4 = 5
	
	# Enable contact monitoring to detect collisions
	contact_monitor = true
	max_contacts_reported = 10
	
	# Connect signals
	body_entered.connect(_on_body_entered)
	
	print("Projectile created with collision_layer=", collision_layer, " collision_mask=", collision_mask)
	
	# Auto-destroy after lifetime
	var timer = Timer.new()
	timer.wait_time = lifetime
	timer.timeout.connect(queue_free)
	timer.one_shot = true
	add_child(timer)
	timer.start()

func launch(launch_direction: Vector3):
	"""Launch the projectile in the specified direction"""
	direction = launch_direction.normalized()
	linear_velocity = direction * speed
	print("Projectile launched! Direction: ", direction, " Speed: ", speed, " Velocity: ", linear_velocity)

func create_explosion_effect():
	"""Create explosion animation using Explosion1.png and Explosion2.png"""
	print("Creating explosion effect at: ", global_position)
	
	# Create explosion sprite
	var explosion_sprite = AnimatedSprite3D.new()
	explosion_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	explosion_sprite.shaded = false  # Make it bright
	explosion_sprite.alpha_cut = AnimatedSprite3D.ALPHA_CUT_OPAQUE_PREPASS
	
	# Create sprite frames for explosion animation
	var sprite_frames = SpriteFrames.new()
	sprite_frames.add_animation("explode")
	sprite_frames.set_animation_loop("explode", false)
	sprite_frames.set_animation_speed("explode", 8.0)  # Slightly slower for visibility
	
	# Load and verify explosion textures
	var explosion1 = load("res://Explosion1.png")
	var explosion2 = load("res://Explosion2.png")
	
	if explosion1 == null:
		print("ERROR: Could not load Explosion1.png")
		return
	if explosion2 == null:
		print("ERROR: Could not load Explosion2.png")
		return
	
	# Add explosion frames
	sprite_frames.add_frame("explode", explosion1)
	sprite_frames.add_frame("explode", explosion2)
	
	explosion_sprite.sprite_frames = sprite_frames
	explosion_sprite.scale = Vector3(3.0, 3.0, 3.0)  # Even bigger explosion
	
	# Add explosion to scene first
	get_tree().current_scene.add_child(explosion_sprite)
	
	# Then set position (now that it's in the tree)
	explosion_sprite.global_position = global_position
	
	print("Explosion sprite added to scene at: ", explosion_sprite.global_position)
	
	# Play explosion animation
	explosion_sprite.play("explode")
	print("Playing explosion animation")
	
	# Remove explosion after animation finishes
	explosion_sprite.animation_finished.connect(explosion_sprite.queue_free)
	
	# Backup timer in case animation doesn't finish - make it a child of explosion_sprite
	var cleanup_timer = Timer.new()
	cleanup_timer.wait_time = 2.0
	cleanup_timer.one_shot = true
	cleanup_timer.timeout.connect(func(): explosion_sprite.queue_free())
	
	# Add timer as child of explosion sprite, so it gets freed together
	explosion_sprite.add_child(cleanup_timer)
	cleanup_timer.start()

func _on_body_entered(body):
	"""Handle collision with other bodies"""
	print("*** PROJECTILE HIT DETECTED ***")
	print("Projectile hit body: ", body.name)
	print("Body type: ", body.get_class())
	print("Body groups: ", body.get_groups())
	
	# Check if it's an enemy and damage it
	if body.has_method("take_damage"):
		print("Body has take_damage method - dealing ", damage, " damage")
		body.take_damage(int(damage))
		print("Damage dealt successfully to ", body.name)
	else:
		print("Body does not have take_damage method")
	
	# Create explosion effect
	print("Creating explosion effect...")
	create_explosion_effect()
	
	# Destroy projectile after explosion
	print("Destroying projectile")
	queue_free()