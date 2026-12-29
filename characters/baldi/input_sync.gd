extends BaseInputSync

func _process(_delta: float) -> void:
	player.slapping = Input.is_action_pressed("forward")
