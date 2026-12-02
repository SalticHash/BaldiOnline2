extends Node3D


func _process(_delta: float) -> void:
	visible = Server.countdown_finished
	var time = Server.get_time()
	$H.animation = time[0]
	$M1.animation = time[2]
	$M2.animation = time[3]
