extends Node3D

class_name EnforcerVehicle

# Target and detection - now targeting generators
var target_generator: Node3D = null
@export var detection_range: float = 50.0
@export var explosion_range: float = 8.0
@export var explosion_damage: float = 20.0
@export var dive_distance: float = 15.0

# Movement settings
@export var max_speed: float = 12.0
@export var acceleration: float = 6.0
@export var turn_speed: float = 4.0
@export var hover_height: float = 15.0

# Avoidance
@export var obstacle_avoidance_range: float = 5.0
@export var avoidance_strength: float = 2.0
@export var ground_avoidance_height: float = 2.0

# AI States
enum AIState {
	SEARCHING,
	MOVING_TO_TARGET,
	DIVING_TO_EXPLODE,
	EXPLODING
}

var current_state: AIState = AIState.SEARCHING
var current_velocity: Vector3
var target_velocity: Vector3
var spawn_position: Vector3
var is_exploding: bool = false

# Health system
@export var max_health: float = 30.0
var current_health: float = 30.0

# Pathfinding and avoidance
var raycast_directions: Array[Vector3]
var space_state: PhysicsDirectSpaceState3D  # Change to PhysicsDirectSpaceState for Godot 3

func _ready():
	spawn_position = global_position
	space_state = get_world_3d().direct_space_state
	setup_raycast_directions()
	
	print("Enemy spawned at: ", global_position)
	
	# Ensure we start high enough
	global_position.y = max(global_position.y, hover_height)
	
	# Set up health
	current_health = max_health
	
	# Add to enemies group for weapon targeting
	add_to_group("Enemies")
	
	# Connect hitbox to damage system
	var hitbox = $HitBox
	if hitbox:
		hitbox.set_meta("enemy_ref", self)
	
	find_closest_generator()

func setup_raycast_directions():
	raycast_directions = [
		Vector3.FORWARD,
		Vector3.BACK,
		Vector3.LEFT,
		Vector3.RIGHT,
		Vector3.UP,
		Vector3.DOWN,
		(Vector3.FORWARD + Vector3.RIGHT).normalized(),
		(Vector3.FORWARD + Vector3.LEFT).normalized(),
		(Vector3.FORWARD + Vector3.UP).normalized(),
		(Vector3.FORWARD + Vector3.DOWN).normalized()
	]

func _physics_process(delta):
	if is_exploding:
		return
		
	update_ai_state()
	calculate_movement(delta)
	apply_movement(delta)

func apply_movement(delta):
	# Simple movement for Node3D - just move the position directly
	current_velocity = current_velocity.move_toward(target_velocity, acceleration * delta)
	global_position += current_velocity * delta
	
	# Smooth rotation toward movement direction
	if target_velocity.length() > 0.1:
		var look_target = global_position + target_velocity
		var target_transform = transform.looking_at(look_target, Vector3.UP)
		transform = transform.interpolate_with(target_transform, turn_speed * delta)

func find_closest_generator():
	var generators = get_tree().get_nodes_in_group("generators")
	if generators.is_empty():
		print("No generators found!")
		return
	
	var closest_distance = INF
	for generator in generators:
		var distance = global_position.distance_to(generator.global_position)
		if distance < closest_distance:
			closest_distance = distance
			target_generator = generator
	
	if target_generator:
		current_state = AIState.MOVING_TO_TARGET
		print("Enemy targeting generator at: ", target_generator.global_position)
	else:
		print("No target generator found!")

func update_ai_state():
	if not target_generator or not is_instance_valid(target_generator):
		find_closest_generator()
		return
	
	var distance_to_target = global_position.distance_to(target_generator.global_position)
	var horizontal_distance = Vector2(global_position.x - target_generator.global_position.x, global_position.z - target_generator.global_position.z).length()
	
	match current_state:
		AIState.SEARCHING:
			find_closest_generator()
		
		AIState.MOVING_TO_TARGET:
			# When close horizontally, start diving
			if horizontal_distance <= dive_distance:
				current_state = AIState.DIVING_TO_EXPLODE
				print("Enemy starting dive toward generator")
		
		AIState.DIVING_TO_EXPLODE:
			# Explode when close enough to generator
			if distance_to_target <= explosion_range:
				current_state = AIState.EXPLODING
				explode()

