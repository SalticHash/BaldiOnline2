extends StaticBody3D

@onready var wood_mesh = preload("res://window/wood_mesh.tres")
@onready var green_mesh = preload("res://window/green_mesh.tres")
@export_enum("normal", "faculty") var window_front: String = "normal"
@export_enum("normal", "faculty") var window_back: String = "normal"

@export var front_material: Material
@export var back_material: Material
@export var sweep_path: Path3D = null

var broken: bool = false
func _ready() -> void:
	$Mesh/Front.mesh = green_mesh if window_front == "normal" else wood_mesh
	$Mesh/Front.material_override = front_material
	
	$Mesh/Back.mesh = green_mesh if window_back == "normal" else wood_mesh
	$Mesh/Back.material_override = back_material
	update_state(false)
	break_window()

@rpc("authority", "call_local", "reliable")
func update_state(broken_state: bool):
	var state = "_broken" if broken_state else "_normal"
	$Sprites/Front.animation = window_front + state
	$Sprites/Back.animation = window_back + state
	$Collision.set_deferred(&"disabled", true)
	if broken_state == true:
		$GlassBreak.play()

func break_window():
	if !is_multiplayer_authority(): return
	if broken: return
	broken = true
	if sweep_path: sweep_path.show()
	update_state.rpc(true)
