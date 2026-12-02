@tool
extends StaticBody3D



@export_enum("green", "wood") var type: String = "green" :
	set(v):
		type = v
		updated()
@export var front_texture: Texture :
	set(v):
		front_texture = v
		updated()
@export var back_texture: Texture :
	set(v):
		back_texture = v
		updated()
@export var sweep_path: Path3D = null

@export_group("Textures")
@export var wood_mask: Texture2D
@export var green_mask: Texture2D
@export var wood: Texture2D
@export var green: Texture2D
@export var wood_broken: Texture2D
@export var green_broken: Texture2D

func updated():
	if !is_node_ready(): return
	var mask = green_mask if type == "green" else wood_mask
	var overlay = (green_broken if type == "green" else wood_broken) if broken else (green if type == "green" else wood)
	MeshHelper.set_face_albedo($Mesh, front_texture, back_texture)
	MeshHelper.set_params($Mesh,
		&"use_overlay", true, &"overlay", overlay,
		&"use_mask", true, &"mask", mask,
	)

var broken: bool = false
func _ready() -> void:
	updated()
	if Engine.is_editor_hint(): return
	update_state(false)

@rpc("authority", "call_local", "reliable")
func update_state(broken_state: bool, lower: bool = false):
	broken = broken_state
	updated()
	$Collision.set_deferred(&"disabled", broken)
	if broken == true:
		if lower: $GlassBreak.volume_db = -20
		$GlassBreak.play()

func break_window(lower: bool = false):
	if !is_multiplayer_authority(): return
	if broken: return
	broken = true
	if sweep_path: sweep_path.show()
	update_state.rpc(true, lower)
