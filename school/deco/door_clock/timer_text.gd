extends Node3D

@export var detention: bool = false
var detention_time: float = 0.0

func _process(_delta: float) -> void:
	var t: float
	if detention:
		var inst = Server.get_id_instance(multiplayer.get_unique_id())
		if !is_instance_valid(inst): return
		t = inst.detention_time * 1.25
		for c: Sprite3D in $Display.get_children():
			c.modulate = Color.GREEN if t <= 0.0 else Color.RED
	else:
		$Display.visible = Server.countdown_finished
		t = Server.time_left
	
	t = ceil(max(t, 0.0))
	var seconds = floori(t)%60
	var minutes = floori(t/60)%60
	%M1.frame = floori(minutes / 10.0)
	%M2.frame = floori(minutes) % 10
	%S1.frame = floori(seconds / 10.0)
	%S2.frame = floori(seconds) % 10
