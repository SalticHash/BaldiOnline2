extends MultiplayerSynchronizer

var players: Dictionary = {}
const GROUPS: Array[StringName] = [&"", &"spectator", &"player", &"baldi", &"student", &"playtime", &"sweep", &"1st_prize", &"arts_and_crafters", &"principal", &"beans"]
enum TYPE {
	NONE,
	SPECTATOR,
	PLAYER,
	BALDI,
	STUDENT,
	PLAYTIME,
	SWEEP,
	FIRST_PRIZE,
	ARTS_AND_CRAFTERS,
	PRINCIPAL,
	BEANS
}

@warning_ignore_start("unused_signal")
signal player_exited(reason: StringName)
signal open_mystery_room(time: float)
signal break_ruler(time: float)
signal start_party(time: float)
signal start_fog(time: float)
@warning_ignore_restore("unused_signal")

var alert_times = []
var time_out: bool = false
var time_left: float = 0.0 :
	set(value):
		time_left = max(value, 0.0)
		if !Server.is_server(): return
		if !round_started: return
		if alert_times.size() > 0 and time_left < (alert_times.back() + 2.25):
			alert_times.pop_back()
			queue_event.rpc(BaldiTV.AnnouncementType.TIME)
		if time_left <= 0.0:
			time_out = true
			queue_event.rpc(BaldiTV.AnnouncementType.TIME_OUT)
		
var anti_hearing: float = 0.0 :
	set(value):
		anti_hearing = value
		anti_hearing_active = anti_hearing > 0.0

var anti_hearing_active: bool = false

var level_notebooks: int = 0
var exits: int = 0
var level_exits: int = 0


func get_time() -> String:
	var t = max(time_left, 0.0)
	var seconds = floori(t)%60
	var minutes = floori(t/60)%60
	return "%01d:%02d" % [minutes, seconds]


var round_started: bool = false
var countdown_finished: bool = false
func start_round() -> void:
	round_started = true
	for id in players.keys():
		players.get(id).set("points", 0)
	$BaldiTV.clear_queue()
	time_left = 540
	notebooks = 0
	exits = 0
	alert_times = []
	time_out = false
	anti_hearing = 0.0
	if time_left > 60:
		alert_times.push_back(60)
	if time_left > 180:
		alert_times.push_back(180)
	if time_left > 300:
		alert_times.push_back(300)
	
	EVENTS = ["MysteryRoom", "Fog", "Party"]
	if get_tree().get_node_count_in_group(&"baldi") == 0:
		countdown_finished = true
	else: EVENTS.push_back("Ruler")
	EVENTS.shuffle()
	event_time = 0.0
	event_delay = initial_event_delay

func end_round() -> void:
	round_started = false
	if Server.is_server(): clear_baldi_tv.rpc()
	time_left = 0.0
	notebooks = 0
	exits = 0
	level_exits = 0
	alert_times = []
	level_notebooks = 0
	countdown_finished = false
	anti_hearing = 0.0
	time_out = false


var fog: float = 0.0
const FOG_RANGE: float = 12.25 #3.5m range
var event_time: float = 0.0
var event_delay: float = initial_event_delay
var initial_event_delay: float = 60.0 #Starting event time

#var minEvents: int = 3
#var maxEvents: int = 3
var minEventGap: float = 30
var maxEventGap: float = 120
var EVENTS = ["MysteryRoom", "Fog", "Ruler", "Party"]
func _process(delta: float) -> void:
	$BaldiTV.scale = Settings.gui_scale * Vector2.ONE
	if !multiplayer.has_multiplayer_peer(): return
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer: return
	if !Server.is_server(): return
	if !round_started: return
	if !time_out and countdown_finished: time_left -= delta
	if anti_hearing > 0.0: anti_hearing -= delta
	
	if event_time > 0.0: event_time -= delta
	elif event_delay > 0.0: event_delay -= delta
	elif EVENTS.size() > 0 and !time_out:
		event_delay = randf_range(minEventGap, maxEventGap)
		queue_event.rpc(BaldiTV.AnnouncementType.EVENT, EVENTS.pop_back())

