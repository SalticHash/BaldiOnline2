extends BaseController


var knock_time: float = 0.0
const SPEED_WALK: float = 2.6
const SPEED_WHISTLE: float = 8.0
var targets: Array[BaseController] = []
func _ready() -> void:
	if !is_multiplayer_authority(): return
	$Area.body_entered.connect(send_to_detention)

var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	
	
	if knock_time > 0.0:
		knock_time -= delta
		if knock_time <= 0.0: 
			knocked_door.open_door(self)
	
	if whistle_time > 0.0:
		whistle_time -= delta
		if whistle_time <= 0.0:
			lost_whistle_target()
			return
		if global_position.distance_squared_to(whistle_target) < 1.0:
			get_whistle_target()
			
	if !detention and whistle_time <= 0.0: find_guilty()
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	var speed = SPEED_WHISTLE if whistle_time > 0.0 else SPEED_WALK
	velocity = Vector3(direction.x * speed, velocity.y, direction.z * speed)
	if jumping_rope or knock_time > 0.0:
		velocity.x = 0
		velocity.z = 0
	move_and_modify()

func find_guilty() -> void:
	var visibles = scan_visible_characters()
	for c: BaseController in visibles:
		if c.guilt_time > 0.0 and !c.in_principal_office:
			say_sentence(c.guilt_reason)
			targets.append(c)
			add_points(10)
			mark_guilty.rpc_id(id, c.get_path())
			c.sentenced = true
			return

@rpc("authority", "call_local", "reliable")
func mark_guilty(c: NodePath):
	var node_c = get_node(c)
	var pos = node_c.global_position
	look_at(pos)
	rotation.x = 0.0
	rotation.z = 0.0
	node_c.get_node("Sprite").modulate = Color.RED
	node_c.get_node("NameLabel").show()
	node_c.get_node("NameLabel").text = "<TARGET>"
	$Boink.play()

var character_mask: Dictionary[Server.TYPE, int] = {
	Server.TYPE.PLAYER: 3 + int(pow(2, 9)),
	Server.TYPE.STUDENT: 3 + int(pow(2, 11)),
	Server.TYPE.PLAYTIME: 3 + int(pow(2, 12)),
	Server.TYPE.FIRST_PRIZE: 3 + int(pow(2, 14)),
	Server.TYPE.ARTS_AND_CRAFTERS: 3 + int(pow(2, 15)),
	Server.TYPE.BEANS: 3 + int(pow(2, 17)),
} 
@export_flags_3d_physics var guilt_ray_mask: int = 0
func scan_visible_characters() -> Array[BaseController]:
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var params := PhysicsRayQueryParameters3D.new()
	params.from = global_position + Vector3(0, 0.5, 0)
	var exclude = get_tree().get_nodes_in_group("window").map(func(v): return v.get_rid())
	exclude.append(get_rid())
	params.exclude = exclude
	params.hit_from_inside = true
	
	var characters = get_node("/root/Game/World/Players").get_children()
	var visible_characters: Array[BaseController]
	for c: BaseController in characters:
		if c == self or !character_mask.has(c.type): continue
		if !c.visible: continue
		if targets.has(c): continue
		if c.type == Server.TYPE.PLAYER and c.faculty_time > 0.0: continue
		if Server.fog:
			var d2 = c.global_position.distance_squared_to(global_position)
			if d2 > Server.FOG_RANGE: continue
		params.collision_mask = character_mask[c.type]
		params.to = c.global_position + Vector3(0, 0.5, 0)
		var dict: Dictionary = space_state.intersect_ray(params)
		if dict.get("collider") == c:
			visible_characters.append(c)
	return visible_characters

var interactions: Array[StringName] = [&"door"]
func _process(delta: float) -> void:
	super(delta)
	if multiplayer.get_unique_id() != id:
		var inst = Server.get_id_instance(multiplayer.get_unique_id())
		if !inst: return
		$Sprite.play("arm_up" if inst.sentenced else "arm_down")
		return
	$UI.show()
	
	$Status.update_gauge("whistle", whistle_time)
	$UI/Call.visible = whistle_time > 0.0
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
	if targets.size() > 0 or whistle_time > 0.0:
		door.open_door(self)
		return
	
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
		

func say_sentence(g: GUILT_REASON):
	match g:
		GUILT_REASON.NONE: return
		GUILT_REASON.TIME_OUT: play_sound.rpc("after_hours")
		GUILT_REASON.WALLS: play_sound.rpc("walls")
		GUILT_REASON.FACULTY: play_sound.rpc("faculty")
		GUILT_REASON.RUN: play_sound.rpc("run")
		GUILT_REASON.LOCKERS: play_sound.rpc("locker")
		GUILT_REASON.DRINK: play_sound.rpc("drink")
		GUILT_REASON.FACULTY: play_sound.rpc("faculty")
		GUILT_REASON.ESCAPE: play_sound.rpc("escape")
		GUILT_REASON.EAT: play_sound.rpc("eat")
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
	if character == self or character.type == Server.TYPE.PRINCIPAL or detention or whistle_time > 0.0: return
	if !targets.has(character): return
	targets.erase(character)
	detention = true
	add_points(40)
	character.go_to_detention()
	real_detention_duration = max(detention_time, character.real_detention_duration)
	detention_time = real_detention_duration
	for n: NodePath in detention_doors:
		var door: Node3D = get_node("/root/Game/World/Map").get_child(0).get_node(n)
		door.lock(real_detention_duration)
	
	global_position = principal_detention_pos
	sent_to_detention.rpc_id(id, character.get_path())
	play_sound.rpc("detention_time", str(character.detention_duration))
	await get_tree().create_timer(2.0).timeout
	play_sound.rpc("detention")
	await get_tree().create_timer(1.86).timeout
	play_sound.rpc("scold" + str(randi_range(1, 4)))
	detention = false

@rpc("authority", "call_local", "reliable")
func sent_to_detention(c: NodePath):
	var node_c = get_node(c)
	node_c.get_node("Sprite").modulate = Color.WHITE
	node_c.get_node("NameLabel").hide()
	rotation = principal_detention_node.rotation

var whistle_target: Vector3 = Vector3.ZERO
var whistle_time: float = 0.0
const WHISTLE_TIME: float = 30.0
func call_whistle(pos: Vector3):
	whistle_time = WHISTLE_TIME
	play_sound.rpc("coming")
	spawn_highlight.rpc_id(id, pos)
	whistle_target = pos

@onready var player_hightlight = preload("res://characters/baldi/player_highlight.tscn")
@rpc("authority", "call_local", "reliable")
func spawn_highlight(player_position: Vector3):
	if multiplayer.get_unique_id() != id:
		push_error("Spawn highlight invoked for non baldi owner")
		return
	
	var inst = player_hightlight.instantiate()
	inst.position = player_position
	for c in $Highlights.get_children():
		c.queue_free()
	$Highlights.add_child(inst)

	look_at(player_position)
	$Boink.play()
	for c in get_tree().get_nodes_in_group("character"):
		if c == self: continue
		c.hide()
	rotation.x = 0.0
	rotation.z = 0.0

func get_whistle_target() -> void:
	add_points(100)
	whistle_time = 0.0
	remove_targets.rpc_id(id)

func lost_whistle_target() -> void:
	add_points(-100)
	whistle_time = 0.0
	remove_targets.rpc_id(id)
	
@rpc("authority", "call_local", "reliable")
func remove_targets() -> void:
	for c in get_tree().get_nodes_in_group("character"):
		c.show()
	for c in $Highlights.get_children():
		c.queue_free()
