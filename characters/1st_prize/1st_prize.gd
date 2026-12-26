extends BaseController


var accelerating: bool = false
const WALK_SPEED: float = 1.0
const REVERSE_SPEED: float = 0.5
const MAX_SPEED: float = 10.0
const ACCEL: float = 1.5
const DECEL: float = 3.0
const TURN_SPEED: float = 0.39269908169872414 # 22.5
var speed: float = 0.0
var cut_time: float = 0.0

func _ready() -> void:
	if !is_multiplayer_authority(): return


func get_hugged_player() -> BaseController:
	for b: BaseController in $HugArea.get_overlapping_bodies():
		if b.type == Server.TYPE.PLAYER: return b
	return null

var input_dir: Vector2 = Vector2.ZERO
var fraction_points = 0.0
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	
	
	if cut_time > 0.0: cut_time -= delta
	else: controls(delta)


	if jumping_rope or cut_time > 0.0:
		velocity.x = 0
		velocity.z = 0
		speed = 0

	var v = velocity
	
	move_and_modify()
	
	$Wall/Collision.disabled = speed <= 1.1
	for b in $HugArea.get_overlapping_bodies():
		if b.type == Server.TYPE.PLAYER and b.boot_time > 0.0: $Wall.add_collision_exception_with(b)
		else: $Wall.remove_collision_exception_with(b)
	if speed > 1.1:
		fraction_points += delta * 10.0 * floorf($HugArea.get_overlapping_bodies().size())
		if fraction_points > 1.0:
			add_points(floori(fraction_points))
			fraction_points -= floorf(fraction_points)
	else: fraction_points = 0.0

	var dot = -v.normalized().dot(get_wall_normal())
	if speed > 5.0:
		var w = $Camera/InteractRay.get_collider()
		if w and w.is_in_group("window"):
			w.break_window()
			add_points(-10)
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.WALLS
			Server.alert_baldi(120, get_hugged_player())
		if dot > 0.9:
			speed = 0
			play_sound.rpc("bang")
			add_points(-10)
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.WALLS
			Server.alert_baldi(64, get_hugged_player())
	
	if dot > 0.1:
		speed = velocity.length()

func controls(delta: float):
	rotation.y += -TURN_SPEED * delta * input_dir.x
	if input_dir.y < 0.0 or accelerating:
		var max_speed = MAX_SPEED if accelerating else WALK_SPEED
		speed = move_toward(speed, max_speed, ACCEL * delta)
	elif input_dir.y > 0.0:
		var accel = DECEL if speed > 0.0 else ACCEL
		speed = move_toward(speed, -REVERSE_SPEED, accel * delta)
	else:
		speed = move_toward(speed, 0.0, ACCEL * delta)
	
 
	var direction := (-transform.basis.z).normalized()
	velocity = Vector3(direction.x * speed, velocity.y, direction.z * speed)

func cut():
	cut_time = 28.8

var interactions: Array[StringName] = []
func _process(delta: float) -> void:
	super(delta)
	$Sprite.cut = cut_time > 0.0
	if speed < 0.0:
		if !$Reverse.playing: $Reverse.play()
	else:
		$Reverse.stop()
		$Motor.pitch_scale = 1.0 + speed / 5.0
	
	if multiplayer.get_unique_id() != id: return
	$UI.show()
	$UI/Stamina/Bar.value = abs(speed)
	$Status.update_gauge("scissor", cut_time)
	var obj = $Camera/InteractRay.get_collider()
	if obj and obj.is_in_group("interact"):
		var interact_id = obj.get_meta(&"interact_id")
		if interact_id in interactions: $UI/Hand.show()
		else: $UI/Hand.hide()

		#if Input.is_action_just_pressed("click"):
			#interacted.rpc(1)
	else: $UI/Hand.hide()

@rpc("any_peer", "call_local", "reliable")
func interacted():
	var obj = $Camera/InteractRay.get_collider()
	if (!obj or !obj.is_in_group("interact")): return
	var interact_id = obj.get_meta(&"interact_id")
	match interact_id:
		_: return


@rpc("authority", "call_local", "reliable")
func play_sound(sound):
	$Sounds.get_node(sound).play()
