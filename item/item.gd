@tool
extends Area3D
class_name ITEM

const MAX: int = int(Type.LOST_BOOK) - 1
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
	SCISSORS,
	PORTAL_POSTER,
	WD40,
	FACULTY_NAME_TAG,
	TELEPORTER,
	# NEW
	CHALK_ERASER,
	INVISIBILITY_POTION,
	TECHNO_BOOTS,
	KEYS,
	WHISTLE,
	HOOK,
	BANANA,
	BUS_PASS,
	
	
	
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

@export var lost_spawner: bool = false
@export var present: bool = false
@export var storage_slot: bool = false
@export var item_id: Type = Type.QUARTER :
	set(value):
		item_id = value
		updated()

@export_group("YTP")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var ytp: bool = false :
	set(value):
		ytp = value
		updated()
@export_range(0, 3) var ytp_value: int = 0 :
	set(value):
		ytp_value = value
		updated()

const YTP_VALUES: Array[int] = [25, 50, 100, 250]
func updated():
	if ytp:
		$Sprite.animation = "ytp%d" % ytp_value
	else:
		var lost_i = item_id > MAX
		var rid = item_id - (MAX + 1) if lost_i else item_id
		$Sprite.animation = ("l" if lost_i else "") + str(rid)

func _ready() -> void:
	if Engine.is_editor_hint(): return
	if storage_slot: return
	if lost_spawner:
		item_id = Type.NONE
		add_to_group(&"lost_item_spawner")
	if present:
		item_id = randi_range(1, MAX) as Type
		$Sprite.animation = "present"

func spawn_lost_item(t: Type) -> void:
	print(name)
	item_id = t
	respawn_effect()

@rpc("authority", "call_local", "reliable")
func respawn_effect() -> void:
	$RespawnSound.play()

var time: float = 0.0
func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	time += delta
	$Sprite.position.y = sin(time * 5.0) / 20.0
	$Collision.disabled = !visible


func pickup(character: BaseController) -> void:
	if !visible: return
	if !is_multiplayer_authority(): return
	
	if ytp:
		character.add_points(YTP_VALUES[ytp_value])
		hide()
		return
	
	if character.type == Server.TYPE.STUDENT:
		if item_id == character.item: character.got_item(self)
		item_id = Type.NONE
		return
	if character.type != Server.TYPE.PLAYER: return

	var inv: Array = character.inventory
	var cursor_pos = character.cursor_pos
	
	# Holding something and free space? Place it there instead of swap
	if inv[cursor_pos] != 0 and item_id != 0:
		for i in range(inv.size()):
			if inv[i] != 0: continue
			cursor_pos = i
			break
	
	var held_item = inv[cursor_pos]
	if lost_spawner and held_item != 0: return
	inv[cursor_pos] = item_id
	item_id = held_item
	if !storage_slot and !lost_spawner and item_id == 0: hide()
		
