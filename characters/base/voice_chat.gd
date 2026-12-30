extends Node3D

@onready var distance_limit = pow($Voice.max_distance, 2.0)
const inputThreshold: float = 0.005

@onready var player: BaseController = get_parent()
var effect: AudioEffectCapture
var playback: AudioStreamGeneratorPlayback

func _enter_tree() -> void:
	set_multiplayer_authority(int(get_parent().name))
	$MultiplayerSynchronizer.set_multiplayer_authority(int(get_parent().name))

func is_owner() -> bool:
	return Server.is_peer_connected() and is_multiplayer_authority()


func _ready() -> void:
	setup()
	Settings.voice_settings_changed.connect(voice_settings_changed)
	if !is_owner(): return
	voice_settings_changed()

func setup() -> void:
	if is_owner():
		$Mic.stream = AudioStreamMicrophone.new()
		$Mic.play()
		
		var bus_index = AudioServer.get_bus_index(&"Record")
		effect = AudioServer.get_bus_effect(bus_index, 0)
	$Voice.play()
	playback = $Voice.get_stream_playback()

func _process(_delta: float) -> void:
	processVoice()
	if is_owner() and Settings.mic_active and Settings.voice_chat_active: processMic()

var voice_chat_active: bool = false
func processMic():
	var stereoData: PackedVector2Array = effect.get_buffer(effect.get_frames_available())
	if stereoData.size() <= 0: return
	var data := PackedFloat32Array()
	data.resize(stereoData.size())
	var maxAmplitude: float = 0.0
	for i in range(stereoData.size()):
		var value = (stereoData[i].x + stereoData[i].y) / 2.0 * Settings.mic_volume
		data[i] = value
		maxAmplitude = max(maxAmplitude, value)
	if maxAmplitude < inputThreshold: return
	
	var downsampled := PackedFloat32Array()
	for i in range(0, data.size(), 4): downsampled.append(data[i])
	
	for id in multiplayer.get_peers():
		var inst = Server.get_id_instance(id)
		if !is_instance_valid(inst): continue
		if !inst.get_node("VoiceChat").voice_chat_active: continue
		var inst_p = inst.global_position
		if global_position.distance_squared_to(inst_p) > distance_limit: continue
		send_data.rpc_id(id, downsampled)

#region Receive Voice
var receiveBuffer := PackedFloat32Array()
@rpc("any_peer", "call_remote", "unreliable_ordered")
func send_data(data: PackedFloat32Array): receiveBuffer.append_array(data)

func processVoice():
	if receiveBuffer.size() <= 0: return
	for i in range(min(playback.get_frames_available(), receiveBuffer.size())):
		playback.push_frame(Vector2.ONE * receiveBuffer[0])
		receiveBuffer.remove_at(0)
#endregion

	
func voice_settings_changed() -> void:
	if !is_owner(): return
	voice_chat_active = Settings.voice_chat_active
	$Voice.volume_linear = Settings.voice_volume
