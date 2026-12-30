extends Node3D

@onready var player: BaseController = get_parent()
var effect: AudioEffectRecord
var recording: AudioStreamWAV

func _enter_tree() -> void:
	set_multiplayer_authority(int(get_parent().name))
	$MultiplayerSynchronizer.set_multiplayer_authority(int(get_parent().name))

func is_owner() -> bool:
	return Server.is_peer_connected() and is_multiplayer_authority()

var mic_active: bool = false
var voice_chat_active: bool = false
func _ready() -> void:
	if !is_owner(): return
	var bus_index = AudioServer.get_bus_index(&"Record")
	effect = AudioServer.get_bus_effect(bus_index, 0)
	Settings.voice_settings_changed.connect(voice_settings_changed)
	voice_settings_changed()

func voice_settings_changed() -> void:
	if !is_owner(): return
	mic_active = Settings.mic_active
	voice_chat_active = Settings.voice_chat_active
	$Voice.volume_linear = Settings.voice_volume
	if mic_active and voice_chat_active: activate()
	else: stop()


func activate():
	if !is_owner(): return
	effect.set_recording_active(true)
	$SendRecordingTimer.start()

func stop():
	if !is_owner(): return
	effect.set_recording_active(false)
	$SendRecordingTimer.stop()

@rpc("any_peer", "call_remote", "unreliable")
func send_rec_data(rec_data: PackedByteArray):
	var sample = AudioStreamWAV.new()
	sample.data = rec_data
	sample.format = AudioStreamWAV.FORMAT_16_BITS
	sample.mix_rate = AudioServer.get_mix_rate() * 2
	$Voice.stream = sample
	$Voice.play()


@onready var distance_limit = pow($Voice.max_distance, 2.0)
func _on_send_recording_timer_timeout() -> void:
	if !is_owner(): return
	if !effect.is_recording_active(): return
	recording = effect.get_recording()
	if !recording or recording.data.is_empty():
		$UI/Wait.modulate = Color.TRANSPARENT
		$UI/AnimationPlayer.play("show_warning")
		$SendRecordingTimer.stop()
		return
	effect.set_recording_active(false)
	for id in multiplayer.get_peers():
		var inst = Server.get_id_instance(id)
		if !is_instance_valid(inst): continue
		if !inst.get_node("VoiceChat").voice_chat_active: continue
		var inst_p = inst.global_position
		if global_position.distance_squared_to(inst_p) > distance_limit: continue
		send_rec_data.rpc_id(id, recording.data)
	effect.set_recording_active(true)


func _input(_event: InputEvent) -> void:
	if Input.is_key_pressed(KEY_F12) and $SendRecordingTimer.is_stopped():
		$UI/Warning.modulate = Color.TRANSPARENT
		$UI/AnimationPlayer.play("wait")
		$SendRecordingTimer.start()
		
