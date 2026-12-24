extends BaseInputSync

func _process(_delta: float) -> void:
	if player.selecting:
		%Touch.hide()
	elif OS.has_feature("mobile"):
		%Touch.show()
		

	if player.selecting or Settings.visible:
		player.running = false
		player.input_dir = Vector2.ZERO
		return
	player.running = Input.is_action_pressed("run")
	player.input_dir = Input.get_vector("left", "right", "forward", "backward").normalized()

func _unhandled_input(event: InputEvent) -> void:
	if player.locker or player.lost or player.selecting or Settings.visible: return
	super(event)
