extends Area3D

const velocity = Vector3.ZERO
func _ready() -> void:
	if !is_multiplayer_authority(): return
	body_entered.connect(_on_body_entered)

func _process(_delta: float) -> void:
	if current_user and current_user.sweep_time <= 0.0:
		$Collision.set_deferred(&"disabled", false)


var current_user: BaseController
func _on_body_entered(body: Node3D) -> void:
	if !body.is_in_group(&"sweep"): return
	if body.sweeping:
		show()
		body.stop_sweeping()
		$PushArea.monitoring = true
	elif body.sweep_delay >= body.SWEEP_DELAY:
		$Collision.set_deferred(&"disabled", true)
		$PushArea.monitoring = false
		body.start_sweeping()
		current_user = body
		play_sound()
		hide()


@rpc("authority", "call_local", "reliable")
func play_sound():
	$sweepin_time.play()
