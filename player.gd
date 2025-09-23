extends CharacterBody3D

@onready var gun_sprite = $CanvasLayer/GunBase/GunSprite
@onready var ray_cast_3d = $RayCast3D
@onready var shoot_sound = $ShootSound
@onready var camera = $Camera3D

const SPEED = 5.0
const JUMP_VELOCITY = 8.0
var MOUSE_SENSITIVITY = 0.5

# Get the gravity from the project settings to be synced with RigidBody nodes
var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

var can_shoot = true
var dead = false
var paused = false
var camera_pitch = 0.0

func _ready():
	print("Player _ready() called - Using Pixel Gun System")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	# Load settings
	load_settings()
	
	# Setup resolution-aware gun scaling
	setup_gun_scaling()
	
	# Debug: Check if gun sprite exists
	print("Checking gun sprite:")
	print("  gun_sprite exists: ", gun_sprite != null)
	if gun_sprite != null:
		print("  Gun sprite visible: ", gun_sprite.visible)
		gun_sprite.visible = true
		gun_sprite.play("default")
		gun_sprite.animation_finished.connect(on_gun_animation_finished)
	
	# Connect pause menu buttons
	setup_pause_menu()
	
	# Connect to viewport size changes for dynamic scaling
	get_viewport().size_changed.connect(_on_viewport_size_changed)

func _input(event):
	if dead:
		return
	if event is InputEventMouseMotion:
		# Horizontal rotation (yaw) - rotate the player body
		rotation_degrees.y -= event.relative.x * MOUSE_SENSITIVITY
		
		# Vertical rotation (pitch) - rotate the camera
		camera_pitch -= event.relative.y * MOUSE_SENSITIVITY
		camera_pitch = clamp(camera_pitch, -80.0, 80.0)  # Limit vertical look
		camera.rotation_degrees.x = camera_pitch

func _process(_delta):
	# Handle pause (always check, even when paused)
	if Input.is_action_just_pressed("ui_cancel"):  # ESC key
		toggle_pause()
		return  # Don't process other inputs after toggling pause
	
	if paused:
		return
		
	if Input.is_action_just_pressed("exit"):
		get_tree().quit()
	if Input.is_action_just_pressed("restart"):
		restart()
	if dead:
		return
	if Input.is_action_just_pressed("shoot"):
		shoot()
	# Jump with Spacebar (ui_accept is mapped to Space by default)
	if Input.is_action_just_pressed("ui_accept"):
		jump()

func _physics_process(delta):
	if dead or paused:
		return
	
	# Add gravity
	if not is_on_floor():
		velocity.y -= gravity * delta
	
	# Handle horizontal movement
	var input_dir := Input.get_vector("Move_left", "Move_right", "Move_forward", "Move_back")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()
	
func restart():
	get_tree().reload_current_scene()

func jump():
	if is_on_floor():
		velocity.y = JUMP_VELOCITY
