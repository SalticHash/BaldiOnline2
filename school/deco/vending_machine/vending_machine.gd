@tool
extends StaticBody3D


# Materials
@export var infinite_uses: bool = false
@export_enum("bsoda", "zesty", "diet") var type: String = "bsoda" :
	set(v):
		type = v
		updated()
@export var crazy: bool = false :
	set(v):
		crazy = v
		updated()

func face(mat: StringName) -> void:
	$SodaMachine.set_surface_override_material(1, $Mat.get_resource(mat))

func updated():
	if crazy:
		if type == "diet": type = "bsoda"
		face("bsoda_crazy" if type == "bsoda" else "zesty_crazy")
		uses = 10
		return
	match type:
		"bsoda": face("bsoda")
		"zesty": face("zesty")
		"diet": face("diet")

var uses: int = 1
func _ready() -> void:
	updated()

func use() -> void:
	if !is_multiplayer_authority(): return
	if uses <= 0: return
	if !infinite_uses: uses -= 1
	use_sound.rpc()
	if uses == 0:
		used_up.rpc()

@rpc("authority", "call_local", "reliable")
func used_up() -> void:
	match type:
		"bsoda": face("bsoda_out")
		"zesty": face("zesty_out")
		"diet": face("diet_out")

@rpc("authority", "call_local", "reliable")
func use_sound() -> void:
	$Sound.play()

func get_item_id() -> int:
	if crazy: return ITEM.get_random_id(0.15)
	match type:
		"bsoda": return ITEM.Type.BSODA
		"diet": return ITEM.Type.DIET
		"zesty": return ITEM.Type.ZESTY
	return 0
