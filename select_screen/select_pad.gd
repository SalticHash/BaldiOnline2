extends Control


func size_changed() -> void:
	var window_size = get_window().size
	anchor_bottom = 0.0
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	size = window_size / Settings.gui_scale
	scale = Settings.gui_scale * Vector2.ONE


var selected_idx: int = 0
var skin = 0 :
	set(value):
		skin = wrapi(value, 0, 11)
		$Pad/Icons/Student.texture = load("select_screen/thumb/students/%d.png" % skin)

func _ready() -> void:
	Settings.gui_scale_changed.connect(size_changed)
	get_window().size_changed.connect(size_changed)
	size_changed()
	
	$Username.text_changed.connect(_on_username_text_submitted)
	$Pad/Go.pressed.connect(close)
	for button: TextureButton in $Pad/Buttons.get_children():
		button.pressed.connect(_on_character_item_selected.bind(int(button.name)))
	
	await multiplayer.connected_to_server
	$Username.text = "Player #" + str(multiplayer.get_unique_id())
	move_to_front.call_deferred()

func _on_character_item_selected(index: int) -> void:
	if index == selected_idx:
		if index == 2: skin += 1
		else: return
	$Pad/Background.get_child(selected_idx).color = Color.WHITE
	selected_idx = index
	$Pad/Background.get_child(index).color = Color.RED
	get_parent().selected_character.rpc_id(1, index, skin if index == 2 else 0)

func _on_username_text_submitted(new_text: String) -> void:
	get_parent().selected_name.rpc_id(1, new_text)

func open():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()

func close():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Server.get_id_instance(multiplayer.get_unique_id()).selecting = false
	hide()
