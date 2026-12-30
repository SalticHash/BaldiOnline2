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

	CHALK_ERASER,
	INVISIBILITY_POTION,
	TECHNO_BOOTS,
	KEYS,
	WHISTLE,
	HOOK_1,
	HOOK_2,
	HOOK_3,
	HOOK_4,
	HOOK_5,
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

const item_name: Dictionary[Type, String] = {
	Type.NONE: "Nothing",
	Type.QUARTER: "Quarter",
	Type.BSODA: "BSODA",
	Type.DIET: "Diet BSODA",
	Type.ZESTY: "Energy Flavored Zesty Bar",
	Type.LOCK: "Swinging Door Lock",
	Type.GLOVE: "Super Stretchy Glove",
	Type.ANTI_HEARING_TAPE: "Baldi's Least Favorite Tape",
	Type.APPLE: "An Apple for Baldi",
	Type.ALARM_CLOCK: "Alarm Clock",
	Type.SCISSORS: "Safety Scissors",
	Type.PORTAL_POSTER: "Portal Poster",
	Type.WD40: "WD-NoSquee",
	Type.FACULTY_NAME_TAG: "Faculty Nametag",
	Type.TELEPORTER: "Dangerous Teleporter",

	Type.CHALK_ERASER: "Dirty Chalk Eraser",
	Type.INVISIBILITY_POTION: "Invisibility Elixir",
	Type.TECHNO_BOOTS: "Techno-Boots",
	Type.KEYS: "Principal's Keys",
	Type.WHISTLE: "Principal Whistle",
	Type.HOOK_1: "(1) Grappling Hook",
	Type.HOOK_2: "(2) Grappling Hook",
	Type.HOOK_3: "(3) Grappling Hook",
	Type.HOOK_4: "(4) Grappling Hook",
	Type.HOOK_5: "(5) Grappling Hook",
	Type.BANANA: "'Nana Peel",
	Type.BUS_PASS: "Bus Pass",
	
	Type.LOST_BOOK: "Lost Book",
	Type.LOST_CARDS: "Lost Playing Cards",
	Type.LOST_CONTROLLER: "Lost Controller",
	Type.LOST_FIGURE: "Lost Action Figure",
	Type.LOST_FLOPPY: "Lost Floppy Disk",
	Type.LOST_MARKER: "Lost Marker",
	Type.LOST_PLUSH: "Lost Stuffed Animal",
	Type.LOST_PUPPET: "Lost Hand Puppet",
	Type.LOST_TAPE: "Lost Video Tape",
	Type.LOST_TRAIN: "Lost Toy Train",
}

const RARE = [Type.APPLE, Type.PORTAL_POSTER, Type.TELEPORTER, Type.INVISIBILITY_POTION, Type.HOOK_5]
static func get_rare_id():
	return RARE.pick_random()

const NORMAL = [
	Type.BSODA,
	Type.DIET,
	Type.ZESTY,
	Type.LOCK,
	Type.GLOVE,
	Type.ANTI_HEARING_TAPE,
	Type.ALARM_CLOCK,
	Type.SCISSORS,
	Type.WD40,
	Type.FACULTY_NAME_TAG,
	Type.CHALK_ERASER,
	Type.TECHNO_BOOTS,
	Type.KEYS,
	Type.WHISTLE,
	Type.BANANA,
]
static func get_normal_id(exclude_quarter: bool = false):
	var n = NORMAL.duplicate()
	if !exclude_quarter: n.append(Type.QUARTER)
	return n.pick_random()

static func get_random_id(rare_chance: float):
	return get_normal_id() if randf() > rare_chance else get_rare_id()

const LOST = [
	Type.LOST_BOOK,
	Type.LOST_CARDS,
	Type.LOST_CONTROLLER,
	Type.LOST_FIGURE,
	Type.LOST_FLOPPY,
	Type.LOST_MARKER,
	Type.LOST_PLUSH,
	Type.LOST_PUPPET,
	Type.LOST_TAPE,
	Type.LOST_TRAIN,
]
static func get_lost_id(exclude_id: Type = Type.NONE):
	var n = LOST.duplicate()
	if n.has(exclude_id): n.erase(exclude_id)
	return n.pick_random()

static func is_lost_id(item: Type):
	return LOST.has(item)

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

@export_group("Sell Item")
@export_custom(PROPERTY_HINT_GROUP_ENABLE, "") var sell: bool = false
@export var cost: int = 0


const YTP_VALUES: Array[int] = [25, 50, 100, 250]
func updated():
	if present:
		$Sprite.animation = "present"
	elif ytp:
		$Sprite.animation = "ytp%d" % ytp_value
	else:
		$Sprite.animation = ITEM.Type.keys()[item_id]

func _ready() -> void:
	if Engine.is_editor_hint(): return
	if storage_slot: return
	if lost_spawner:
		hide()
		item_id = Type.NONE
		add_to_group(&"lost_item_spawner")
	if present:
		item_id = get_random_id(0.2)
	if sell:
		$PriceTag.show()
		$PriceTag/Label.text = str(abs(cost))
		if cost <= 0:
			$PriceTag/Label.modulate = Color.GREEN

func spawn_lost_item(t: Type) -> void:
	show()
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
	if sell and character.points < cost: return
	
	if ytp:
		character.add_points(YTP_VALUES[ytp_value])
		hide()
		return
	
	if character.type == Server.TYPE.STUDENT:
		if item_id == character.item: character.got_item(self)
		item_id = Type.NONE
		hide()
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
	if !sell: item_id = held_item
	else:
		if present: item_id = get_random_id(0.2)
		character.add_points(-cost)
	if !storage_slot and item_id == 0: hide()
		
