extends BaseController


var knock_time: float = 0.0
const SPEED_WALK: float = 2.6

var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	
	super(delta)
	
	if knock_time > 0.0:
		knock_time -= delta
		if knock_time <= 0.0: 
			knocked_door.open_door(self)
			
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity = Vector3(direction.x * SPEED_WALK, velocity.y, direction.z * SPEED_WALK)
	if jumping_rope or knock_time > 0.0:
		velocity.x = 0
		velocity.z = 0
	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)

var interactions: Array[StringName] = [&"door"]
func _process(delta: float) -> void:
	if multiplayer.get_unique_id() != id: return
	super(delta)
	$UI.show()
	
	if knock_time > 0.0:
		$UI/Hand.hide()
		return
	var obj = $Camera/InteractRay.get_collider()
	if obj and obj.is_in_group("interact"):
		var interact_id = obj.get_meta(&"interact_id")
		if interact_id in interactions: $UI/Hand.show()
		else: $UI/Hand.hide()

		if Input.is_action_just_pressed("click"):
			interacted.rpc_id(1)
	else: $UI/Hand.hide()

@rpc("any_peer", "call_local", "reliable")
func interacted():
	if knock_time > 0.0: return
	var obj = $Camera/InteractRay.get_collider()
	if (!obj or !obj.is_in_group("interact")): return
	var interact_id = obj.get_meta(&"interact_id")
	match interact_id:
		&"door": open_door(obj)

var knocked_door: Node3D = null
func open_door(door) -> void:
	var a1 = door.rotation.y
	var a2 = rotation.y
	if (door.door_front == "faculty" or door.door_back == "faculty") and !door.open:
		var dot = Vector2.from_angle(a1).dot(Vector2.from_angle(a2))
		var facing: String = door.door_front if dot > 0.0 else door.door_back
		if facing == "faculty":
			play_sound.rpc("knock")
			knock_time = 3.0
			knocked_door = door
		else:
			door.open_door(self)
	else:
		door.open_door(self)
		

@rpc("authority", "call_local", "reliable")
func play_sound(sound):
	$Sounds.get_node(sound).play()
