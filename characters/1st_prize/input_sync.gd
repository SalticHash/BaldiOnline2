extends BaseInputSync

func _process(_delta: float) -> void:
	player.input_dir = Input.get_vector("left", "right", "forward", "backward").normalized()
	player.accelerating = Input.is_action_pressed("run")

func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("click"):
		player.jump.rpc_id(1)
	
	if event is InputEventKey and event.is_pressed() and !event.is_echo():
		match event.keycode:
			KEY_F11:
				if get_window().mode == Window.MODE_WINDOWED:
					get_window().mode = Window.MODE_FULLSCREEN
				else:
					get_window().mode = Window.MODE_WINDOWED
			KEY_F10:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED \
				if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE\
				else Input.MOUSE_MODE_VISIBLE
