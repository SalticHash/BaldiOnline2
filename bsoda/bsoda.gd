extends StaticBody3D

var speed = 2
var drip_time = 0.0

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	var direction := (transform.basis * Vector3.FORWARD).normalized()
	position += direction * speed * delta
	drip_time += delta
	if drip_time > 1.0:
		drip_time = 0.0
		Server.add_trash(global_position, &"soda")


func _on_despawn_timeout() -> void:
	if !is_multiplayer_authority(): return
	queue_free()
