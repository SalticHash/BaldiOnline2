extends BaseController


	#[SerializeField]
	#private float angerTime = 1f;
#
	#[SerializeField]
	#private float normSpeed = 50f;
#
	#[SerializeField]
	#private float angryAccel = 10f;
#
	#[SerializeField]
	#private float angryMaxSpeed = 1000f;
#
	#[SerializeField]
	#private float attackSpinSpeed = 10f;
#
	#[SerializeField]
	#private float attackSpinAccel = 25f;
#
	#[SerializeField]
	#private float attackTime = 5f;
const SPEED_WALK: float = 5.0

var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity = Vector3(direction.x * SPEED_WALK, velocity.y, direction.z * SPEED_WALK)
	if jumping_rope:
		velocity.x = 0
		velocity.z = 0
	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	elif gum_time > 0.0: velocity *= 0.25
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)


func _process(delta: float) -> void:
	super(delta)
	if multiplayer.get_unique_id() != id: return
	$UI.show()
