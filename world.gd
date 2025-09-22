extends Node3D

@onready var enemy_spawner: Node3D = $EnemySpawner
@onready var player: CharacterBody3D = $Player

func _ready():
	print("World starting up...")
	
	# Connect to enemy spawner if it exists
	if enemy_spawner:
		enemy_spawner.enemy_spawned.connect(_on_enemy_spawned)
	
	print("World ready!")

func _on_enemy_spawned(enemy: CharacterBody3D):
	print("New enemy spawned at: ", enemy.global_position)
	
	# Connect to the enemy's death signal
	if enemy.has_signal("enemy_died"):
		enemy.enemy_died.connect(_on_enemy_died)

func _on_enemy_died():
	print("Enemy died! Requesting new spawn...")
	
	# Wait a bit then spawn a new enemy
	await get_tree().create_timer(2.0).timeout
	if enemy_spawner:
		enemy_spawner.force_spawn_enemy()