func calculate_movement(delta):
	var desired_velocity = Vector3.ZERO
	
	match current_state:
		AIState.SEARCHING:
			desired_velocity = search_behavior()
		AIState.MOVING_TO_TARGET:
			desired_velocity = move_to_generator_behavior()
		AIState.DIVING_TO_EXPLODE:
			desired_velocity = dive_behavior()
		AIState.EXPLODING:
			desired_velocity = Vector3.ZERO
	
	# Apply obstacle avoidance
	var avoidance_force = calculate_avoidance()
	desired_velocity += avoidance_force
	
	# Apply ground avoidance
	var ground_avoidance = calculate_ground_avoidance()
	desired_velocity += ground_avoidance
	
	# Clamp to max speed
	if desired_velocity.length() > max_speed:
		desired_velocity = desired_velocity.normalized() * max_speed
	
	target_velocity = desired_velocity

func search_behavior() -> Vector3:
	# Simple hovering behavior while searching
	var target_pos = spawn_position + Vector3(0, hover_height, 0)
	var direction = (target_pos - global_position).normalized()
	return direction * max_speed * 0.3

func move_to_generator_behavior() -> Vector3:
	if not target_generator:
		return Vector3.ZERO
	
	# Fly toward generator at hover height
	var target_pos = target_generator.global_position + Vector3(0, hover_height, 0)
	var direction = (target_pos - global_position).normalized()
	
	# Maintain hover height by adding upward force if too low
	var height_correction = Vector3.ZERO
	if global_position.y < hover_height:
		height_correction = Vector3.UP * 2.0
	
	return (direction * max_speed) + height_correction

func dive_behavior() -> Vector3:
	if not target_generator:
		return Vector3.ZERO
	
	# Dive straight down toward the generator
	var target_pos = target_generator.global_position
	var direction = (target_pos - global_position).normalized()
	
	# Increase speed for dramatic dive
	return direction * max_speed * 1.5

func calculate_avoidance() -> Vector3:
	var avoidance_force = Vector3.ZERO
	
	for direction in raycast_directions:
		var world_direction = transform.basis * direction
		var ray_end = global_position + world_direction * obstacle_avoidance_range
		
		var query = PhysicsRayQueryParameters3D.create(global_position, ray_end)
		# For Godot 3: space_state.intersect_ray(global_position, ray_end, [self])
		query.exclude = [self]
		var result = space_state.intersect_ray(query)
		
		if result:
			var distance = global_position.distance_to(result.position)
			var avoid_strength = (1.0 - distance / obstacle_avoidance_range) * avoidance_strength
			avoidance_force -= world_direction * avoid_strength
	
	return avoidance_force

func calculate_ground_avoidance() -> Vector3:
	var ray_start = global_position
	var ray_end = global_position + Vector3.DOWN * ground_avoidance_height * 2
	
	var query = PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	# For Godot 3: space_state.intersect_ray(ray_start, ray_end, [self])
	query.exclude = [self]
	var result = space_state.intersect_ray(query)
	
	if result:
		var distance_to_ground = global_position.distance_to(result.position)
		if distance_to_ground < ground_avoidance_height:
			var avoid_strength = (1.0 - distance_to_ground / ground_avoidance_height) * avoidance_strength
			return Vector3.UP * avoid_strength
	
	return Vector3.ZERO

func explode():
	if is_exploding:
		return
		
	is_exploding = true
	current_state = AIState.EXPLODING
	
	print("Enemy exploding at: ", global_position)
	
	# Create explosion effect
	create_explosion_effect()
	
	# Damage the generator if close enough
	if target_generator and is_instance_valid(target_generator):
		var distance = global_position.distance_to(target_generator.global_position)
		print("Distance to generator: ", distance, " (explosion range: ", explosion_range, ")")
		if distance <= explosion_range and target_generator.has_method("take_damage"):
			target_generator.take_damage(explosion_damage)
			print("Generator damaged for ", explosion_damage, " damage!")
		else:
			print("Generator too far or no damage method")
	
	# Remove the enemy
	queue_free()

func take_damage(damage: float):
	if is_exploding:
		return
		
	current_health -= damage
	print("Enemy took ", damage, " damage. Health: ", current_health, "/", max_health)
	
	if current_health <= 0:
		destroy_enemy()

func destroy_enemy():
	if is_exploding:
		return
		
	is_exploding = true
	print("Enemy destroyed by player!")
	
	# Create explosion effect
	create_explosion_effect()
	
	# Remove the enemy
	queue_free()

func projectileHit(damage_amount: float, hit_direction: Vector3):
	# Method called by weapon projectiles
	take_damage(damage_amount)

func create_explosion_effect():
	# Create proper explosion effect
	var explosion = preload("res://addons/Effects/Scenes/ExplosionScene.tscn").instantiate()
	get_tree().root.add_child(explosion)
	explosion.global_position = global_position
