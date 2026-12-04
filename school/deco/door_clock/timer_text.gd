extends Node3D


func _process(_delta: float) -> void:
	visible = Server.countdown_finished
	var t = max(Server.time_left, 0.0)
	var seconds = floori(t)%60
	var minutes = floori(t/60)%60
	$M1.frame = floori(minutes / 10.0)
	$M2.frame = floori(minutes) % 10
	$S1.frame = floori(seconds / 10.0)
	$S2.frame = floori(seconds) % 10
