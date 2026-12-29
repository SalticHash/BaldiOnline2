extends Control


var screen_sensitivity: float = 1.0
var flee: bool = false
var skip_main_menu: bool = true
var username: String = ""
var character: int = 0
var skin: int = 0
var last_ip: String = ""
func _ready() -> void:
	load_settings()
	hide()
	%Sensitivity.value_changed.connect(sensitivity_value_changed)
	%Close.pressed.connect(close)
	%Exit.pressed.connect(exit)
	%IPList.item_selected.connect(func(index):
		DisplayServer.clipboard_set(%IPList.get_item_text(index)))
	gui_scale_signals()
	size_changed()
	get_tree().tree_changed.connect(func(): move_to_front.call_deferred())

func exit() -> void:
	if Server.round_started and is_multiplayer_authority():
		Server.player_exited.emit("Force")
		close()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hide()
	
	get_node("/root/Game").disconnect_multiplayer()

func open() -> void:
	show()
	if Server.is_server():
		%IPList.show()
		%IPList.clear()
		for ip in IP.get_local_addresses():
			%IPList.add_item(ip)
	else:
		%IPList.hide()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	hide()

func _process(_delta: float) -> void:
	gui_scale = get_window().size.y / 360.0
	update_timer_text()
	if Input.is_action_just_pressed("open_settings"):
		if visible: close()
		else: open()

func sensitivity_value_changed(value: float) -> void:
	%SensitivityValue.text = "(%.3f)" % value
	screen_sensitivity = value
	save_settings()


#region GUI_SCALE
var warning: bool = false
var last_gui_scale: float = 1.0
signal gui_scale_changed
var gui_scale: float = 1.0 :
	set(v): 
		if v == gui_scale: return
		gui_scale = v
		gui_scale_changed.emit()

func gui_scale_signals() -> void:
	%GUIScale.drag_ended.connect(drag_gui_scale)
	%ApplyGUIScale.pressed.connect(apply_gui_scale)
	%GUITimer.timeout.connect(revert_gui_scale)
	%RevertGUIScale.pressed.connect(revert_gui_scale)
	gui_scale_changed.connect(size_changed)
	get_window().size_changed.connect(size_changed)

func size_changed() -> void:
	var window_size = get_window().size
	anchor_bottom = 0.0
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	set_deferred(&"size", window_size / gui_scale)
	set_deferred(&"position", Vector2.ZERO)
	scale = gui_scale * Vector2.ONE

func drag_gui_scale(value_changed: bool) -> void:
	if !value_changed: return
	if warning: return
	var v = %GUIScale.value
	var rv = (v - 2) if v >= 3 else (1.0 / ((2 - v) + 2))
	last_gui_scale = gui_scale
	gui_scale = rv
	%GUIScaleText.text = "Set to: %.2fx" % rv
	$GUIScaleWarning.show()
	warning = true
	$Settings.hide()
	%GUITimer.start()

func apply_gui_scale() -> void:
	warning = false
	save_settings()
	%GUIScaleWarning.hide()
	%GUITimer.stop()
	$Settings.show()

func revert_gui_scale() -> void:
	warning = false
	gui_scale = last_gui_scale
	var lv = last_gui_scale
	%GUIScale.value = (lv + 2) if lv >= 1.0 else (2.0 - (1.0 / (lv))) + 2
	%GUIScaleWarning.hide()
	%GUITimer.stop()
	$Settings.show()
	

func update_timer_text() -> void:
	%GUIScaleRevertTime.text = "%ds" % (%GUITimer.time_left + 1.0)
#endregion

#region SAVING
func save_settings():
	var save_file = FileAccess.open("user://settings.json", FileAccess.WRITE)
	var json_string = JSON.stringify({"screen_sensitivity": screen_sensitivity, "flee": flee, "username": username, "character": character, "skin": skin})
	save_file.store_string(json_string)

func load_settings():
	if not FileAccess.file_exists("user://settings.json"):
		save_settings()
		return

	var save_file = FileAccess.open("user://settings.json", FileAccess.READ)
	var json = JSON.new()
	var json_string = save_file.get_as_text()
	var parse_result = json.parse(json_string)
	
	if not parse_result == OK:
		save_settings()
		print("JSON Parse Error: ", json.get_error_message(), " in ", json_string, " at line ", json.get_error_line())
		return
	
	var data: Dictionary = json.data
	#gui_scale = data.get("gui_scale", 1.0)
	flee = data.get("flee", false)
	character = data.get("character", 0)
	skin = data.get("skin", 0)
	username = data.get("username", "")
	screen_sensitivity = data.get("screen_sensitivity", 1.0)
	%SensitivityValue.text = "(%.3f)" % screen_sensitivity
	%Sensitivity.value = screen_sensitivity
	%GUIScale.value = gui_scale
#endregion
