extends Node3D


func _ready() -> void:
	$ParticleTimer.timeout.connect(func(): $Particles.emitting = false)
	if !is_multiplayer_authority(): return
	$Timer.timeout.connect(timeout)

func timeout() -> void:
	queue_free()
