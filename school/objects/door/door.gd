@tool
extends Area3D

var open: bool = false
@export_enum("normal", "faculty", "suplies", "wooden", "men", "women", "principal", "mystery", "office", "lab", "safe", "doctor", "stall") var door_front: String = "normal" :
	set(v):
		door_front = v
		updated()
@export_enum("normal", "faculty", "suplies", "wooden", "men", "women", "principal", "mystery", "office", "lab", "safe", "doctor", "stall") var door_back: String = "normal" :
	set(v):
		door_back = v
		updated()
@export var front_texture: Texture :
	set(v):
		front_texture = v
		updated()
@export var back_texture: Texture :
	set(v):
		back_texture = v
		updated()

func updated():
	if !is_node_ready(): return
	MeshHelper.set_face_albedo($Mesh, front_texture, back_texture)
	%Front.animation = door_front + "_close"
	%Back.animation = door_back + "_close"

# Request current door state and connects timer if on authority
func _ready() -> void:
	updated()
	if Engine.is_editor_hint(): return
	request_state.rpc_id(1)
	if is_multiplayer_authority():
		$Timer.timeout.connect(close_door)
		body_entered.connect(_on_body_entered)

# Client requests the current state.
@rpc("any_peer", "call_local", "reliable")
func request_state():
	if !is_multiplayer_authority():
		push_error("REQUEST STATE call should be to AUTHORITY ONLY")
		return
	var sender = multiplayer.get_remote_sender_id()
	change_state.rpc_id(sender, open, true)


# ONLY AUTHORITY can change state
@rpc("authority", "call_local", "reliable")
func change_state(state: bool, request: bool = false):
	var old_state = open
	open = state
	%Collision.set_deferred("disabled", open)
	$DoorFrame.set_deferred("disabled", open)
	
	if state == false:
		if !request: $Sounds/Close.play()
		%Front.play(door_front + "_close")
		%Back.play(door_back + "_close")
	if state == true && old_state == false:
		if !request: $Sounds/Open.play()
		%Front.play(door_front + "_open")
		%Back.play(door_front + "_open")

# Anyone can try and open the door
@rpc("any_peer", "call_local", "reliable")
func open_door(id: int = -1):
	if !is_multiplayer_authority():
		push_error("OPEN DOOR REQUEST should be to AUTHORITY ONLY")
		return
	var sender_id = multiplayer.get_remote_sender_id() if id == -1 else id
	var is_player = Server.get_id_type(sender_id) == Server.TYPE.PLAYER
	var sender_inst = Server.get_id_instance(sender_id)
	var door_dist = sender_inst.global_position.distance_squared_to(global_position)
	if door_dist > sender_inst.reach_squared():
		push_error("Unreachable door opened")
		return
	if is_player and !open:
		Server.alert_baldi(10, sender_inst, $SP.global_position)
	change_state.rpc(true)
	$Timer.start()

# Called when door timer closes (ON SERVER)
func close_door():
	change_state.rpc(false)


func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group(&"baldi") or body.is_in_group(&"sweep"):
		open_door(body.id)
