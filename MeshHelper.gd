@tool
extends Node

func set_params(mesh: MeshInstance3D, ...args: Array) -> void:
	var mat1: ShaderMaterial = mesh.get_surface_override_material(0)
	var mat2: ShaderMaterial = mesh.get_surface_override_material(1)
	for i in range(0, args.size(), 2):
		var param = args[i]
		var value = args[i + 1]
		mat1.set_shader_parameter(param, value)
		mat2.set_shader_parameter(param, value)

func set_face_params(mesh: MeshInstance3D, surface: int, ...args: Array) -> void:
	var mat: ShaderMaterial = mesh.get_surface_override_material(surface)
	for i in range(0, args.size(), 2):
		var param = args[i]
		var value = args[i + 1]
		mat.set_shader_parameter(param, value)

func set_face_albedo(mesh: MeshInstance3D, front: Texture, back: Texture) -> void:
	var mat1: ShaderMaterial = mesh.get_surface_override_material(0)
	var mat2: ShaderMaterial = mesh.get_surface_override_material(1)
	mat1.set_shader_parameter("albedo", front)
	mat2.set_shader_parameter("albedo", back)
