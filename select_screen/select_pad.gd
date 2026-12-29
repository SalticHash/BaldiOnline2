extends Control


var selected_idx: int = 0
var skin = 0 :
	set(value):
		skin = wrapi(value, 0, 11)
		%Student.texture = load("select_screen/thumb/students/%d.png" % skin)

func _ready() -> void:
	%Go.pressed.connect(close)
	for i in range(10):
		var button = %Buttons.get_child(i)
		var bg = %Background.get_child(i)
		button.pressed.connect(_on_character_item_selected.bind(i))
		bg.gui_input.connect(bg_select_input.bind(i))

func bg_select_input(event: InputEvent, idx: int):
	var button = %Buttons.get_child(idx)
	if event is InputEventMouseButton and event.is_pressed(): 
		button.press()
	if event is InputEventScreenTouch and event.is_pressed():
		button.press()

func _on_character_item_selected(index: int) -> void:
	if index == selected_idx:
		if index == 2: skin += 1
		else: return
	%Background.get_child(selected_idx).color = Color.WHITE
	selected_idx = index
	%Background.get_child(index).color = Color.RED
	Settings.character = selected_idx
	Settings.skin = skin
	if Server.is_peer_connected(): get_parent().selected_character.rpc_id(1, index, skin if index == 2 else 0)

func _on_username_changed(new_text: String) -> void:
	Settings.username = new_text
	if Server.is_peer_connected(): get_parent().selected_name.rpc_id(1, new_text)

func open():
	Settings.selecting = true
	%Background.get_child(selected_idx).color = Color.WHITE
	selected_idx = Settings.character
	%Background.get_child(selected_idx).color = Color.RED
	skin = Settings.skin
	%Username.set_text(Settings.username)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()

func close():
	Settings.save_settings()
	Settings.selecting = false
	hide()
