extends BaseController

@export var skin: int = 0

var accelerating: bool = false
const WALK_SPEED: float = 1.0
const MAX_SPEED: float = 10.0
const ACCEL: float = 1.5
const DECEL: float = 3.0
const TURN_SPEED: float = 0.39269908169872414 # 22.5
var speed: float = 0.0

func _enter_tree() -> void:
	super()
	$OwnerSync.set_visibility_for(id, true)

func _ready() -> void:
	if !is_multiplayer_authority(): return


var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	
	super(delta)
	
 
	rotation.y += -TURN_SPEED * delta * input_dir.x
	if input_dir.y < 0.0 or accelerating:
		var max_speed = MAX_SPEED if accelerating else WALK_SPEED
		speed = move_toward(speed, max_speed, ACCEL * delta)
	elif input_dir.y > 0.0:
		speed = move_toward(speed, 0.0, DECEL)
	else:
		speed = move_toward(speed, 0.0, ACCEL * delta)
 
	var direction := (-transform.basis.z).normalized()
	velocity = Vector3(direction.x * speed, velocity.y, direction.z * speed)


	if jumping_rope:
		velocity.x = 0
		velocity.z = 0

	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)


var interactions: Array[StringName] = []
func _process(delta: float) -> void:
	$Motor.pitch_scale = 1.0 + speed / 5.0
	if multiplayer.get_unique_id() != id: return
	super(delta)
	$UI.show()
	
	var obj = $Camera/InteractRay.get_collider()
	if obj and obj.is_in_group("interact"):
		var interact_id = obj.get_meta(&"interact_id")
		if interact_id in interactions: $UI/Hand.show()
		else: $UI/Hand.hide()

		if Input.is_action_just_pressed("click"):
			interacted.rpc(1)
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
