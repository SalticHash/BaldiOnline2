extends StaticBody3D

@rpc("authority", "call_local", "reliable")
func play_sound():
	$Sound.play()
