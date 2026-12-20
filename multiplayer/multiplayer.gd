extends Node

var peer = ENetMultiplayerPeer.new()

func _ready() -> void:
	print(IP.get_local_addresses())
	if OS.get_name() == "Android":
		OS.request_permissions()



@onready var level1 = preload("res://level/maps/classic.tscn")
@onready var level2 = preload("res://level/maps/original.tscn")
@onready var lobby = preload("res://level/lobby.tscn")

	

#################### HOST ######################
var playerSpawner: MultiplayerSpawner
func load_world() -> void:
	await $World.change_map(level2)
	for player in Server.players.values():
		$World/PlayerSpawner.spawn(player)

func load_lobby() -> void:
	Server.end_round()
	await $World.change_map(lobby)
	for player in Server.players.values():
		var p = player.duplicate()
		p.set("type", 0)
		$World/PlayerSpawner.spawn(p)
	
	if !is_multiplayer_authority(): return
	$World/Map/Lobby/StartButton.pressed.connect(func(id):
		if id == 1:
			await load_world()
			Server.start_round()
	)
	$World/Map/Lobby/SelectButton.pressed.connect(func(id):
		show_select_screen.rpc_id(id)
	)

func _on_host_pressed() -> void:
	
	peer.create_server(8080, 4)
	multiplayer.multiplayer_peer = peer
	$UI.hide()
	Server.player_exited.connect(player_exited)
	await load_lobby()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	connected.rpc_id(1)
	



@rpc("authority", "call_local", "reliable")
func show_select_screen():
	$SelectScreen.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Server.get_id_instance(multiplayer.get_unique_id()).selecting = true

func player_exited():
	await load_lobby()
	Server.countdown_finished = false
	Server.anti_hearing = 0.0
	Server.alert_times = []
	Server.time_left = 1.0
	Server.time_out = false
	Server.notebooks = 0
	Server.level_notebooks = 0
	Server.round_started = false
	Server.exits = 0
	Server.level_exits = 0


#################### CLIENT ######################


func _on_connect_pressed() -> void:
	
	peer.create_client(%Remote.text, 8080)
	multiplayer.multiplayer_peer = peer
	$UI.hide()
	await multiplayer.connected_to_server
	connected.rpc_id(1)
	multiplayer.server_disconnected.connect(get_tree().quit)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	


func _on_button_pressed() -> void:
	%Remote.text = DisplayServer.clipboard_get().strip_edges()



# Multiplayer connection and info mamager




@rpc("any_peer", "call_local", "reliable")
func connected():
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	var player = {
		"id": sender_id,
		"username": "Player #" + str(sender_id),
		"type": 0 if sender_id != 1 else 3,#7, #TODO return
		"skin": -1,
		"points": 0
	}
	Server.players[sender_id] = player
	var p = player.duplicate()
	if $World/Map.has_node("Lobby"):
		p.set("type", 0)
	$World/PlayerSpawner.spawn(p)
	$SelectScreen.player_list_changed.rpc(Server.players)
	


@rpc("any_peer", "call_local", "reliable")
func selected_name(username: String):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	Server.players[sender_id]["username"] = username
	$SelectScreen.player_list_changed.rpc(Server.players)

@rpc("any_peer", "call_local", "reliable")
func selected_character(type: int, skin: int = -1):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	Server.players[sender_id]["type"] = type
	Server.players[sender_id]["skin"] = skin
	$SelectScreen.player_list_changed.rpc(Server.players)
