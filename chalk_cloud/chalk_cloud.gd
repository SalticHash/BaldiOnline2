extends Node3D


func _ready() -> void:
	var local_inst: BaseController = get_node("/root/Game/World/Players/%d" % multiplayer.get_unique_id())
	if local_inst.type == Server.TYPE.BALDI or local_inst.type == Server.TYPE.PRINCIPAL:
		$Particles.emitting = false
		hide()
	$ParticleTimer.timeout.connect(func(): $Particles.emitting = false)
	if !is_multiplayer_authority(): return
	$Timer.timeout.connect(timeout)

func timeout() -> void:
	queue_free()
