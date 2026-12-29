extends Node3D

func _ready() -> void:
	$PlayerSpawner.spawn_function = _spawn_player

func _process(_delta: float) -> void:
	if !Server.round_started:
		$AntiHearing.stop()
		$SchoolMusic.stop()
		$TimeOut.stop()
		return
	#if Server.exits > 0:
		#var r = 1.0 - remap(Server.exits, 1, 3, 0.5, 1.0)
		#$EscapeMusic.pitch_scale = remap(Server.exits, 1, 3, 0.75, 0.25)
		#$WorldEnvironment.environment.ambient_light_color = Color(1.0, r, r)
	if Server.anti_hearing_active:
		if !$AntiHearing.playing: $AntiHearing.play()
	else: $AntiHearing.stop()
	
	if Server.time_out:
		if !$TimeOut.playing: $TimeOut.play()
	else:
		$TimeOut.stop()

	if !Server.countdown_finished:
		if !$SchoolMusic.playing: $SchoolMusic.play()
	else: $SchoolMusic.stop()


func change_map(map: PackedScene) -> void:
	$Skybox.show()

	for player in $Players.get_children():
		if !multiplayer.get_peers().has(int(player.name)): continue
		player.prepare_exit_client.rpc_id(int(player.name))
		player.prepare_exit_server()
	
	for level in $Map.get_children():
		level.queue_free.call_deferred()
		if level.is_inside_tree(): await level.tree_exited
	for player in $Players.get_children():
		$Players.remove_child(player)
		player.queue_free()
	for instance in $Instances.get_children():
		$Instances.remove_child(instance)
		instance.queue_free()
	
	var node = map.instantiate()
	$Map.add_child(node)
	if !node.is_inside_tree(): await node.tree_entered
	
	var mms = $Map.get_child(0).get_node_or_null("MathMachine")
	if mms: Server.level_notebooks = mms.get_child_count()
	
	var exits = $Map.get_child(0).get_node_or_null("Exits")
	if exits: Server.level_exits = exits.get_child_count()
	



const entities = [
	preload("res://characters/player/player.tscn"),
	preload("res://characters/baldi/baldi.tscn"),
	preload("res://characters/student/student.tscn"),
	preload("res://characters/playtime/playtime.tscn"),
	preload("res://characters/sweep/sweep.tscn"),
	preload("res://characters/1st_prize/1st_prize.tscn"),
	preload("res://characters/arts_and_crafters/arts_and_crafters.tscn"),
	preload("res://characters/principal/principal.tscn"),
	preload("res://characters/beans/beans.tscn"),
]

func _spawn_player(data) -> Node:
	var type = data.get("type")
	if $Players.has_node(str(data.get("id", -1))):
		push_warning("Double spawn")
		return
	var player = entities[type].instantiate()
	player.id = data.get("id")
	player.name = str(data.get("id"))
	player.username = data.get("username")
	player.points = data.get("points")
	print(player.points)
	match player.type:
		Server.TYPE.BALDI:
			var n = $Map.get_child(0).get_node("BaldiSpawnPos")
			player.position = n.global_position
			player.rotation = n.rotation
		Server.TYPE.PLAYER:
			var n = $Map.get_child(0).get_node("SpawnPos")
			player.position = n.global_position
			player.rotation = n.rotation
		Server.TYPE.SWEEP:
			var n = $Map.get_child(0).get_node("SweepTrigger")
			player.position = n.global_position
			player.rotation = n.rotation
		Server.TYPE.PRINCIPAL:
			var n = $Map.get_child(0).get_node("PrincipalOffice/PrincipalDetentionPos")
			player.position = n.global_position
			player.rotation = n.rotation
		_:
			var g: GridMap = $Map.get_child(0).get_node("Floor")
			var floor_cells: Array[Vector3i] = g.get_used_cells().filter(func(v): return v.y == 0)
			var cell: Vector3i = floor_cells.pick_random()
			var p: Vector3 = Vector3(cell) + Vector3(0.5, 0.0, 0.5)
			player.rotation.y = randf_range(0.0, TAU)
			player.position = p
	
	if type == 2: player.skin = data.get("skin")
	return player
