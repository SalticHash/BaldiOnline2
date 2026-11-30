@tool
extends Node3D

@warning_ignore("unused_private_class_variable")
@export_tool_button("Fix materials") var _fix = fix

func fix():
	for b in get_children():
		if b is not MeshInstance3D: continue
		b.set_surface_override_material(0, b.material_override)
