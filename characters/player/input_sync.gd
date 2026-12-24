extends BaseInputSync

func _process(_delta: float) -> void:
	if player.selecting:
		player.running = false
		player.input_dir = Vector2.ZERO
		return
	player.running = Input.is_action_pressed("run")
	player.input_dir = Input.get_vector("left", "right", "forward", "backward").normalized()

func _input(event: InputEvent) -> void:
	if player.locker or player.lost or player.selecting: return
	super(event)
