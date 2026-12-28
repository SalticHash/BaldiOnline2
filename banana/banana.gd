extends CharacterBody3D


const SPEED = 5.0
const JUMP_VELOCITY = 4.5
var bounces: int = 10
func _ready() -> void:
	if !is_multiplayer_authority(): return
	global_position.y = 0.35
	bounces = randi_range(10, 12)
	$PlayerArea.body_exited.connect(_body_exited)
	$Disappear.timeout.connect(disappear)

var landed: bool = false
var slipped: bool = false
var target: BaseController = null
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	if global_position.y > 0.0 or !landed:
		velocity.y -= 4.0 * delta
		move_and_slide()
		if global_position.y <= 0.0:
			landed = true
			play_sound.rpc("Sput")
		return
	
	
	if $SweepArea.has_overlapping_areas():
		disappear()
		var sweep = $SweepArea.get_overlapping_areas()[0].get_parent()
		sweep.add_points(50)
		sweep.cleaned.rpc_id(sweep.id)
	
	if !slipped:
		velocity = velocity.lerp(Vector3.ZERO, delta * 5.0)
	if !used_up and $PlayerArea.has_overlapping_bodies() and !erase:
		_body_entered($PlayerArea.get_overlapping_bodies()[0])
	global_position.y = 0.0
	velocity.y = 0.0
	
	var collision = move_and_collide(velocity * delta)
	if collision:
		var before_bounce = velocity
		velocity = velocity.bounce(collision.get_normal())
		if !velocity.is_equal_approx(before_bounce) and slipped:
			bounces -= 1
			var dot = collision.get_normal().dot(velocity.normalized())
			if bounces == 0 or abs(dot) > 0.95:
				use()
			else: play_sound.rpc("Sput")

func _process(_delta: float) -> void:
	if slipped:
		if !$Loop.playing: $Loop.play()
	else: $Loop.stop()

@rpc("authority", "call_local", "reliable")
func play_sound(n: String):
	get_node(n).play()
@rpc("authority", "call_local", "reliable")
func change_color():
	$Sprite.modulate = Color.DARK_GRAY

var combine_id: int = -1
var modify_id: int = -1
func _body_entered(body: Node3D) -> void:
	if erase: return
	if used_up: return
	if !landed: return
	if body.velocity.length_squared() < 4.0:
		var dir = body.velocity.normalized()
		if dir.is_equal_approx(Vector3.ZERO): dir = global_basis * Vector3.FORWARD
		velocity = dir * 2.0
	else:
		velocity = body.velocity
	used_up = true
	target = body
	slipped = true
	global_position = body.global_position
	play_sound.rpc("Slip")
	combine_id = body.add_combine_modifier(self)
	modify_id = body.add_movement_modifier(0.0)


func _body_exited(body: Node3D) -> void:
	if body != target: return
	use()

var used_up: bool = false
var erase: bool = false
func use():
	if erase: return
	if target and target.is_inside_tree():
		target.remove_combine_modifier(combine_id)
		target.remove_movement_modifier(modify_id)
	erase = true
	slipped = false
	target = null
	play_sound.rpc("Slip")
	change_color.rpc()
	if get_tree().get_node_count_in_group("sweep") == 0:
		$Disappear.start()

func disappear():
	if !erase: use()
	queue_free()
