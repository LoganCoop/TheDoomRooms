extends Control

@onready var start_button = $MenuButtons/StartButton
@onready var options_button = $MenuButtons/OptionsButton
@onready var quit_button = $MenuButtons/QuitButton
@onready var options_menu = $OptionsMenu
@onready var back_button = $OptionsMenu/OptionsPanel/OptionsContent/OptionsButtons/BackButton
@onready var mouse_sens_slider = $OptionsMenu/OptionsPanel/OptionsContent/MouseSensitivityContainer/MouseSensSlider
@onready var mouse_sens_value = $OptionsMenu/OptionsPanel/OptionsContent/MouseSensitivityContainer/MouseSensValue

# Settings
var mouse_sensitivity: float = 0.5

func _ready():
	print("Main Menu ready")
	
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

func _on_start_button_pressed():
	print("Starting game...")
	# Save settings before starting game
	save_settings()
	# Change to game scene
	get_tree().change_scene_to_file("res://world.tscn")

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