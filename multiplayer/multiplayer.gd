extends Node

var peer = OfflineMultiplayerPeer.new()

#region GAME VERSION
const VERSION_URL = "https://raw.githubusercontent.com/SalticHash/BaldiOnline2/refs/heads/main/version.txt"

func check_version():
	if OS.is_debug_build():
		newest_version = "Current"
		refresh_version()
		return
	refresh_version()
	var error = $VersionRequest.request(VERSION_URL)
	if error != OK:
		newest_version = "Loading failed!"
		refresh_version()

func _on_version_received(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray):
	if response_code == 200:
		newest_version = body.get_string_from_utf8().strip_edges()
	else:
		newest_version = "Loading failed!"
	refresh_version()

var newest_version = ""
func refresh_version() -> void:
	var installed_version = ProjectSettings.get_setting("application/config/version")
	var n = newest_version
	if newest_version == "": n = "Loading..."
	if newest_version == installed_version: n = "Current"
	%Version.text = "Your version: %s\nNewest: %s" % [installed_version, n]

#endregion
func _ready() -> void:
	check_version()
	if OS.has_feature("nofull"):
		get_window().mode = Window.MODE_WINDOWED
	%Remote.set_text(Settings.last_ip)
	
	if OS.get_name() == "Android":
		OS.request_permissions()
	multiplayer.connected_to_server.connect(connected_to_server)
	Settings.gui_scale_changed.connect(update_paste_ip_size)
	update_paste_ip_size(Settings.gui_scale)

func update_paste_ip_size(v: float):
	%PasteIP.add_theme_font_size_override("font_size", roundi(18 * v))

var next_map_idx: int = 0
const maps = [
	"res://level/maps/classic.tscn",
	"res://level/maps/original.tscn",
	"res://level/maps/level_3.tscn",
]
var lobby = "res://level/maps/lobby.tscn"

@rpc("authority", "call_remote", "reliable")
func kick():
	disconnect_multiplayer(true)

func disconnect_multiplayer(max_players: bool = false):
	if max_players:
		Elevator.set_text("ERROR", "Server full")
		await get_tree().create_timer(2.0).timeout
	else:
		Elevator.set_text("EXIT", "Manual disconnect")
	await Elevator.play("appear")
	await Elevator.play("close")
	get_tree().change_scene_to_file("res://multiplayer/multiplayer.tscn")
	peer.close()
	Server.players = {}
	peer = OfflineMultiplayerPeer.new()
	#multiplayer.multiplayer_peer = peer
	Elevator.play("open")
	Elevator.play_q("disappear")

#region Host
var playerSpawner: MultiplayerSpawner
func load_world() -> void:
	$World/Map/Lobby/RandomEvent.pressed.disconnect(lobby_random_event)
	var map = load(maps[next_map_idx])
	await $World.change_map(map)
	reset_light.rpc()
	for player in Server.players.values():
		$World/PlayerSpawner.spawn(player)

var map_names: Array[String] = ["Classic", "Fun", "Tall School"]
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
	$World/Map/Lobby/RandomEvent.pressed.connect(lobby_random_event)
	for btn_idx in range($World/Map/Lobby/SelectMap.get_child_count()):
		$World/Map/Lobby/SelectMap.get_child(btn_idx).pressed.connect(func(id):
			if id == 1: next_map_idx = btn_idx
			$World/Map/Lobby/MapScreen/Name.text = map_names[next_map_idx]
		)
	$World/Map/Lobby/SelectButton.pressed.connect(func(id):
		show_select_screen.rpc_id(id)
	)
	player_list_changed.rpc(Server.players)

const RANDOM_BUTTON_EVENTS = ["MysteryRoom", "Fog", "Mariah", "Party"]
func lobby_random_event(id: int) -> void:
	var inst = Server.get_id_instance(id)
	if !is_instance_valid(inst): return
	if Server.event_time > 0.0: return
	if inst.points < 100: return
	inst.add_points(-100)
	Server.queue_event.rpc(BaldiTV.AnnouncementType.EVENT, RANDOM_BUTTON_EVENTS.pick_random())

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

var trying_or_connected: bool = false
var creating_host: bool = false
const MAX_PLAYERS: int = 20
func _on_host_pressed() -> void:
	if trying_or_connected or creating_host: return
	multiplayer.connection_failed.connect(connection_failed)
	trying_or_connected = true
	creating_host = true
	Elevator.set_text("HOST", "Creating...")
	await Elevator.play("appear")
	await Elevator.play("close")
	peer = ENetMultiplayerPeer.new()
	var e = peer.create_server(8080, MAX_PLAYERS + 5)
	if e != OK:
		Elevator.set_text("ERROR", "Couldn't create!")
		await get_tree().create_timer(2.0).timeout
		Elevator.play("open")
		Elevator.play_q("disappear")
		multiplayer.connection_failed.disconnect(connection_failed)
		trying_or_connected = false
		creating_host = false
		return
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_disconnected.connect(peer_disconnected)
	Server.player_exited.connect(player_exited)
	await load_lobby()
	$UI.hide()
	connected.rpc_id(1, Settings.character, Settings.skin, Settings.username, Settings.points)
	Elevator.play("open")
	Elevator.play_q("disappear")
	
func peer_disconnected(id: int):
	connect_message.rpc(Server.players.get(id, {"username": ""}).get("username", ""), false)
	Server.players.erase(id)
	var n = Server.get_id_instance(id)
	if is_instance_valid(n) and n.is_inside_tree(): n.queue_free()


@rpc("authority", "call_local", "reliable")
func show_select_screen():
	$SelectPad.open()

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



