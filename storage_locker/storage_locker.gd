extends Node3D

var open: bool = false

# Request current locker state and connects timer if on authority
func _ready() -> void:
	request_state.rpc_id(1)

func _process(_delta: float) -> void:
	if !is_multiplayer_authority(): return
	if !open: return
	var closest = Server.get_closest(Server.TYPE.PLAYER, global_position)
	if closest[1] > Server.get_player_reach():
		Server.alert_baldi(78, closest[0], $SP.global_position)
		change_state.rpc(false)
	else:
		closest[0].guilt_time = 1.0
		closest[0].guilt_reason = BaseController.GUILT_REASON.LOCKERS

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
	open = state
	
	
	$StorageLockerClosed.visible = !state
	$StorageLockerOpen.visible = state
	$Collision.set_deferred("disabled", state)
	$OpenCollision.set_deferred("disabled", !state)
	if state == false:
		if !request: $CloseSound.play()
	if state == true:
		if !request: $OpenSound.play()

# Anyone can try and toggle the locker
@rpc("any_peer", "call_local", "reliable")
func toggle_locker(character: BaseController):
	if !is_multiplayer_authority():
		push_error("OPEN DOOR REQUEST should be to AUTHORITY ONLY")
		return
	var is_player = character.type == Server.TYPE.PLAYER
	if !is_player: return
	
	
	if open: Server.alert_baldi(78, character, $SP.global_position)
	change_state.rpc(!open)
