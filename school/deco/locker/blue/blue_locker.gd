extends StaticBody3D

@rpc("authority", "call_local", "reliable")
func play_sound():
	$Sound.play()
	if is_multiplayer_authority():
		Server.alert_baldi(78, null, $SP.global_position)
