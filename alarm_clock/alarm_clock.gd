extends Area3D

var time: float = 30.0
var rang: bool = false

func _ready() -> void:
	if !is_multiplayer_authority(): return
	var inst = Server.get_id_instance(multiplayer.get_unique_id())
	if inst and inst.type == Server.TYPE.BALDI:
		$Sprite.hide()
		$Ticking.stop()


func _process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	if rang:
		$Sprite.frame = 3
		return
	$Sprite.frame = get_frame()
	if time <= 0.0:
		rang = true
		play_sound.rpc()
		Server.alert_baldi(112, null, $SP.global_position)
		return
	time -= delta

func get_frame() -> int:
	return clampi(floori(time / 60.0 * 4.0), 0, 3)

func wind() -> void:
	if !is_multiplayer_authority(): return
	if rang: return
	
	var new_frame = wrapi(get_frame() - 1, 0, 4)
	var new_time = (new_frame + 1) * 15
	time = new_time
	play_sound.rpc(false)

@rpc("authority", "call_local", "reliable")
func play_sound(ring: bool = true):
	var inst = Server.get_id_instance(multiplayer.get_unique_id())
	if inst and inst.type == Server.TYPE.BALDI:
		return
	if ring:
		$Ring.play()
		$Ticking.stop()
	else: $Wind.play()

func _on_ring_finished() -> void:
	if !is_multiplayer_authority(): return
	queue_free()
