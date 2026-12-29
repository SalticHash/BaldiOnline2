extends BaseInputSync

func _process(_delta: float) -> void:
	if Settings.selecting or Settings.visible:
		%Touch.hide()
	elif OS.has_feature("mobile"):
		%Touch.show()
		

	if Settings.selecting or Settings.visible:
		player.running = false
		player.input_dir = Vector2.ZERO
		return
	player.running = Input.is_action_pressed("run")
	player.input_dir = Input.get_vector("left", "right", "forward", "backward").normalized()
	can_rotate = !(player.locker or player.lost or Settings.selecting or Settings.visible)
