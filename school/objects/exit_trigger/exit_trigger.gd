extends Area3D

var pulled_down: bool = false
func _ready() -> void:
	$Gate.hide()
	if !is_multiplayer_authority(): return
	body_entered.connect(func(body):
		if !body.is_in_group("player"): return
		if pulled_down: return
		pulldown(body)
	)
	$ExitButton.pressed.connect(func(_body):
		if Server.exits < (Server.level_exits - 1): return
		Server.player_exited.emit("Escape")
	)
		

func pulldown(body):
	if pulled_down or Server.notebooks < Server.level_notebooks: return
	if Server.exits == (Server.level_exits - 1): return
	Server.alert_baldi(31, body)
	effect.rpc()

@rpc("authority", "call_local", "reliable")
func effect():
	$Gate.show()
	Server.exits += 1
	pulled_down = true
	$Solid/Collision.set_deferred("disabled", false)
	$AnimationPlayer.play("close")
	$CloseSound.play()
