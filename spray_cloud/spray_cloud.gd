extends Node3D

const RADIUS_SQUARED: float = 6.25 # 2.5 radius

func _ready() -> void:
	var itype = Server.get_local_type()
	if itype == Server.TYPE.BALDI or itype == Server.TYPE.PRINCIPAL:
		$Particles.emitting = false
		hide()
	$ParticleTimer.timeout.connect(func(): $Particles.emitting = false)
	if !is_multiplayer_authority(): return
	$Timer.timeout.connect(timeout)

func inside_cloud(point: Vector3) -> bool:
	var cloud = global_position
	var dist = Vector2(point.x, point.z).distance_squared_to(Vector2(cloud.x, cloud.z))
	return dist <= RADIUS_SQUARED

func timeout() -> void:
	queue_free()
