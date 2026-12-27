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

var map_names: Array[String] = ["Classic", "Fun", "Tall house"]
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
			$World/Map/Lobby/MapScreen/Name.text = map_names[next_map_idx]
		)
	$World/Map/Lobby/SelectButton.pressed.connect(func(id):
		show_select_screen.rpc_id(id)
	)
	player_list_changed.rpc(Server.players)

func start_game_button(id: int) -> void:
	if Server.round_started: return
	if id == 1:
		$World/Map/Lobby/StartButton.pressed.disconnect(start_game_button)
		game_started_pressed.rpc(map_names[next_map_idx])
		await get_tree().create_timer(5.0).timeout
		await load_world()
		game_started.rpc()
		Server.start_round()

@rpc("authority", "call_local", "reliable")
func game_started_pressed(map: String):
	Elevator.set_text("SCHOOL", map + " Map")
	Elevator.play("appear")
	Elevator.play_q("close")

@rpc("authority", "call_local", "reliable")
func game_started():
	Elevator.play("open")
	Elevator.play_q("disappear")

func _on_host_pressed() -> void:
	$Pressed.play()
	Elevator.set_text("HOST", "Creating...")
	await Elevator.play("appear")
	await Elevator.play("close")
	peer = ENetMultiplayerPeer.new()
	var e = peer.create_server(8080, 4)
	if e == ERR_CANT_CREATE:
		Elevator.set_text("ERROR", "Couldn't create!")
		Elevator.play("open")
		Elevator.play_q("disappear")
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_disconnected.connect(peer_disconnected)
	Server.player_exited.connect(player_exited)
	await load_lobby()
	$UI.hide()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	connected.rpc_id(1)
	Elevator.play("open")
	Elevator.play_q("disappear")
	
func peer_disconnected(id: int):
	Server.players.erase(id)
	var n = $World/Players.get_node_or_null(str(id))
	if n: n.queue_free()


@rpc("authority", "call_local", "reliable")
func show_select_screen():
	$SelectPad.show()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Server.get_id_instance(multiplayer.get_unique_id()).selecting = true

func player_exited(reason: StringName):
	match reason:
		"Force": game_ended.rpc("Forced exit...")
		"Lost": game_ended.rpc("Baldi won!")
		"Escape": game_ended.rpc("Players won!")
	await get_tree().create_timer(5.0).timeout
	await load_lobby()
	game_end_change.rpc()


@rpc("authority", "call_local", "reliable")
func game_ended(state: String):
	Elevator.set_text("LOBBY", state)
	Elevator.play("appear")
	Elevator.play_q("close")

@rpc("authority", "call_local", "reliable")
func game_end_change():
	Elevator.play("open")
	Elevator.play_q("disappear")
#endregion

#region Client

func _on_connect_pressed() -> void:
	$Pressed.play()
	Elevator.set_text("JOIN", "Connecting...")
	await Elevator.play("appear")
	await Elevator.play("close")
	peer = ENetMultiplayerPeer.new()
	peer.create_client(%Remote.text, 8080)
	multiplayer.multiplayer_peer = peer
	await multiplayer.connected_to_server
	Elevator.play("open")
	Elevator.play_q("disappear")
	$UI.hide()
	connected.rpc_id(1)
	multiplayer.server_disconnected.connect(Settings.exit)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func server_disconnect():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	peer.close()

func _on_button_pressed() -> void:
	$Pressed.play()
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
	player_list_changed.rpc(Server.players)
	


@rpc("any_peer", "call_local", "reliable")
func selected_name(username: String):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	Server.players[sender_id]["username"] = username
	player_list_changed.rpc(Server.players)

@rpc("any_peer", "call_local", "reliable")
func selected_character(type: int, skin: int = -1):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	Server.players[sender_id]["type"] = type
	Server.players[sender_id]["skin"] = skin
	player_list_changed.rpc(Server.players)



const characters: Dictionary[int, String] = {
	-1: "None",
	0: "Player",
	1: "Baldi",
	2: "Student",
	3: "Playtime",
	4: "Gotta Sweep",
	5: "1st Prize",
	6: "Arts & Crafters",
	7: "Principal of the Thing",
	8: "Beans"
}

const icons = {
	-1: "res://select_screen/thumb/none.png",
	0: "res://select_screen/thumb/player.png",
	1: "res://select_screen/thumb/baldi.png",
	3: "res://select_screen/thumb/playtime.png",
	4: "res://select_screen/thumb/sweep.png",
	5: "res://select_screen/thumb/1st_prize.png",
	6: "res://select_screen/thumb/arts_and_crafters.png",
	7: "res://select_screen/thumb/principal.png",
	8: "res://select_screen/thumb/beans.png"
}

@rpc("authority", "call_local", "reliable")
func player_list_changed(up_players: Dictionary):
	if Server.round_started: return
	up_players.values().sort_custom(func(a, b): return a.get("points") > b.get("points"))
	for player in up_players.values():
		var id = player.get("id")

		var username = player.get("username")
		var character = player.get("type")
		var skin = player.get("skin")
		var points = player.get("points")
		var text = username
		if id == 1: text += " (HOST)"
		text += " - %d Points" % points
		var icon: Texture2D = null
		if character == 2:
			icon = load("res://select_screen/thumb/students/%d.png" % (skin if skin != -1 else 0))
		else:
			icon = load(icons[character])
		var c = Server.get_id_instance(id)
		if c.type != Server.TYPE.PLAYER: continue
		c.get_node("NameLabel").text = text
		c.get_node("NameLabel").show()
		c.get_node("NameLabel/Character").texture = icon
		c.get_node("UI/SelectedCharacter").texture = icon
		c.get_node("UI/SelectedCharacter").show()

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
