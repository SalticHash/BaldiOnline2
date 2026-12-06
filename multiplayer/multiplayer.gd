extends Node

var peer = ENetMultiplayerPeer.new()

func _ready() -> void:
	print(IP.get_local_addresses())
	if OS.get_name() == "Android":
		OS.request_permissions()



@onready var level1 = preload("res://level/classic_map.tscn")
@onready var level2 = preload("res://school/schoolv2.tscn")
@onready var lobby = preload("res://level/lobby.tscn")

	

#################### HOST ######################
var playerSpawner: MultiplayerSpawner
func start_round() -> void:
	$World.change_map(level1)
	for player in Server.players.values():
		$World/PlayerSpawner.spawn(player)
	
func _on_host_pressed() -> void:
	
	peer.create_server(8080, 4)
	multiplayer.multiplayer_peer = peer
	$UI.hide()
	Server.player_exited.connect(player_exited)
	await enter_lobby()
	connected.rpc_id(1)
	
func enter_lobby():
	await $World.change_map(lobby)
	$World/Map/Lobby/Button.pressed.connect(func(id):
		if id == 1: start_round()
	)


func player_exited():
    enter_lobby()


#################### CLIENT ######################


func _on_connect_pressed() -> void:
	
	peer.create_client(%Remote.text, 8080)
	multiplayer.multiplayer_peer = peer
	$UI.hide()
	await multiplayer.connected_to_server
	connected.rpc_id(1)
	
	multiplayer.server_disconnected.connect(get_tree().quit)


func _on_button_pressed() -> void:
	%Remote.text = DisplayServer.clipboard_get().strip_edges()


func _input(event: InputEvent):
    if Input.is_action_just_pressed("flip"):
	    $SelectScreen.visible = !$SelectScreen.visible


# Multiplayer connection and info mamager




@rpc("any_peer", "call_local", "reliable")
func connected():
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	var player = {
		"id": sender_id,
		"username": "Player #" + str(sender_id),
		"type": 0,
		"skin": -1
	}
	Server.players[sender_id] = player
	$World/PlayerSpawner.spawn(player)
	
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
