extends Node

var peer = OfflineMultiplayerPeer.new()

func _ready() -> void:
	if OS.get_name() == "Android":
		OS.request_permissions()


var next_map_idx: int = 0
const maps = [
	"res://level/maps/classic.tscn",
	"res://level/maps/original.tscn",
	"res://level/maps/level_3.tscn",
]
var lobby = "res://level/lobby.tscn"



#region Host
var playerSpawner: MultiplayerSpawner
func load_world() -> void:
	var map = load(maps[next_map_idx])
	await $World.change_map(map)
	for player in Server.players.values():
		$World/PlayerSpawner.spawn(player)

func load_lobby() -> void:
	reset_light.rpc()
	
	Server.end_round()
	var map = load(lobby)
	await $World.change_map(map)
	for player in Server.players.values():
		var p = player.duplicate()
		p.set("type", 0)
		$World/PlayerSpawner.spawn(p)
	
	if !is_multiplayer_authority(): return
	$World/Map/Lobby/StartButton.pressed.connect(start_game_button)
	for btn_idx in range($World/Map/Lobby/SelectMap.get_child_count()):
		$World/Map/Lobby/SelectMap.get_child(btn_idx).pressed.connect(func(id):
			if id == 1: next_map_idx = btn_idx
		)
	$World/Map/Lobby/SelectButton.pressed.connect(func(id):
		show_select_screen.rpc_id(id)
	)
	$SelectScreen.player_list_changed(Server.players)

func start_game_button(id: int) -> void:
	if Server.round_started: return
	if id == 1:
		$World/Map/Lobby/StartButton.pressed.disconnect(start_game_button)
		await load_world()
		Server.start_round()

func _on_host_pressed() -> void:
	peer = ENetMultiplayerPeer.new()
	peer.create_server(8080, 4)
	multiplayer.multiplayer_peer = peer
	$UI.hide()
	Server.player_exited.connect(player_exited)
	await load_lobby()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	connected.rpc_id(1)
	



@rpc("authority", "call_local", "reliable")
func show_select_screen():
	$SelectPad.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Server.get_id_instance(multiplayer.get_unique_id()).selecting = true

func player_exited():
	load_lobby()

#endregion

#region Client

func _on_connect_pressed() -> void:
	peer = ENetMultiplayerPeer.new()
	peer.create_client(%Remote.text, 8080)
	multiplayer.multiplayer_peer = peer
	$UI.hide()
	await multiplayer.connected_to_server
	connected.rpc_id(1)
	multiplayer.server_disconnected.connect(Settings.exit)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
func server_disconnect():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer.close()

func _on_button_pressed() -> void:
	%Remote.text = DisplayServer.clipboard_get().strip_edges()


#endregion
# Multiplayer connection and info mamager




@rpc("any_peer", "call_local", "reliable")
func connected():
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	var player = {
		"id": sender_id,
		"username": "Player #" + str(sender_id),
		"type": 0,#1 if sender_id != 1 else 0,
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

@rpc("authority", "call_local", "reliable")
func reset_light():
	var light_img = Image.create_empty(1, 1, false, Image.FORMAT_L8)
	light_img.fill(Color.WHITE)

	var light_tex = ImageTexture.create_from_image(light_img)

	var origin = Vector2(0, 0)
	var size = Vector2(1, 1)
	RenderingServer.global_shader_parameter_set("light_map", light_tex)
	RenderingServer.global_shader_parameter_set("map_origin", origin)
	RenderingServer.global_shader_parameter_set("map_size", size)
