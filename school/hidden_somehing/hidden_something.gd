extends Node3D

var fleed: bool = false
func _on_area_body_entered(_body: Node3D) -> void:
	if !is_multiplayer_authority(): return
	entered.rpc()

@rpc("authority", "call_local", "reliable")
func entered() -> void:
	if fleed: return
	fleed = true
	$AnimationPlayer.play(&"flee")
