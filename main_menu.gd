extends Control

@onready var start_button = $MenuButtons/StartButton
@onready var options_button = $MenuButtons/OptionsButton
@onready var quit_button = $MenuButtons/QuitButton
@onready var options_menu = $OptionsMenu
@onready var back_button = $OptionsMenu/OptionsPanel/OptionsContent/OptionsButtons/BackButton
@onready var mouse_sens_slider = $OptionsMenu/OptionsPanel/OptionsContent/MouseSensitivityContainer/MouseSensSlider
@onready var mouse_sens_value = $OptionsMenu/OptionsPanel/OptionsContent/MouseSensitivityContainer/MouseSensValue
@onready var flicker_overlay = get_node_or_null("Background/FlickerOverlay")
@onready var static_overlay = get_node_or_null("Background/StaticOverlay")
@onready var title_label = get_node_or_null("Title")

# Settings
var mouse_sensitivity: float = 0.5

# Atmospheric effects
var flicker_timer: float = 0.0
var title_glitch_timer: float = 0.0
var static_timer: float = 0.0

func _ready():
	print("Main Menu ready - Backrooms/Doom style with new wallpaper")
	
	# Scale the background texture to zoom out the wallpaper
	var background = $Background
	background.pivot_offset = background.size / 2  # Set pivot to center
	background.scale = Vector2(0.5, 0.5)  # Scale down to 50% to zoom out
	
	# Debug: Check if atmospheric nodes exist
	print("Flicker overlay found: ", flicker_overlay != null)
	print("Static overlay found: ", static_overlay != null)
	print("Title label found: ", title_label != null)
	
	# Connect button signals
	start_button.pressed.connect(_on_start_button_pressed)
	options_button.pressed.connect(_on_options_button_pressed)
	quit_button.pressed.connect(_on_quit_button_pressed)
	back_button.pressed.connect(_on_back_button_pressed)
	mouse_sens_slider.value_changed.connect(_on_mouse_sensitivity_changed)
	
	# Load saved settings
	load_settings()
	
	# Set initial slider value
	mouse_sens_slider.value = mouse_sensitivity
	mouse_sens_value.text = str(mouse_sensitivity)
	
	# Start atmospheric effects
	start_atmospheric_effects()

func _process(delta):
	update_atmospheric_effects(delta)

func start_atmospheric_effects():
	"""Initialize atmospheric effects"""
	print("Starting Backrooms atmospheric effects...")

func update_atmospheric_effects(delta):
	"""Update flickering lights and glitch effects"""
	if flicker_timer == null:
		flicker_timer = 0.0
	if title_glitch_timer == null:
		title_glitch_timer = 0.0
	if static_timer == null:
		static_timer = 0.0
		
	flicker_timer += delta
	title_glitch_timer += delta
	static_timer += delta
	
	# Reduced flickering fluorescent light effect
	if flicker_timer > randf_range(1.5, 4.0):  # Longer intervals
		flicker_timer = 0.0
		var flicker_intensity = randf_range(0.02, 0.08)  # Reduced intensity
		
		if flicker_overlay != null:
			flicker_overlay.color.a = flicker_intensity
			print("Flicker! Intensity: ", flicker_intensity)
		
		# Less frequent stronger flicker
		if randf() < 0.08:  # 8% chance (reduced from 20%)
			if flicker_overlay != null:
				flicker_overlay.color.a = randf_range(0.1, 0.2)  # Reduced from 0.2-0.4
				print("Strong flicker!")
	
	# Static/noise effect
	if static_timer > randf_range(0.1, 0.3):
		static_timer = 0.0
		if static_overlay != null:
			static_overlay.color.a = randf_range(0.01, 0.05)
	
	# Subtle title glitch effect
	if title_glitch_timer > randf_range(8.0, 20.0):
		title_glitch_timer = 0.0
		if title_label != null:
			var original_pos = title_label.position.x
			title_label.position.x = original_pos + randf_range(-3, 3)
			print("Title glitch!")
			
			# Reset position after brief glitch
			await get_tree().create_timer(0.1).timeout
			if title_label != null:
				title_label.position.x = original_pos

func _on_start_button_pressed():
	print("Starting The Doom Rooms story...")
	# Save settings before starting game
	save_settings()
	# Change to Floor 0 - The Origin
	get_tree().change_scene_to_file("res://floor_0_origin.tscn")

func _on_options_button_pressed():
	print("Opening options...")
	options_menu.visible = true

func _on_quit_button_pressed():
	print("Quitting game...")
	get_tree().quit()

func _on_back_button_pressed():
	print("Closing options...")
	options_menu.visible = false
	save_settings()

func _on_mouse_sensitivity_changed(value: float):
	mouse_sensitivity = value
	mouse_sens_value.text = str(snapped(value, 0.1))

func save_settings():
	var config = ConfigFile.new()
	config.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	config.save("user://settings.cfg")
	print("Settings saved")

func load_settings():
	var config = ConfigFile.new()
	var err = config.load("user://settings.cfg")
	
	if err == OK:
		mouse_sensitivity = config.get_value("settings", "mouse_sensitivity", 0.5)
		print("Settings loaded - Mouse sensitivity: ", mouse_sensitivity)
	else:
		print("No settings file found, using defaults")

func get_mouse_sensitivity() -> float:
	return mouse_sensitivity
