extends Control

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


var lastp
@rpc("authority", "call_local", "reliable")
func player_list_changed(up_players: Dictionary):
	if Server.round_started: return
	lastp = up_players
	%PlayerList.clear()
	up_players.values().sort_custom(func(a, b): return a.get("points") > b.get("points"))
	for player in up_players.values():
		var id = player.get("id")

		var username = player.get("username")
		var character = player.get("type")
		var skin = player.get("skin")
		var points = player.get("points")
		var text = "%s (%s)" % [username, characters[character]]
		if id == 1: text += " (HOST)"
		text += " - %d Points" % points
		var icon: Texture2D = null
		if character == 2:
			icon = load("res://select_screen/thumb/students/%d.png" % (skin if skin != -1 else 0))
		else:
			icon = load(icons[character])
		var c = Server.get_id_instance(id)
		if c.type == Server.TYPE.PLAYER:
			c.get_node("NameLabel").text = username
			c.get_node("NameLabel").show()
			c.get_node("NameLabel/Character").texture = icon
			c.get_node("UI/SelectedCharacter").texture = icon
			c.get_node("UI/SelectedCharacter").show()
		%PlayerList.add_item(text, icon, false)


func _ready() -> void:
	%StudentSkin.select(0)
	await multiplayer.connected_to_server
	%Username.text = "Player #" + str(multiplayer.get_unique_id())

func _on_character_item_selected(index: int) -> void:
	%StudentSkin.visible = index == 2
	%Deselect.disabled = false
	get_parent().selected_character.rpc_id(1, index, get_student_skin() if index == 2 else -1)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Server.get_id_instance(multiplayer.get_unique_id()).selecting = false

	hide()

func _on_deselect_pressed() -> void:
	%Deselect.disabled = true
	
	%Character.deselect_all()
	%StudentSkin.hide()
	get_parent().selected_character.rpc_id(1, -1)

func _on_student_skin_item_selected(index: int) -> void:
	var icon = %StudentSkin.get_item_icon(index)
	%Character.set_item_icon(2, icon)
	get_parent().selected_character.rpc_id(1, 2, get_student_skin())

func get_student_skin() -> int:
	var idx = %StudentSkin.get_selected_items()[0]
	var i: Texture2D = %StudentSkin.get_item_icon(idx)
	var p: String = i.resource_path
	var skin = p.replace("res://select_screen/thumb/students/", "").left(-4)
	return int(skin)

func _on_username_text_submitted(new_text: String) -> void:
	get_parent().selected_name.rpc_id(1, new_text)
