extends Area3D

var pulled_down: bool = false
func _ready() -> void:
	$Gate.hide()
	if !is_multiplayer_authority(): return
	body_entered.connect(func(body):
		if !body.is_in_group("player"): return
		if pulled_down: return
		pulldown.rpc()
	)
	$Exit.body_entered.connect(func(body):
		if !body.is_in_group("player"): return
		Server.player_exited.emit()
		)
		

@rpc("authority", "call_local", "reliable")
func pulldown():
	if pulled_down or Server.notebooks < Server.level_notebooks: return
	if Server.exits == 3: return
	$Gate.show()
	Server.exits += 1
	pulled_down = true
	$Solid/Collision.set_deferred("disabled", false)
	$AnimationPlayer.play("close")
	$CloseSound.play()
