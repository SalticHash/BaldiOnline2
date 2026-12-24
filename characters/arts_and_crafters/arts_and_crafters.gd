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

func _ready() -> void:
	if !is_multiplayer_authority(): return
	add_points(1000)
func scan_visible_characters() -> Array[BaseController]:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.new()
	params.from = global_position + Vector3(0, 0.5, 0)
	var exclude = get_tree().get_nodes_in_group("window").map(func(v): return v.get_rid())
	exclude.append(get_rid())
	params.exclude = exclude
	params.hit_from_inside = true
	params.collision_mask = 3 + int(pow(2, 8))
	
	var characters = get_node("/root/Game/World/Players").get_children()
	var visible_characters: Array[BaseController]
	for c: BaseController in characters:
		if c == self: continue
		if !c.visible: continue
		if Server.fog:
			var d2 = c.global_position.distance_squared_to(global_position)
			if d2 > Server.FOG_RANGE: continue
		params.to = c.global_position + Vector3(0, 0.5, 0)
		var dict: Dictionary = space_state.intersect_ray(params)
		if dict.get("collider") == c:
			visible_characters.append(c)
	return visible_characters

var input_dir: Vector2 = Vector2.ZERO
var fract: float = 0.0
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	if scan_visible_characters().size() > 0:
		fract += delta * 100.0
		if fract > 1.0:
			add_points(-int(fract))
			fract -= floori(fract)
	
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
