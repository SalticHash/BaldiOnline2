extends Control

@onready var anim: AnimationPlayer = $AnimationPlayer
var q: Array[StringName] = []
func _ready() -> void:
	$Music.play()
	$Music.stream_paused = true
func _process(_delta: float) -> void:
	if has_node("/root/Game/World/Map/Lobby"):
		$Music.stream_paused = false
		$Music.volume_linear = 0.1
	else:
		$Music.volume_linear = 1.0
	if q.size() == 0: return
	if anim.is_playing(): return
	var a: StringName = q.pop_front()
	anim.play(a)

func play_q(n: StringName):
	q.push_back(n)

func play(n: StringName):
	q.clear()
	anim.play(n)
	await anim.animation_finished

func set_text(place: String, extra: String = "-"):
	$All/BG/FloorText.text = place
	$All/BG/MapText.text = extra
