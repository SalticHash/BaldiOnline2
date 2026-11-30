@tool
extends Node3D

@export var front_material: Material :
	set(v):
		front_material = v
		updated()
@export var back_material: Material :
	set(v):
		back_material = v
		updated()

func _ready() -> void:
	updated()

func updated():
	if !is_node_ready(): return
	$Front.set_surface_override_material(0, front_material)
	$Back.set_surface_override_material(0, back_material)
