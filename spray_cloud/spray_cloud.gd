extends Node3D

const RADIUS_SQUARED: float = 6.25 # 2.5 radius

func _ready() -> void:
	var local_inst: BaseController = get_node("/root/Game/World/Players/%d" % multiplayer.get_unique_id())
	if local_inst.type == Server.TYPE.BALDI or local_inst.type == Server.TYPE.PRINCIPAL:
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
