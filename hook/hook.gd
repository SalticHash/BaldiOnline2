extends Area3D
const SPEED = 8.0
const break_speed = 14.0
var speed = SPEED
var hit: bool = false
var player: BaseController = null
var combiner_id: int = -1

var velocity: Vector3 = Vector3.ZERO
var origin: Vector3 = Vector3.ZERO
var player_position: Vector3 = Vector3.ZERO

var target_pos: Vector3 = Vector3.ZERO
var target_normal: Vector3 = Vector3.ZERO
var target_dist: float = 0.0
var progress: float = 0.0
var found_target: bool = false
func _ready() -> void:
	if !is_multiplayer_authority(): return
	await get_tree().physics_frame
	



func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	if dis: return
	if !found_target:
		global_position += delta * speed * (global_basis * Vector3.FORWARD)
		if !$Ray.is_colliding(): return
		found_target = true
		origin = global_position
		target_pos = $Ray.get_collision_point()
		target_pos.y = 0.0
		target_dist = target_pos.distance_to(global_position)
		target_normal = $Ray.get_collision_normal()
		
	player_position = player.global_position
	if !hit:
		progress += delta * speed
		if progress > target_dist:
			progress = target_dist - 0.1
			on_hit()
		global_position = origin.lerp(target_pos, progress / target_dist)
		return
	
	velocity = player_position.direction_to(global_position) * speed
	speed += delta
	if speed > break_speed:
		disappear(true)
	if player_position.distance_squared_to(global_position) < 0.09:
		disappear()

func _process(_delta: float) -> void:
	var _origin = player_position + Vector3(0, 0.2, 0)
	var _target = $Sprite.global_position
	$Line.mesh.size.z = _origin.distance_to(_target) - 0.01
	$Line.look_at_from_position(_origin , _target)
	$Line.position += $Line.global_basis * Vector3.FORWARD * $Line.mesh.size.z / 2.0
	if hit:
		$Whosh.pitch_scale = remap(speed, SPEED, break_speed, 1.0, 2.0)
		if !$Whosh.playing: $Whosh.play()
	else:
		$Whosh.stop()

func on_hit() -> void:
	if hit: return
	hit = true
	splat.rpc()
	combiner_id = player.add_combine_modifier(self)

@rpc("authority", "call_local", "reliable")
func splat():
	$Splat.play()

@rpc("authority", "call_local", "reliable")
func break_sound():
	hide()
	$Break.play()


var dis: bool = false
func disappear(do_break: bool = false):
	if dis: return
	player.remove_combine_modifier(combiner_id)
	dis = true
	hit = false
	if do_break:
		break_sound.rpc()
		await $Break.finished
	queue_free()
