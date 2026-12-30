extends Node3D

func _ready() -> void:
	if Settings.flee:
		hide()
func _on_area_body_entered(_body: Node3D) -> void:
	if !is_multiplayer_authority(): return
	entered.rpc()

@rpc("authority", "call_local", "reliable")
func entered() -> void:
	if Settings.flee: return
	Settings.flee = true
	Settings.save_settings()
	$AnimationPlayer.play(&"flee")
