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
func _enter_tree() -> void:
	super()
	$OwnerSync.set_visibility_for(id, true)

func _ready() -> void:
	if !is_multiplayer_authority(): return


var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	
	super(delta)
	
	if cut_time > 0.0: cut_time -= delta
	else: controls(delta)


	if jumping_rope or cut_time > 0.0:
		velocity.x = 0
		velocity.z = 0
		speed = 0

	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	var v = velocity
	
	move_and_slide()
	
	var dot = -v.normalized().dot(get_wall_normal())

	
	$Wall/Collision.disabled = speed <= 1.1
	if speed > 5.0:
		var w = $Camera/InteractRay.get_collider()
		if w and w.is_in_group("window"):
			w.break_window()
		if dot > 0.9:
			speed = 0
			play_sound.rpc("bang")
	
	if dot > 0.1:
		speed = velocity.length()
	global_position.y = max(global_position.y, 0.0)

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
	$Sprite.cut = cut_time > 0.0
	if speed < 0.0:
		if !$Reverse.playing: $Reverse.play()
	else:
		$Reverse.stop()
		$Motor.pitch_scale = 1.0 + speed / 5.0
	
	if multiplayer.get_unique_id() != id: return
	super(delta)
	$UI.show()
	$UI/Stamina/Bar.value = abs(speed)
	$UI/Status.update_gauge("scissor", cut_time)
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
