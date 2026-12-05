extends Node3D
signal round_started
func _ready() -> void:
	$PlayerSpawner.spawn_function = _spawn_player
	await round_started
	Server.level_notebooks = $School/MathMachine.get_child_count()

func _process(_delta: float) -> void:
	if !Server.round_started: return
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


func change_map(map: PackedScene) -> void:
	for level in $Map.get_children(): level.queue_free()
	for player in $Players.get_children(): player.queue_free()
	for instance in $Instances.get_children(): instance.queue_free()
	var node = map.instantiate()
	$Map.add_child(node)



const entities = [
	preload("res://characters/player/player.tscn"),
	preload("res://characters/baldi/baldi.tscn"),
	preload("res://characters/student/student.tscn"),
	preload("res://characters/playtime/playtime.tscn"),
	preload("res://characters/sweep/sweep.tscn"),
]

func _spawn_player(data) -> Node:
	var type = data.get("type")
	var player = entities[type].instantiate()
	player.id = data.get("id")
	player.name = str(data.get("id"))
	player.username = data.get("username")
	player.position = $Map.get_child(0).get_node("SpawnPos").global_position
	print(($Map.get_child(0).get_node("SpawnPos").global_position))
	if type == 2: player.skin = data.get("skin")
	return player
