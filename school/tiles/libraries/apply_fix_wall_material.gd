@tool
extends Node3D

@warning_ignore("unused_private_class_variable")
@export_tool_button("Fix materials") var _fix = fix
@onready var backface = preload("res://school/tiles/textures/BackfaceMaterial.tres")

func fix():
	for b in get_children():
		if b is not MeshInstance3D: continue
		var mat = load("res://school/tiles/textures/wall/%sMaterial.tres" % b.name)
		b.set_surface_override_material(0, mat)
		if b.get_surface_override_material_count() == 2:
			b.set_surface_override_material(1, backface)
