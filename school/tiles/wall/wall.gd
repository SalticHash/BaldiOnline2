@tool
extends StaticBody3D

@export var front_texture: Texture :
	set(v):
		front_texture = v
		updated()
@export var back_texture: Texture :
	set(v):
		back_texture = v
		updated()

func _ready() -> void:
	updated()
	
@export var poster_able: bool = true
var can_poster: bool = false
@export var crash_game: bool = false
func updated():
	if !is_node_ready(): return
	
	if !Engine.is_editor_hint():
		if front_texture is PlaceholderTexture2D: front_texture = null
		if back_texture is PlaceholderTexture2D: back_texture = null
	MeshHelper.set_face_albedo($Mesh, front_texture, back_texture)
	
	can_poster = (front_texture != null and back_texture != null) and !portal_open and poster_able

var portal_open: bool = false
func open_portal():
	if !is_multiplayer_authority(): return
	if portal_open: return
	open_portal_client.rpc()

@rpc("authority", "call_local", "reliable")
func open_portal_client():
	portal_open = true
	MeshHelper.set_params($Mesh, &"use_mask", true, &"use_overlay", true)
	$Collision.set_deferred("disabled", true)
	if crash_game:
		$Crash.play()
		await get_tree().create_timer(5.0).timeout
		get_tree().quit()
