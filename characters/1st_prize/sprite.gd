extends Sprite3D

var cut: bool = false
var spin_speed: float = 3.9269908169872414 # 225rad/s
func _process(delta: float) -> void:
	if cut: rotation.y += spin_speed * delta
	var cam = get_viewport().get_camera_3d()
	if !cam: return
	var cam_pos = cam.global_position
	var direction = global_position - cam_pos
	var current_cam_angle = atan2(direction.x, direction.z)
	var effective_angle = -global_rotation.y + current_cam_angle
	var a: float = wrapf(effective_angle, 0.0, TAU)
	var angle: int = snappedi(remap(a, 0.0, TAU, 0.0, 15.0), 1)
	
	frame = angle
