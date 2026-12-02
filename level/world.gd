extends Node3D

func _ready() -> void:
	Server.level_notebooks = $School/MathMachine.get_child_count()
func _process(_delta: float) -> void:
	#if Server.exits > 0:
		#var r = 1.0 - remap(Server.exits, 1, 3, 0.5, 1.0)
		#$EscapeMusic.pitch_scale = remap(Server.exits, 1, 3, 0.75, 0.25)
		#$WorldEnvironment.environment.ambient_light_color = Color(1.0, r, r)
	if Server.anti_hearing_active:
		if !$AntiHearing.playing: $AntiHearing.play()
	else: $AntiHearing.stop()
	
	if Server.time_out:
		if !$TimeOut.playing: $TimeOut.play()
		if $EscapeMusic.playing: $EscapeMusic.stop()
	elif Server.notebooks >= Server.level_notebooks:
		if !$EscapeMusic.playing: $EscapeMusic.play()
	
	if !Server.countdown_finished:
		if !$SchoolMusic.playing: $SchoolMusic.play()
	else: $SchoolMusic.stop()
