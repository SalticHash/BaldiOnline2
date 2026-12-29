extends Control


var selected_idx: int = 0
var skin = 0 :
	set(value):
		skin = wrapi(value, 0, 11)
		%Student.texture = load("select_screen/thumb/students/%d.png" % skin)

func _ready() -> void:
	$Username/LineEdit.text_changed.connect(_on_username_text_submitted)
	%Go.pressed.connect(close)
	for i in range(9):
		var button = %Buttons.get_child(i)
		var bg = %Background.get_child(i)
		button.pressed.connect(_on_character_item_selected.bind(i))
		bg.gui_input.connect(bg_select_input.bind(i))

	await multiplayer.connected_to_server
	if Settings.username == "":
		$Username/LineEdit.text = "Player #" + str(multiplayer.get_unique_id())
		_on_username_text_submitted($Username/LineEdit.text)

func bg_select_input(event: InputEvent, idx: int):
	if event is InputEventMouseButton and event.is_pressed(): 
		_on_character_item_selected(idx)
	if event is InputEventScreenTouch and event.is_pressed():
		_on_character_item_selected(idx)
func _on_character_item_selected(index: int) -> void:
	if index == selected_idx:
		if index == 2: skin += 1
		else: return
	%Background.get_child(selected_idx).color = Color.WHITE
	selected_idx = index
	%Background.get_child(index).color = Color.RED
	Settings.character = selected_idx
	Settings.skin = skin
	get_parent().selected_character.rpc_id(1, index, skin if index == 2 else 0)
	$Pressed.play()

func _on_username_text_submitted(new_text: String) -> void:
	Settings.username = new_text
	get_parent().selected_name.rpc_id(1, new_text)
	$Username/InputText.text = $Username/LineEdit.text
	$Type.play()

func open():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()

func close():
	Settings.save_settings()
	$Go.play()
	Server.get_id_instance(multiplayer.get_unique_id()).selecting = false
	hide()

func _process(_delta: float) -> void:
	$Username/LineEdit.deselect()
	$Username/LineEdit.caret_column = $Username/LineEdit.text.length()
