@tool
extends Area3D
class_name ITEM

enum Type {
	NONE,
	QUARTER,
	BSODA,
	DIET,
	ZESTY,
	LOCK,
	GLOVE,
	ANTI_HEARING_TAPE,
	APPLE,
	ALARM_CLOCK,
	SCISSORS, #10
	
	LOST_BOOK,
	LOST_CARDS,
	LOST_CONTROLLER,
	LOST_FIGURE,
	LOST_FLOPPY,
	LOST_MARKER,
	LOST_PLUSH,
	LOST_PUPPET,
	LOST_TAPE,
	LOST_TRAIN,
}

@export var present: bool = false
@export var storage_slot: bool = false
@export var item_id: int = 1 :
	set(value):
		item_id = value
		var lost_i = item_id > Server.MAX_ITEM
		var rid = item_id - (Server.MAX_ITEM + 1) if lost_i else item_id
		$Sprite.animation = ("l" if lost_i else "") + str(rid)
		type = Type.keys()[item_id]
## Read-only for dev purposes
@export var type: String
func _ready() -> void:
	if Engine.is_editor_hint(): return
	if storage_slot: return
	if present:
		item_id = randi_range(1, Server.MAX_ITEM)
		$Sprite.animation = "present"
		

var time: float = 0.0
func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	time += delta
	$Sprite.position.y = sin(time * 5.0) / 20.0
	$Collision.disabled = !visible

@rpc("any_peer", "call_local", "reliable")
func pickup(cursor_pos: int = -1) -> void:
	if !visible: return
	
	if !is_multiplayer_authority():
		push_error("Not received by authority")
		return
	var sender_id = multiplayer.get_remote_sender_id()
	var player_type = Server.get_id_type(sender_id) as Server.TYPE
	var sender_inst = Server.get_id_instance(sender_id)
	var item_dist = sender_inst.global_position.distance_squared_to(global_position)
	if item_dist > sender_inst.reach_squared():
		push_error("Unreachable item picked up")
		return
	if player_type == Server.TYPE.STUDENT:
		sender_inst.got_item()
		hide()
		return
	if player_type != Server.TYPE.PLAYER and player_type != Server.TYPE.STUDENT:
		push_error("Non player or student picked up")
		return
	var inv = sender_inst.inventory
	if storage_slot:
		var held_item = inv[cursor_pos]
		inv[cursor_pos] = item_id
		item_id = held_item
		return
	
	if inv[cursor_pos] != 0:
		for i in range(inv.size()):
			if inv[i] != 0: continue
			cursor_pos = i
			break
	if inv[cursor_pos] == 0:
		inv[cursor_pos] = item_id
		hide()
	else:
		var held_item = inv[cursor_pos]
		inv[cursor_pos] = item_id
		item_id = held_item
		
