extends Node3D

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var timer: Timer = $Timer

func _ready():
	# Play explosion animation
	animation_player.play("explode")
	
	# Start cleanup timer
	timer.start()

func _on_timer_timeout():
	# Remove explosion effect after animation
	queue_free()