var notebooks: int = 0 :
	set(v):
		notebooks = v
		if !Server.is_server(): return
		if !round_started: return
		if notebooks == level_notebooks:
			var slug = "All"
			if notebooks == 4 or notebooks == 7 or notebooks == 9:
				slug = str(notebooks)
			queue_event.rpc(BaldiTV.AnnouncementType.NOTEBOOK, slug)


func get_type_id(type: int) -> int:
	for player_id in players.keys():
		var player = players.get(player_id)
		if player.get("type") == type:
			return player_id
	return -1

func get_local_type() -> Server.TYPE:
	if !multiplayer.has_multiplayer_peer(): return Server.TYPE.NONE
	var inst = get_id_instance(multiplayer.get_unique_id())
	if !is_instance_valid(inst) or !inst.is_inside_tree(): return Server.TYPE.NONE
	return inst.type

func is_server() -> bool:
	return is_peer_connected() and is_multiplayer_authority()

func is_peer_connected() -> bool:
	if !multiplayer.has_multiplayer_peer():
		return false
	if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		return false
	if multiplayer.multiplayer_peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return false
	return true

func get_type_instance(type: int) -> Node3D:
	var id = get_type_id(type)
	return get_id_instance(id)

func get_id_instance(id: int) -> Node3D:
	if id == -1:
		push_warning("Invalid ID for get_id_instance")
		return null
	return get_node_or_null("/root/Game/World/Players/%d" % id)

func rpc_type(type: TYPE, method: StringName, ...args: Array) -> void:
	for g in get_tree().get_nodes_in_group(GROUPS[type]):
		g.callv(&"rpc_id", [g.id, method] + args)

func get_closest(type: TYPE, pos: Vector3) -> Array:
	var closest: Node3D = null
	var dist: float = INF
	for g: Node3D in get_tree().get_nodes_in_group(GROUPS[type]):
		var d = g.global_position.distance_squared_to(pos)
		if d < dist:
			dist = d
			closest = g
	return [closest, dist]

func get_player_reach() -> float:
	var longest: float = 0.0
	for g: Node3D in get_tree().get_nodes_in_group(&"player"):
		longest = max(g.reach_squared(), longest)
	return longest


var baldi_highlights: Dictionary[Vector3, float] = {}
func alert_baldi(noise: int, player: Node3D, position: Vector3 = Vector3.INF):
	if !countdown_finished: return
	if Server.anti_hearing_active: return
	if get_tree().get_node_count_in_group(&"baldi") == 0: return
	if position == Vector3.INF:
		if !is_instance_valid(player):
			return
		position = player.global_position
	for spray in get_tree().get_nodes_in_group(&"spray_cloud"):
		if spray.inside_cloud(position): return
	
	# Add highlight for points
	baldi_highlights.set(position,
		max(baldi_highlights.get(position, 0.0), noise)
	)
	rpc_type(Server.TYPE.BALDI, "spawn_highlight", position, noise)
	if player:
		player.rpc_id(player.id, "baldi_heard")
	

@rpc("authority", "call_local", "reliable")
func clear_baldi_tv():
	$BaldiTV.clear_queue()

@rpc("authority", "call_local", "reliable")
func queue_event(type: BaldiTV.AnnouncementType, slug: String = ""):
	if !is_multiplayer_authority(): return
	$BaldiTV.queue_event(type, slug)
	
func set_points(id: int, amount: int):
	players.get(id).set("points", amount)

@onready var trash = preload("res://characters/sweep/trash/trash.tscn")
func add_trash(position: Vector3, sprite: StringName) -> void:
	if get_tree().get_node_count_in_group(&"sweep") == 0: return
	var inst = trash.instantiate()
	inst.position = position
	inst.sprite = sprite
	get_node("/root/Game/World/Instances").add_child(inst, true)
