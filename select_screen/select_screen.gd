extends Control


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
