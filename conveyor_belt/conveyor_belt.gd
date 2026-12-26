extends Area3D

@export var speed: float = 1.0
@export var length: int = 1
var velocity: Vector3 = Vector3.ZERO
var combine_modifier_ids: Dictionary[Node3D, int]
func _ready() -> void:
	var mat: ShaderMaterial = $Mesh.get_surface_override_material(0)
	mat.set_shader_parameter(&"len", float(length))
	mat.set_shader_parameter(&"speed", speed)
	$Mesh.mesh.size.y = length
	$Mesh.position.z = -length / 2.0
	$Audio.max_distance = length / 2.0 + 3.0
	if !is_multiplayer_authority(): return
	$Audio.position.z = -length / 2.0
	$Collision.position.z = -length / 2.0
	$Collision.shape.size.z = length
	body_exited.connect(_body_exited)
	body_entered.connect(_body_entered)
	velocity = transform.basis * Vector3.FORWARD * speed


func _body_exited(body: Node3D):
	body.remove_combine_modifier(combine_modifier_ids.get(body, -1))

func _body_entered(body: Node3D) -> void:
	combine_modifier_ids[body] = body.add_combine_modifier(self)
