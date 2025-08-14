extends StaticBody3D

var enemy_ref: EnforcerVehicle

func _ready():
	# Get reference to parent enemy
	enemy_ref = get_parent()

func projectileHit(damage_amount: float, hit_direction: Vector3):
	# Forward damage to enemy
	if enemy_ref and enemy_ref.has_method("take_damage"):
		enemy_ref.take_damage(damage_amount)