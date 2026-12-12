extends Area3D

@export var color: int = 0
func _ready() -> void:
	$Sprite.play(str(color))

var time: float = 0.0
func _process(delta: float) -> void:
	if Engine.is_editor_hint(): return
	$Collision.disabled = !visible
	time += delta
	$Sprite.position.y = sin(time * 5.0) / 20.0
	$Collision.disabled = !visible

func pickup(character: BaseController) -> void:
	if !visible: return
	
	if !is_multiplayer_authority():
		push_error("Not received by authority")
		return
	var is_player = character.type == Server.TYPE.PLAYER
	if !is_player:
		push_error("Non player picked up notebook")
		return
	Server.notebooks += 1
	get_tree().call_group(&"baldi", &"anger_baldi", 1)


	hide()
