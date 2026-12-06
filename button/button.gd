@tool
extends Area3D

@export var color: Color = Color.RED :
	set(v):
		color = v
		updated()

signal pressed(id: int)
var is_pressed: bool = false :
	set(v):
		if is_pressed == v: return
		is_pressed = v
		if is_pressed: $Press.play()
		else: $Unpress.play()
		$Mesh.mesh.material.set_shader_parameter(&"pressed", is_pressed)

func updated() -> void:
	if !is_node_ready(): return
	$Mesh.mesh.material.set_shader_parameter(&"color", color)

func _ready() -> void:
	updated()
	if Engine.is_editor_hint(): return
	if !is_multiplayer_authority(): return
	$Timer.timeout.connect(release)

func press(id: int):
	if !is_multiplayer_authority(): return
	is_pressed = true
	pressed.emit(id)
	$Timer.start()

func release():
	is_pressed = false