func shoot():
	print("SHOOT FUNCTION CALLED - can_shoot:", can_shoot)
	print("gun_sprite null?", gun_sprite == null)
	
	if !can_shoot:
		return
	can_shoot = false
	
		# Play shooting animation
	if gun_sprite != null:
		print("Playing shoot animation...")
		gun_sprite.play("Shoot")
	else:
		print("ERROR: gun_sprite is null in shoot()")
	
	shoot_sound.play()
	
	print("=== SIMPLE SHOOT SYSTEM ===")
	
	# Using screen-based hit detection instead of 3D direction
	
	# Find any enemy in the enemies group
	var enemies = get_tree().get_nodes_in_group("enemies")
	
	if enemies.size() == 0:
		print("No enemies found in scene!")
		return
	
	# Use the first enemy (or closest one)
	var enemy = enemies[0]
	if enemies.size() > 1:
		# If multiple enemies, find the closest one
		var closest_distance = 999999
		for e in enemies:
			var dist = camera.global_position.distance_to(e.global_position)
			if dist < closest_distance:
				closest_distance = dist
				enemy = e
	
	# Ensure enemy is set up properly
	if not enemy.is_in_group("enemies"):
		enemy.add_to_group("enemies")
	
	# Calculate crosshair position vs enemy position on screen
	var distance_to_enemy = camera.global_position.distance_to(enemy.global_position)
	var max_range = 100
	
	print("Distance to enemy: ", distance_to_enemy)
	
	# Check if within range
	if distance_to_enemy > max_range:
		print("*** MISSED - Enemy too far away! ***")
		return
	
	# Use raycast-based hit detection for consistent accuracy at all ranges
	var space_state = get_world_3d().direct_space_state
	var from = camera.global_position
	var to = from + camera.global_transform.basis.z * -max_range
	
	# Create raycast query that can hit both walls (layer 1) and enemies (layer 4)
	var query = PhysicsRayQueryParameters3D.create(from, to)
	query.collision_mask = 5  # Hit both walls (1) and enemies (4): 1 + 4 = 5
	query.exclude = [self]  # Don't hit ourselves
	
	var result = space_state.intersect_ray(query)
	
	print("Raycast from: ", from)
	print("Raycast to: ", to)
	print("Raycast hit: ", not result.is_empty())
	
	if result.is_empty():
		print("*** MISSED - No hit detected ***")
		return
	
	# Check what we hit first
	var hit_object = result.collider
	print("Hit object: ", hit_object.name if hit_object else "none")
	print("Hit object collision layer: ", hit_object.collision_layer if hit_object else "none")
	
	# If we hit a wall first, bullet is blocked
	if hit_object and hit_object.collision_layer == 1:
		print("*** BLOCKED - Hit wall, bullet stopped ***")
		return
	
	# If we hit an enemy, deal damage
	if hit_object and hit_object.is_in_group("enemies"):
		print("*** HIT - Enemy hit! ***")
	else:
		print("*** MISSED - Hit something else ***")
		return
	
	# Calculate hit position relative to enemy center for headshot detection
	var hit_point = result.position
	var enemy_center = hit_object.global_position
	var hit_offset = hit_point - enemy_center
	
	print("Hit point: ", hit_point)
	print("Enemy center: ", enemy_center) 
	print("Hit offset: ", hit_offset)
	
	# Headshot detection - hits in upper portion of enemy
	var headshot_height = 0.3  # Hits above this Y offset are headshots
	
	if hit_offset.y > headshot_height:
		print("*** HEADSHOT! ***")
		print("Hit at Y offset: ", hit_offset.y, " (headshot threshold: ", headshot_height, ")")
		if hit_object.has_method("take_damage"):
			hit_object.take_damage(hit_object.headshot_damage, "headshot")
		elif hit_object.has_method("kill"):
			hit_object.kill()
	else:
		print("*** BODY SHOT! ***")
		print("Hit at Y offset: ", hit_offset.y, " (below headshot threshold)")
		if hit_object.has_method("take_damage"):
			hit_object.take_damage(hit_object.body_damage, "body")
		elif hit_object.has_method("kill"):
			hit_object.kill()
	
	print("==========================")

# Removed complex hit detection - using simple aim-based system now

func on_gun_animation_finished():
	can_shoot = true
	print("Gun animation finished, can_shoot reset to true")
	if gun_sprite != null:
		gun_sprite.play("default")

func kill():
	dead = true
	$CanvasLayer/DeathScreen.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func setup_gun_scaling():
	"""Setup gun sprite and UI scaling based on current viewport size"""
	if gun_sprite == null:
		return
	
	var viewport_size = get_viewport().get_visible_rect().size
	var base_resolution = Vector2(1920, 1080)  # Reference resolution
	
	# Calculate scale factor based on height (maintains aspect ratio)
	var scale_factor = viewport_size.y / base_resolution.y
	
	# Clamp scale between reasonable limits
	scale_factor = clamp(scale_factor, 0.5, 3.0)
	
	# Scale gun sprite for low-res viewport (320x240)
	# Don't scale based on viewport since we're using fixed low-res
	gun_sprite.scale = Vector2(1.0, 1.0)
	
	# Don't modify crosshair size/position - it's already anchored correctly
	
	print("UI scale set to: ", scale_factor, " for viewport: ", viewport_size)

func _on_viewport_size_changed():
	"""Called when viewport size changes to update gun scaling"""
	setup_gun_scaling()

func setup_pause_menu():
	"""Connect pause menu and death screen button signals"""
	# Use call_deferred to ensure nodes are ready
	call_deferred("_connect_ui_signals")

