extends Node3D

# Spawn effect that can be applied to any enemy
class_name SpawnEffect

@export var spawn_duration: float = 1.0
@export var scale_from: float = 0.1
@export var scale_to: float = 1.0
@export var rotation_speed: float = 360.0
@export var fade_in: bool = true

var target_node: Node3D
var original_scale: Vector3
var tween: Tween

signal spawn_effect_finished

func _ready():
	# Tween will be created when needed
	pass

func play_spawn_effect(node: Node3D):
	if node == null:
		return
	
	target_node = node
	original_scale = node.scale
	
	# Start the spawn effect
	start_effect()

func start_effect():
	if target_node == null:
		return
	
	# Set initial state
	target_node.scale = original_scale * scale_from
	
	# Handle transparency if the node has a material
	if fade_in:
		set_transparency(0.0)
	
	# Kill any existing tween
	if tween:
		tween.kill()
	
	# Create new tween
	tween = create_tween()
	tween.set_parallel(true)  # Allow multiple animations to run simultaneously
	
	# Scale animation
	var scale_tween = tween.tween_method(update_scale, scale_from, scale_to, spawn_duration)
	scale_tween.set_ease(Tween.EASE_OUT)
	scale_tween.set_trans(Tween.TRANS_BACK)
	
	# Rotation animation (optional spin effect)
	if rotation_speed > 0:
		var total_rotation = rotation_speed * spawn_duration
		tween.tween_method(update_rotation, 0.0, total_rotation, spawn_duration)
	
	# Fade in animation
	if fade_in:
		tween.tween_method(update_transparency, 0.0, 1.0, spawn_duration)
	
	# When finished, emit signal
	await tween.finished
	effect_completed()

func update_scale(scale_factor: float):
	if target_node != null:
		target_node.scale = original_scale * scale_factor

func update_rotation(angle: float):
	if target_node != null:
		target_node.rotation_degrees.y = angle

func update_transparency(alpha: float):
	if target_node == null:
		return
	
	# Try to find AnimatedSprite3D first
	var sprite = target_node.get_node_or_null("AnimatedSprite3D")
	if sprite != null and sprite is AnimatedSprite3D:
		sprite.modulate.a = alpha
		return
	
	# Fallback: try to find any MeshInstance3D
	var mesh_instance = target_node.get_node_or_null("MeshInstance3D")
	if mesh_instance != null and mesh_instance is MeshInstance3D:
		if mesh_instance.material_override != null:
			mesh_instance.material_override.albedo_color.a = alpha

func set_transparency(alpha: float):
	if target_node == null:
		return
	
	# Try to find AnimatedSprite3D first
	var sprite = target_node.get_node_or_null("AnimatedSprite3D")
	if sprite != null and sprite is AnimatedSprite3D:
		sprite.modulate.a = alpha
		return
	
	# Fallback: try to find any MeshInstance3D
	var mesh_instance = target_node.get_node_or_null("MeshInstance3D")
	if mesh_instance != null and mesh_instance is MeshInstance3D:
		if mesh_instance.material_override == null:
			# Create a new material if none exists
			var material = StandardMaterial3D.new()
			material.flags_transparent = true
			mesh_instance.material_override = material
		mesh_instance.material_override.albedo_color.a = alpha

func effect_completed():
	spawn_effect_finished.emit()
	# Clean up
	queue_free()