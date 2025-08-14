# VERSION 3: For simple movement without physics (works in both Godot 3 & 4)
extends Node3D

# VERSION 1: For Godot 4.x - CharacterBody3D
# Use this if you're using Godot 4 and want physics-based movement
# extends CharacterBody3D

# Target and detection
@export var player: Node3D  # Change to Spatial for Godot 3
@export var detection_range: float = 30.0
@export var attack_range: float = 8.0
@export var lose_target_range: float = 50.0
@export var optimal_distance: float = 12.0

# Movement settings
@export var max_speed: float = 15.0
@export var acceleration: float = 8.0
@export var turn_speed: float = 3.0
@export var hover_height: float = 10.0
@export var hover_variance: float = 3.0

# Avoidance
@export var obstacle_avoidance_range: float = 5.0
@export var avoidance_strength: float = 2.0
@export var ground_avoidance_height: float = 3.0

# Combat
@export var attack_cooldown: float = 2.0
@export var projectile_scene: PackedScene
@export var fire_point: Node3D  # Change to Spatial for Godot 3

# AI States
enum AIState {
	PATROLLING,
	CHASING,
	ATTACKING,
	CIRCLING,
	EVADING
}

var current_state: AIState = AIState.PATROLLING
var current_velocity: Vector3  # Using our own velocity variable
var target_velocity: Vector3
var patrol_center: Vector3
var hover_offset: float
var last_attack_time: float
var has_target: bool = false
var circle_angle: float = 0.0
var circle_direction: int = 1

# Pathfinding and avoidance
var raycast_directions: Array[Vector3]
var space_state: PhysicsDirectSpaceState3D  # Change to PhysicsDirectSpaceState for Godot 3

func _ready():
	# Find player if not assigned
	if not player:
		player = get_tree().get_first_node_in_group("player")
		# For Godot 3, use: get_tree().get_nodes_in_group("player")[0] if get_tree().get_nodes_in_group("player").size() > 0 else null
	
	patrol_center = global_position  # Change to global_transform.origin for Godot 3
	hover_offset = randf_range(-hover_variance, hover_variance)  # For Godot 3: rand_range(-hover_variance, hover_variance)
	space_state = get_world_3d().direct_space_state  # For Godot 3: get_world().direct_space_state
	
	setup_raycast_directions()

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
	if not player:
		return
	
	update_ai_state()
	calculate_movement(delta)
	handle_combat(delta)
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

func update_ai_state():
	var distance_to_player = global_position.distance_to(player.global_position)
	# For Godot 3: global_transform.origin.distance_to(player.global_transform.origin)
	
	match current_state:
		AIState.PATROLLING:
			if distance_to_player <= detection_range:
				current_state = AIState.CHASING
				has_target = true
		
		AIState.CHASING:
			if distance_to_player > lose_target_range:
				current_state = AIState.PATROLLING
				has_target = false
			elif distance_to_player <= attack_range:
				current_state = AIState.ATTACKING
			elif distance_to_player > optimal_distance * 1.5:
				pass
			else:
				current_state = AIState.CIRCLING
				circle_direction = 1 if randf() > 0.5 else -1
		
		AIState.ATTACKING:
			if distance_to_player > attack_range * 1.2:
				current_state = AIState.CHASING
			elif distance_to_player < attack_range * 0.5:
				current_state = AIState.EVADING
		
		AIState.CIRCLING:
			if distance_to_player > optimal_distance * 2:
				current_state = AIState.CHASING
			elif distance_to_player <= attack_range:
				current_state = AIState.ATTACKING
		
		AIState.EVADING:
			if distance_to_player > attack_range:
				current_state = AIState.CIRCLING

func calculate_movement(delta):
	var desired_velocity = Vector3.ZERO
	
	match current_state:
		AIState.PATROLLING:
			desired_velocity = patrol_behavior()
		AIState.CHASING:
			desired_velocity = chase_behavior()
		AIState.ATTACKING:
			desired_velocity = attack_behavior()
		AIState.CIRCLING:
			desired_velocity = circle_behavior(delta)
		AIState.EVADING:
			desired_velocity = evade_behavior()
	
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

func patrol_behavior() -> Vector3:
	var target_pos = patrol_center + Vector3(0, hover_height + hover_offset, 0)
	var wander_strength = 2.0
	var time = Time.get_time_dict_from_system()["second"]  # For Godot 3: OS.get_time()["second"]
	var wander_offset = Vector3(
		sin(time * 0.5) * wander_strength,
		0,
		cos(time * 0.3) * wander_strength
	)
	target_pos += wander_offset
	var direction = (target_pos - global_position).normalized()
	return direction * max_speed * 0.3

func chase_behavior() -> Vector3:
	var target_pos = player.global_position + Vector3(0, hover_height, 0)
	var direction = (target_pos - global_position).normalized()
	return direction * max_speed

func attack_behavior() -> Vector3:
	var target_pos = player.global_position + Vector3(0, hover_height, 0)
	var to_target = target_pos - global_position
	
	if to_target.length() > optimal_distance:
		return to_target.normalized() * max_speed * 0.5
	else:
		return -to_target.normalized() * max_speed * 0.3

func circle_behavior(delta) -> Vector3:
	circle_angle += circle_direction * turn_speed * delta
	var target_pos = player.global_position + Vector3(0, hover_height, 0)
	var circle_offset = Vector3(
		cos(circle_angle) * optimal_distance,
		0,
		sin(circle_angle) * optimal_distance
	)
	target_pos += circle_offset
	var direction = (target_pos - global_position).normalized()
	return direction * max_speed * 0.7

func evade_behavior() -> Vector3:
	var to_player = player.global_position - global_position
	var evade_direction = -to_player.normalized()
	evade_direction.y += 0.5
	evade_direction = evade_direction.normalized()
	return evade_direction * max_speed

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

func handle_combat(delta):
	if not has_target or not projectile_scene:
		return
	
	var distance_to_player = global_position.distance_to(player.global_position)
	var current_time = Time.get_time_dict_from_system()["second"]  # For Godot 3: OS.get_time()["second"]
	
	if (current_state == AIState.ATTACKING or current_state == AIState.CIRCLING) and \
	   distance_to_player <= attack_range and \
	   current_time - last_attack_time >= attack_cooldown:
		
		attack_player()
		last_attack_time = current_time

func attack_player():
	if not fire_point or not projectile_scene:
		return
	
	var projectile = projectile_scene.instantiate()  # For Godot 3: projectile_scene.instance()
	get_tree().root.add_child(projectile)
	
	if fire_point:
		projectile.global_position = fire_point.global_position
	else:
		projectile.global_position = global_position
	
	var target_pos = predict_player_position()
	var direction = (target_pos - projectile.global_position).normalized()
	
	if projectile.has_method("set_direction"):
		projectile.set_direction(direction)
	elif projectile.has_method("set_velocity"):
		projectile.set_velocity(direction * 20.0)

func predict_player_position() -> Vector3:
	var prediction_time = 0.5
	var player_velocity = Vector3.ZERO
	
	if player.has_method("get_velocity"):
		player_velocity = player.get_velocity()
	elif player is CharacterBody3D:
		player_velocity = player.velocity
	elif player.has_property("velocity"):
		player_velocity = player.velocity
	
	return player.global_position + player_velocity * prediction_time
