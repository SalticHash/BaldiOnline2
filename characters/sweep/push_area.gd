extends Area3D

@onready var p = get_parent()
@export var sweep_trigger: bool = false
var combine_modifier_ids: Dictionary[Node3D, int]
var movement_modifier_ids: Dictionary[Node3D, int]
func _ready() -> void:
	if !is_multiplayer_authority(): return
	body_exited.connect(_body_exited)
	body_entered.connect(_body_entered)

func _body_exited(body: Node3D):
	if body == p: return
	if body.is_in_group(&"number_balloon"):
		body.override_velocity = null
		return
	body.remove_combine_modifier(combine_modifier_ids.get(body, -1))
	body.remove_movement_modifier(movement_modifier_ids.get(body, -1))

func _body_entered(body: Node3D) -> void:
	if body == p: return
	if body.is_in_group(&"number_balloon"):
		body.override_velocity = p
		return
	if !sweep_trigger: combine_modifier_ids[body] = body.add_combine_modifier(p)
	movement_modifier_ids[body] = body.add_movement_modifier(0.1)
	play_sound.rpc()

@rpc("authority", "call_local", "reliable")
func play_sound():
	$gotta_sweep.play()
