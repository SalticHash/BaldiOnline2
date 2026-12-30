extends Area3D

var speed = 2
var drip_time = 0.0
var velocity: Vector3 = Vector3.ZERO
var shooter: BaseController = null
@export var diet: bool = false

func _ready() -> void:
	if !is_multiplayer_authority(): return
	body_entered.connect(_body_entered)
	body_exited.connect(_body_exited)
	var direction := (transform.basis * Vector3.FORWARD).normalized()
	velocity = direction * speed

func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	position += velocity * delta
	drip_time += delta
	if drip_time > 1.0:
		drip_time = 0.0
		if diet: Server.add_trash(global_position, &"soda_diet")
		else: Server.add_trash(global_position, &"soda")


func _on_despawn_timeout() -> void:
	if !is_multiplayer_authority(): return
	for body in movement_modifier_ids.keys():
		if !body and !body.is_inside_tree(): continue
		body.remove_movement_modifier(movement_modifier_ids.get(body, -1))
		body.remove_combine_modifier(combine_modifier_ids.get(body, -1))
	queue_free()

var movement_modifier_ids: Dictionary[Node3D, int]
var combine_modifier_ids: Dictionary[Node3D, int]
func _body_exited(body: Node3D):
	if body == shooter: return
	if !is_instance_valid(body): return
	body.remove_movement_modifier(movement_modifier_ids.get(body, -1))
	movement_modifier_ids.erase(body)
	body.remove_combine_modifier(combine_modifier_ids.get(body, -1))
	combine_modifier_ids.erase(body)

func _body_entered(body: Node3D) -> void:
	if body == shooter: return
	movement_modifier_ids[body] = body.add_movement_modifier(0.0)
	combine_modifier_ids[body] = body.add_combine_modifier(self)
