extends StaticBody3D

class_name Generator

signal generator_destroyed(generator: Generator)

@export var max_health: float = 100.0
@export var current_health: float = 100.0

@onready var health_display: Node3D = $HealthDisplay
@onready var health_bar: MeshInstance3D = $HealthDisplay/HealthBar
@onready var health_bar_bg: MeshInstance3D = $HealthDisplay/HealthBarBG
@onready var health_label: Label3D = $HealthDisplay/HealthLabel
@onready var area_3d: Area3D = $Area3D

var health_bar_material: StandardMaterial3D
var bg_material: StandardMaterial3D

func _ready():
	setup_health_display()
	update_health_display()
	
	# Connect area signal for enemy detection
	area_3d.body_entered.connect(_on_body_entered)

func setup_health_display():
	# Create materials for health bar
	health_bar_material = StandardMaterial3D.new()
	health_bar_material.albedo_color = Color.GREEN
	health_bar_material.emission_enabled = true
	health_bar_material.emission = Color.GREEN * 0.3
	health_bar.material_override = health_bar_material
	
	bg_material = StandardMaterial3D.new()
	bg_material.albedo_color = Color.DARK_RED
	health_bar_bg.material_override = bg_material
	
	# Make health display face the camera
	health_display.top_level = true

func _process(_delta):
	# Make health display always face the player
	var player = get_tree().get_first_node_in_group("player")
	if player:
		health_display.global_position = global_position + Vector3(0, 4, 0)
		health_display.look_at(player.global_position, Vector3.UP)

func take_damage(damage: float):
	current_health -= damage
	current_health = max(0, current_health)
	update_health_display()
	
	if current_health <= 0:
		destroy_generator()

func update_health_display():
	var health_percentage = current_health / max_health
	
	# Update health bar scale
	health_bar.scale.x = health_percentage
	
	# Update health bar color
	if health_percentage > 0.6:
		health_bar_material.albedo_color = Color.GREEN
		health_bar_material.emission = Color.GREEN * 0.3
	elif health_percentage > 0.3:
		health_bar_material.albedo_color = Color.YELLOW
		health_bar_material.emission = Color.YELLOW * 0.3
	else:
		health_bar_material.albedo_color = Color.RED
		health_bar_material.emission = Color.RED * 0.3
	
	# Update health text
	health_label.text = "%d/%d" % [int(current_health), int(max_health)]

func destroy_generator():
	# Emit signal to game manager
	generator_destroyed.emit(self)
	
	# Create explosion effect (simple for now)
	create_explosion_effect()
	
	# Remove from scene
	queue_free()

func create_explosion_effect():
	# Simple explosion effect - could be enhanced with particles
	var explosion = preload("res://addons/Misc/Scenes/ParticlesManagerScene.tscn").instantiate()
	get_tree().root.add_child(explosion)
	explosion.global_position = global_position + Vector3(0, 1.5, 0)

func _on_body_entered(body):
	# Check if it's an enemy
	if body.name.begins_with("ENFORCERVEHILE"):
		# Enemy reached the generator - cause explosion damage
		take_damage(50.0)  # Significant damage from enemy explosion
		
		# Destroy the enemy too
		if body.has_method("explode"):
			body.explode()
		else:
			body.queue_free()