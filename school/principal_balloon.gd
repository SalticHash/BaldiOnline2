extends Sprite3D



func _ready() -> void:
	if !is_multiplayer_authority(): return
	change_dir(true)

var progress: float = 0.0
var last_position: Vector3 = Vector3.ZERO
var target_position: Vector3 = Vector3.ZERO
var speed: float = 0.025
var dist: float = 0.0
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	if !is_visible_in_tree(): return
	if progress >= dist: change_dir()
	progress += speed * delta
	global_position = last_position.lerp(target_position, min(progress / dist, 1.0))


func change_dir(set_instant: bool = false):
	var c: CollisionShape3D = get_node("../../Collision")
	var c_pos = c.global_position
	var c_size = c.shape.size / 2.0
	
	var random_target = Vector3(
		c_pos.x + randf_range(-c_size.x, c_size.x),
		0.0, c_pos.z + randf_range(-c_size.z, c_size.z)
	)
	set_target.rpc(
		random_target if set_instant else global_position,
		random_target,
		last_position.distance_to(target_position)
	)

@rpc("authority", "call_local", "reliable")
func set_target(last: Vector3, target: Vector3, d: float) -> void:
	last_position = last
	target_position = target
	dist = d
	progress = 0.0
