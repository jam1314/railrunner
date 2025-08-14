extends Node

class_name GameManager

signal game_over()

@export var enemy_scene: PackedScene = preload("res://enforcervehile.tscn")
@export var spawn_distance: float = 50.0
@export var spawn_height: float = 30.0
@export var spawn_interval: float = 5.0
@export var max_enemies: int = 5

var generators: Array[Generator] = []
var active_enemies: Array[Node] = []
var spawn_timer: float = 0.0
var game_is_over: bool = false
var player: Node3D

@onready var game_over_ui: Control = $GameOverUI

func _ready():
	# Wait a frame for scene to be fully loaded
	await get_tree().process_frame
	
	# Find all generators in the scene
	find_generators()
	
	# Connect to generator destroyed signals
	for generator in generators:
		generator.generator_destroyed.connect(_on_generator_destroyed)
	
	# Find player - try multiple methods
	player = get_tree().get_first_node_in_group("player")
	if not player:
		# Look for PlayerCharacter node
		player = get_tree().get_nodes_in_group("player")[0] if get_tree().get_nodes_in_group("player").size() > 0 else null
	if not player:
		# Try finding by name
		player = get_tree().root.find_child("PlayerCharacter", true, false)
	
	print("GameManager ready. Player found: ", player != null)
	print("Generators found: ", generators.size())
	
	# Start spawning immediately for testing
	spawn_timer = 2.0

func _process(delta):
	if game_is_over:
		return
		
	# Handle enemy spawning
	spawn_timer -= delta
	if spawn_timer <= 0.0 and active_enemies.size() < max_enemies:
		spawn_enemy()
		spawn_timer = spawn_interval
	
	# Clean up destroyed enemies from list
	active_enemies = active_enemies.filter(func(enemy): return is_instance_valid(enemy))

func find_generators():
	generators.clear()
	var generator_nodes = get_tree().get_nodes_in_group("generators")
	for node in generator_nodes:
		if node is Generator:
			generators.append(node)

func spawn_enemy():
	if not enemy_scene:
		print("No enemy scene loaded!")
		return
	
	if not player:
		print("No player found for spawning!")
		return
	
	# Calculate spawn position around the player at a distance
	var spawn_angle = randf() * TAU
	var spawn_offset = Vector3(
		cos(spawn_angle) * spawn_distance,
		spawn_height,
		sin(spawn_angle) * spawn_distance
	)
	
	var spawn_position = player.global_position + spawn_offset
	
	# Create enemy instance
	var enemy = enemy_scene.instantiate()
	get_tree().root.add_child(enemy)
	enemy.global_position = spawn_position
	
	# Make sure enemy is visible and properly scaled
	enemy.scale = Vector3(3, 3, 3)  # Make enemies bigger for visibility
	
	# Add to active enemies list
	active_enemies.append(enemy)
	
	print("Enemy spawned at: ", spawn_position, " Player at: ", player.global_position)
	print("Active enemies: ", active_enemies.size())

func _on_generator_destroyed(generator: Generator):
	# Remove from generators list
	generators.erase(generator)
	
	print("Generator destroyed! Remaining: ", generators.size())
	
	# Check if all generators are destroyed
	if generators.is_empty():
		trigger_game_over()

func trigger_game_over():
	if game_is_over:
		return
		
	game_is_over = true
	print("GAME OVER - All generators destroyed!")
	
	# Show game over UI
	if game_over_ui:
		game_over_ui.visible = true
	
	# Pause the game
	get_tree().paused = true
	
	# Emit signal
	game_over.emit()

func restart_game():
	game_is_over = false
	get_tree().paused = false
	get_tree().reload_current_scene()

func quit_to_menu():
	get_tree().paused = false
	get_tree().change_scene_to_file("res://main_menu.tscn")
