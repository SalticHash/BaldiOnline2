extends BaseController


var knock_time: float = 0.0
const SPEED_WALK: float = 2.6

func _ready() -> void:
	if !is_multiplayer_authority(): return
	$Area.body_entered.connect(send_to_detention)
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
		

@onready var detention_doors: Array[NodePath] = get_node("/root/Game/World/Map").get_child(0).dentention_doors
@rpc("authority", "call_local", "reliable")
func play_sound(sound: String, slug: String = ""):
	if sound == "detention_time":
		var player: AudioStreamPlayer3D = $Sounds/detention_time
		var preloader: ResourcePreloader = $Sounds/detention_time/ResourcePreloader
		var stream = preloader.get_resource("PRI_" + slug)
		player.stream = stream
		player.play()
		return
	$Sounds.get_node(sound).play()

var detention: bool = false
func send_to_detention(character: BaseController) -> void:
	if character == self or character.type == Server.TYPE.PRINCIPAL or detention: return
	detention = true
	
	character.go_to_detention()
	real_detention_duration = max(detention_time, character.real_detention_duration)
	detention_time = real_detention_duration
	for n: NodePath in detention_doors:
		var door: Node3D = get_node("/root/Game/World/Map").get_child(0).get_node(n)
		door.lock(real_detention_duration)
	
	global_position = principal_detention_pos
	sent_to_detention.rpc_id(id)
	play_sound.rpc("detention_time", str(character.detention_duration))
	await get_tree().create_timer(2.0).timeout
	play_sound.rpc("detention")
	await get_tree().create_timer(1.86).timeout
	play_sound.rpc("scold" + str(randi_range(1, 4)))
	detention = false

@rpc("authority", "call_local", "reliable")
func sent_to_detention():
	look_at_from_position(principal_detention_pos, detention_pos)
	rotation.z = 0.0
	rotation.x = 0.0

func call_whistle(_pos: Vector3):
	play_sound.rpc("coming")
	pass
