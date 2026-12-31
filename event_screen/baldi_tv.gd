extends Node2D
class_name BaldiTV

enum AnnouncementType {
	EVENT,
	TIME_OUT,
	TIME,
	NOTEBOOK
}
var playing_announcement: bool = false
var events: Array = []
var cancel_event: bool = false
func clear_queue():
	events.clear()
	if playing_announcement:
		cancel_event = true
		playing_announcement = false
	for node in get_children():
		if node is AudioStreamPlayer: node.stop()
	for node in $VoiceLines/Events.get_children():
		if node is AudioStreamPlayer: node.stop()
	for node in $VoiceLines/Notebook.get_children():
		if node is AudioStreamPlayer: node.stop()
	$VoiceLines/TimeOut.stop()
	$AnimationPlayer.play("RESET")

func _ready() -> void:
	$TV/Sprite.play(&"empty")

func _process(_delta: float) -> void:
	if $TV/Time.visible:
		$TV/Time.text = Server.get_time()
	if !playing_announcement and events.size() > 0:
		var event_data: Array = events.pop_front()
		event(event_data[0], event_data[1] if event_data.size() > 1 else "")

func queue_event(type: AnnouncementType, slug: String = "") -> void:
	#if !Server.round_started: return
	events.push_back([type, slug])

func event(type: AnnouncementType, slug: String = "") -> void:
	if cancel_event:
		cancel_event = false
		return
	
	playing_announcement = true
	$AnimationPlayer.play(&"down")
	var time = 2.5
	match type:
		AnnouncementType.EVENT:
			$TV/Sprite.play(&"alert")
			$Jingle.play()
		AnnouncementType.TIME_OUT:
			$TV/Sprite.play(&"alert")
			$TimeLimitBell.play()
		AnnouncementType.TIME, AnnouncementType.NOTEBOOK:
			time = 1.0
			
	
	await get_tree().create_timer(time).timeout
	if cancel_event:
		cancel_event = false
		return
	await play_static()
	if cancel_event:
		cancel_event = false
		return
	
	if slug == "Mariah": $TV/Hair.show()
	$TV/Sprite.animation = &"baldi"
	var sound: AudioStreamPlayer
	match type:
		AnnouncementType.EVENT:
			sound = $VoiceLines/Events.get_node(slug)
			if is_multiplayer_authority(): activate_event(slug)
		AnnouncementType.NOTEBOOK: sound = $VoiceLines/Notebook.get_node(slug)
		AnnouncementType.TIME_OUT: sound = $VoiceLines/TimeOut
		AnnouncementType.TIME:
			sound = $ClockTicking
			$TV/Time.show()
			$TV/Sprite.hide()
	sound.play()
	
	await sound.finished
	if cancel_event:
		cancel_event = false
		return
	
	$TV/Time.hide()
	$TV/Sprite.show()
	if slug == "Mariah": $TV/Hair.hide()
	
	await play_static()
	if cancel_event:
		cancel_event = false
		return
	
	$TV/Sprite.play(&"empty")
	$AnimationPlayer.play(&"up")
	
	await $AnimationPlayer.animation_finished
	if cancel_event:
		cancel_event = false
		return
	playing_announcement = false

func activate_event(slug: String) -> void:
	if !is_multiplayer_authority(): return
	match slug:
		"Mariah":
			await get_tree().create_timer(3.0).timeout
			get_tree().call_group("window", "break_window", true)
			for b in get_tree().get_nodes_in_group("number_balloon"):
				b.pop(b.global_position)
		"MysteryRoom":
			Server.event_time = randf_range(90.0, 120.0)
			Server.open_mystery_room.emit(Server.event_time)
		"Fog":
			Server.event_time = randf_range(30.0, 60.0)
			Server.start_fog.emit(Server.event_time)
		"Ruler":
			await get_tree().create_timer(1.0).timeout
			Server.event_time = randf_range(30.0, 60.0)
			Server.break_ruler.emit(Server.event_time)
		"Party":
			Server.event_time = randf_range(50.0, 80.0)
			Server.start_party.emit(Server.event_time)
		

func play_static(time: float = 0.25) -> void:
	$Static.play()
	$TV/Sprite.play(&"static")
	await get_tree().create_timer(time).timeout
	$Static.stop()