@rpc("any_peer", "call_local", "reliable")
func connected(character, skin, username, points):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	var player = {
		"id": sender_id,
		"username": username,
		"type": character,#1 if sender_id != 1 else 0,
		"skin": skin,
		"points": points
	}
	if Server.players.size() >= MAX_PLAYERS:
		kick.rpc_id(sender_id)
		await get_tree().create_timer(5.0).timeout
		if multiplayer.get_peers().has(sender_id):
			multiplayer.multiplayer_peer.disconnect_peer(sender_id, true)
		return
	
	Server.players[sender_id] = player
	var p = player.duplicate()
	if $World/Map.has_node("Lobby"): p.set("type", 0)
	$World/PlayerSpawner.spawn(p)
	player_list_changed.rpc(Server.players)
	connect_message.rpc(username, true)

@rpc("any_peer", "call_local", "reliable")
func selected_name(username: String):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	player_list_changed.rpc(Server.players)
	if Server.players.has(sender_id):
		Server.players[sender_id]["username"] = username

@rpc("any_peer", "call_local", "reliable")
func selected_character(type: int, skin: int = -1):
	if !is_multiplayer_authority(): return
	var sender_id = multiplayer.get_remote_sender_id()
	if !Server.players.has(sender_id): return
	Server.players[sender_id]["type"] = type
	Server.players[sender_id]["skin"] = skin
	player_list_changed.rpc(Server.players)

#endregion

#region Client

func _on_connect_pressed() -> void:
	if trying_or_connected: return
	if %Remote.text == "": return
	Settings.last_ip = %Remote.text
	Settings.save_settings()
	trying_or_connected = true
	Elevator.set_text("JOIN", "Connecting...")
	Elevator.play("appear")
	Elevator.play_q("close")
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(%Remote.text, 8080)
	if err != OK:
		Elevator.set_text("ERROR", "Couldn't connect...")
		await get_tree().create_timer(2.0).timeout
		Elevator.play("open")
		Elevator.play_q("disappear")
		trying_or_connected = false
		return
	multiplayer.multiplayer_peer = peer


func connected_to_server():
	Elevator.play("open")
	Elevator.play_q("disappear")
	$UI.hide()
	connected.rpc_id(1, Settings.character, Settings.skin, Settings.username, Settings.points)
	multiplayer.server_disconnected.connect(server_disconnected)


func connection_failed():
	trying_or_connected = false
	Elevator.set_text("ERROR", "Connection failed")
	await get_tree().create_timer(2.0).timeout
	Elevator.play("open")
	Elevator.play_q("disappear")
	peer.close()
	peer = OfflineMultiplayerPeer.new()
	multiplayer.multiplayer_peer = peer

func server_disconnected():
	if multiplayer.server_disconnected.is_connected(server_disconnected):
		multiplayer.server_disconnected.disconnect(server_disconnected)
	
	trying_or_connected = false
	Server.end_round()
	Elevator.set_text("ERROR", "Server disconnect")
	await get_tree().create_timer(2.0).timeout
	await Elevator.play("appear")
	await Elevator.play("close")
	get_tree().change_scene_to_file("res://multiplayer/multiplayer.tscn")
	peer.close()
	peer = OfflineMultiplayerPeer.new()
	#multiplayer.multiplayer_peer = peer
	Elevator.play_q("open")
	Elevator.play("disappear")




#endregion
# Multiplayer connection and info mamager


func _on_button_pressed() -> void:
	%Remote.set_text(DisplayServer.clipboard_get().strip_edges())
	Settings.last_ip = %Remote.text
	Settings.save_settings()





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
		if !is_instance_valid(c) and c.type != Server.TYPE.PLAYER: continue
		c.get_node("NameLabel").text = text
		c.get_node("NameLabel").show()
		c.get_node("NameLabel/Character").texture = icon
		c.get_node("UI/SelectedCharacter").texture = icon
		c.get_node("UI/SelectedCharacter/Username").text = username
		c.get_node("UI/SelectedCharacter").show()

var default_light_tex: ImageTexture
@rpc("authority", "call_local", "reliable")
func reset_light():
	var light_img = Image.create_empty(1, 1, false, Image.FORMAT_L8)
	light_img.fill(Color.WHITE)

	default_light_tex = ImageTexture.create_from_image(light_img)

	var origin = Vector2(0, 0)
	var size = Vector2(1, 1)
	RenderingServer.global_shader_parameter_set("light_map", default_light_tex)
	RenderingServer.global_shader_parameter_set("map_origin", origin)
	RenderingServer.global_shader_parameter_set("map_size", size)


func _on_character_pressed() -> void:
	if trying_or_connected: return
	$SelectPad.open()


func _on_back_pressed() -> void:
	if creating_host: return
	if trying_or_connected:
		multiplayer.connection_failed.disconnect(connection_failed)
		Elevator.play("open")
		Elevator.play_q("disappear")
		peer.close()
		Server.players = {}
		peer = OfflineMultiplayerPeer.new()
		trying_or_connected = false
		return
	Settings.entering_main_manually = true
	get_tree().change_scene_to_file("res://main_menu/main_menu.tscn")


@rpc("authority", "call_local", "reliable")
func connect_message(username: String, is_connection: bool) -> void:
	var n = $JoinUI/List/Message.duplicate()
	var dname = ("\"%s\""% username) if username.length() > 0 else "Player"
	n.label_settings = n.label_settings.duplicate()
	$JoinUI/List.add_child(n)
	n.show()
	if is_connection:
		n.label_settings.font_color = Color.GREEN
		n.text = "%s has joined the game!" % dname
		$JoinUI/Connect.play()
	else:
		n.label_settings.font_color = Color.RED
		n.text = "%s disconnected..." % dname
		$JoinUI/Disconnect.play()
	await get_tree().create_timer(2.5).timeout
	n.queue_free()


func _on_settings_pressed() -> void:
	Settings.open()
