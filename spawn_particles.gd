extends GPUParticles3D

# Particle effect for enemy spawning
class_name SpawnParticles

func _ready():
	# Configure the particle system
	setup_particles()
	
	# Wait a frame before starting to ensure everything is set up
	await get_tree().process_frame
	
	# Auto-start when instantiated
	emitting = true
	
	# Auto-cleanup after particles finish
	var timer = Timer.new()
	add_child(timer)
	timer.wait_time = lifetime + 1.0  # Give extra time for particles to fade
	timer.one_shot = true
	timer.timeout.connect(cleanup)
	timer.start()

func setup_particles():
	# Basic particle settings
	emitting = false
	amount = 50
	lifetime = 2.0
	
	# Create process material for particle behavior
	var material = ParticleProcessMaterial.new()
	
	# Emission settings
	material.direction = Vector3(0, 1, 0)
	material.initial_velocity_min = 2.0
	material.initial_velocity_max = 5.0
	material.angular_velocity_min = -180.0
	material.angular_velocity_max = 180.0
	
	# Gravity and forces
	material.gravity = Vector3(0, -2.0, 0)
	material.scale_min = 0.1
	material.scale_max = 0.3
	
	# Color and transparency
	material.color = Color(1.0, 0.5, 0.0, 1.0)  # Orange color
	material.color_ramp = create_color_ramp()
	
	# Shape - emit from a small sphere
	material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	material.emission_sphere_radius = 0.5
	
	process_material = material
	
	# Create a simple mesh for particles
	var mesh = SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	draw_pass_1 = mesh

func create_color_ramp() -> Gradient:
	var gradient = Gradient.new()
	gradient.add_point(0.0, Color(1.0, 1.0, 0.0, 1.0))  # Bright yellow at start
	gradient.add_point(0.5, Color(1.0, 0.5, 0.0, 0.8))  # Orange in middle
	gradient.add_point(1.0, Color(1.0, 0.0, 0.0, 0.0))  # Red and transparent at end
	return gradient

func cleanup():
	queue_free()