func _connect_ui_signals():
	"""Connect UI signals after scene is fully loaded"""
	print("Connecting UI signals...")
	
	# Pause menu buttons
	var pause_menu = get_node_or_null("CanvasLayer/PauseMenu")
	print("Pause menu found: ", pause_menu != null)
	
	if pause_menu:
		var resume_btn = get_node_or_null("CanvasLayer/PauseMenu/PausePanel/PauseContent/ResumeButton")
		var main_menu_btn = get_node_or_null("CanvasLayer/PauseMenu/PausePanel/PauseContent/MainMenuButton")
		var quit_btn = get_node_or_null("CanvasLayer/PauseMenu/PausePanel/PauseContent/QuitButton")
		
		print("Resume button found: ", resume_btn != null)
		print("Main menu button found: ", main_menu_btn != null)
		print("Quit button found: ", quit_btn != null)
		
		if resume_btn and resume_btn.has_signal("pressed"):
			resume_btn.pressed.connect(_on_resume_pressed)
			print("Connected resume button")
		if main_menu_btn and main_menu_btn.has_signal("pressed"):
			main_menu_btn.pressed.connect(_on_main_menu_pressed)
			print("Connected pause main menu button")
		if quit_btn and quit_btn.has_signal("pressed"):
			quit_btn.pressed.connect(_on_quit_pressed)
			print("Connected quit button")
	
	# Death screen buttons
	var death_screen = get_node_or_null("CanvasLayer/DeathScreen")
	print("Death screen found: ", death_screen != null)
	
	if death_screen:
		var restart_btn = get_node_or_null("CanvasLayer/DeathScreen/DeathPanel/DeathContent/DeathButtons/RestartButton")
		var death_main_menu_btn = get_node_or_null("CanvasLayer/DeathScreen/DeathPanel/DeathContent/DeathButtons/MainMenuButton")
		
		print("Restart button found: ", restart_btn != null)
		print("Death main menu button found: ", death_main_menu_btn != null)
		
		if restart_btn and restart_btn.has_signal("pressed"):
			restart_btn.pressed.connect(_on_restart_pressed)
			print("Connected restart button")
		if death_main_menu_btn and death_main_menu_btn.has_signal("pressed"):
			death_main_menu_btn.pressed.connect(_on_death_main_menu_pressed)
			print("Connected death main menu button")
	
	print("UI signal connection complete")

func toggle_pause():
	"""Toggle pause state"""
	paused = !paused
	var pause_menu = get_node_or_null("CanvasLayer/PauseMenu")
	
	if pause_menu:
		if paused:
			print("Game paused")
			pause_menu.visible = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().paused = true
		else:
			print("Game resumed")
			pause_menu.visible = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			get_tree().paused = false
	else:
		print("Pause menu not found!")

func _on_resume_pressed():
	"""Resume game from pause menu"""
	toggle_pause()

func _on_main_menu_pressed():
	"""Return to main menu"""
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")

func _on_quit_pressed():
	"""Quit the game"""
	get_tree().quit()

func _on_restart_pressed():
	"""Restart the game from death screen"""
	restart()

func _on_death_main_menu_pressed():
	"""Return to main menu from death screen"""
	get_tree().change_scene_to_file("res://main_menu.tscn")

func load_settings():
	"""Load settings from config file"""
	var config = ConfigFile.new()
	var err = config.load("user://settings.cfg")
	
	if err == OK:
		MOUSE_SENSITIVITY = config.get_value("settings", "mouse_sensitivity", 0.5)
		print("Loaded mouse sensitivity: ", MOUSE_SENSITIVITY)
	else:
		print("No settings file found, using default sensitivity: ", MOUSE_SENSITIVITY)

# Story system methods
func enable_finger_gun():
	"""Enable the finger gun after the story transformation"""
	print("Finger gun enabled! You can now shoot.")
	can_shoot = true
	if gun_sprite:
		gun_sprite.visible = true

func shake_camera(intensity: float):
	"""Shake the camera for dramatic effect"""
	if camera:
		var shake_amount = intensity * 10.0
		var original_pos = camera.position
		camera.position = original_pos + Vector3(
			randf_range(-shake_amount, shake_amount),
			randf_range(-shake_amount, shake_amount),
			randf_range(-shake_amount, shake_amount)
		) * 0.1
		
		# Return to normal position after a brief moment
		var tween = create_tween()
		tween.tween_property(camera, "position", original_pos, 0.1)
