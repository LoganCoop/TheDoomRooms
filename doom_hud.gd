extends Control

# Health and Sanity system for Doom Rooms
@onready var health_bar = $HUDContainer/HealthContainer/HealthBar
@onready var health_text = $HUDContainer/HealthContainer/HealthText
@onready var sanity_bar = $HUDContainer/SanityContainer/SanityBar
@onready var sanity_text = $HUDContainer/SanityContainer/SanityText
@onready var face_sprite = $HUDContainer/FaceContainer/FaceSprite
@onready var ammo_text = $HUDContainer/AmmoContainer/AmmoText
@onready var floor_text = $HUDContainer/FloorContainer/FloorText

# Player stats
var max_health = 100
var current_health = 100
var max_sanity = 100
var current_sanity = 100
var current_ammo = 999  # Infinite finger gun ammo
var current_floor = "FLOOR 0"

# Face expressions based on health/sanity
var face_expressions = {
	"healthy": 0,
	"hurt": 1, 
	"critical": 2,
	"insane": 3
}

func _ready():
	print("Doom HUD initialized")
	update_hud()
	
	# Start sanity decay in certain areas
	start_sanity_effects()

func _process(_delta):
	# Update HUD every frame for smooth bar animations
	update_bars()

func update_hud():
	"""Update all HUD elements"""
	update_health()
	update_sanity() 
	update_face()
	update_ammo()
	update_floor()

func update_health():
	"""Update health bar and text"""
	if health_bar:
		health_bar.value = current_health
		health_bar.max_value = max_health
	
	if health_text:
		health_text.text = str(current_health) + "%"

func update_sanity():
	"""Update sanity bar and text"""
	if sanity_bar:
		sanity_bar.value = current_sanity
		sanity_bar.max_value = max_sanity
	
	if sanity_text:
		sanity_text.text = str(current_sanity) + "%"

func update_face():
	"""Update face sprite based on health/sanity"""
	if not face_sprite:
		return
		
	# Determine face expression
	var expression = "healthy"
	
	if current_sanity < 30:
		expression = "insane"
	elif current_health < 25:
		expression = "critical"
	elif current_health < 60:
		expression = "hurt"
	
	# For now, just change the modulate color to indicate health/sanity state
	# (We'll add actual face sprites later)
	match expression:
		"healthy":
			face_sprite.modulate = Color.WHITE
		"hurt":
			face_sprite.modulate = Color(1.0, 0.7, 0.7)  # Light red tint
		"critical":
			face_sprite.modulate = Color(1.0, 0.3, 0.3)  # Red tint
		"insane":
			face_sprite.modulate = Color(0.7, 0.3, 0.7)  # Purple tint

func update_ammo():
	"""Update ammo display"""
	if ammo_text:
		ammo_text.text = "∞"  # Infinite finger gun ammo

func update_floor():
	"""Update current floor display"""
	if floor_text:
		floor_text.text = current_floor

func update_bars():
	"""Smooth bar updates"""
	# Add smooth lerping for bar values if needed
	pass

func take_damage(amount: int):
	"""Player takes damage - update display only"""
	# Don't apply damage here - player script already did it
	# current_health is already set by player script
	update_health()
	
	# Screen flash effect
	flash_screen(Color.RED)
	
	print("HUD: Displaying ", amount, " damage. Health now: ", current_health)

func lose_sanity(amount: int):
	"""Player loses sanity - update display only"""
	# Don't apply sanity loss here - player script already did it
	update_sanity()
	
	# Screen distortion effect
	if current_sanity < 50:
		flash_screen(Color(0.5, 0, 0.5, 0.3))  # Purple tint
	
	print("HUD: Displaying ", amount, " sanity loss. Sanity now: ", current_sanity)

func heal(amount: int):
	"""Player heals - update display only"""
	# Don't apply healing here - player script already did it
	update_health()
	print("HUD: Displaying ", amount, " healing. Health now: ", current_health)

func restore_sanity(amount: int):
	"""Player restores sanity - update display only"""
	# Don't apply restoration here - player script already did it
	update_sanity()
	print("HUD: Displaying ", amount, " sanity restoration. Sanity now: ", current_sanity)

func set_floor(floor_name: String):
	"""Update current floor"""
	current_floor = floor_name
	update_floor()

func flash_screen(color: Color):
	"""Flash screen with color effect"""
	# Create a quick flash overlay
	var flash = ColorRect.new()
	flash.color = color
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(flash)
	
	# Fade out the flash
	var tween = create_tween()
	tween.tween_property(flash, "modulate:a", 0.0, 0.3)
	tween.tween_callback(flash.queue_free)

func start_sanity_effects():
	"""Start gradual sanity loss in the Backrooms"""
	var sanity_timer = Timer.new()
	sanity_timer.wait_time = 5.0  # Lose sanity every 5 seconds
	sanity_timer.timeout.connect(_on_sanity_tick)
	sanity_timer.autostart = true
	add_child(sanity_timer)

func _on_sanity_tick():
	"""Gradual sanity loss over time"""
	# Only lose sanity if not in safe areas
	if current_floor != "FLOOR 0":  # Floor 0 is safe
		lose_sanity(1)

# Public methods for other scripts to call
func get_health() -> int:
	return current_health

func get_sanity() -> int:
	return current_sanity

func is_dead() -> bool:
	return current_health <= 0

func is_insane() -> bool:
	return current_sanity <= 0
