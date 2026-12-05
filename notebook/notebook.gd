extends Area3D

@export var color: int = 0
func _ready() -> void:
	$Sprite.play(str(color))

var time: float = 0.0
func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	$Collision.disabled = !visible
	time += delta
	$Sprite.position.y = sin(time * 5.0) / 20.0
	$Collision.disabled = !visible

@rpc("any_peer", "call_local", "reliable")
func pickup() -> void:
	if !visible: return
	
	if !is_multiplayer_authority():
		push_error("Not received by authority")
		return
	var sender_id = multiplayer.get_remote_sender_id()
	var is_player = Server.get_id_type(sender_id) == Server.TYPE.PLAYER
	var sender_inst = Server.get_id_instance(sender_id)
	var item_dist = sender_inst.global_position.distance_squared_to(global_position)
	if item_dist > sender_inst.reach_squared():
		push_error("Unreachable notebook picked up")
		return
	if !is_player:
		push_error("Non player picked up notebook")
		return
	Server.notebooks += 1

	hide()
