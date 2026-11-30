extends Area3D

@onready var p = get_parent()
@export var sweep_trigger: bool = false
func _ready() -> void:
	if !is_multiplayer_authority(): return
	body_exited.connect(_body_exited)
	body_entered.connect(_body_entered)

func _body_exited(body: Node3D):
	if body.is_in_group(&"sweep") and sweep_trigger: return
	body.override_velocity = null

func _body_entered(body: Node3D) -> void:
	if body.is_in_group(&"sweep") and sweep_trigger: return
	if body == p: return
	body.override_velocity = p
	if body.is_in_group(&"number_balloon"): return
	play_sound.rpc()

@rpc("authority", "call_local", "reliable")
func play_sound():
	$gotta_sweep.play()
