extends Control



#region OtherPlaceSettings
var selecting: bool = false
var entering_main_manually: bool = false
var username: String = "NULL"
var character: int = 0
var skin: int = 0
var last_ip: String = "" 
var points: int = 50

var flee: bool = false
#endregion

func _ready() -> void:
	hide()
	load_settings()
	get_window().size_changed.connect(refresh_gui_scale)
	get_tree().tree_changed.connect(func(): move_to_front.call_deferred())
	refresh_gui_scale()

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("open_settings"):
		if visible: close()
		else: open()

func open() -> void:
	if Settings.selecting: return
	show()
	if Server.is_server():
		menu_names = ["General Settings", "IP Settings", "Voice Chat", "Stats"]
		menus = [%GeneralSettings, %IPSettings, %VoiceSettings, %Stats]
		%IPList.show()
		%IPList.clear()
		for ip in IP.get_local_addresses():
			%IPList.add_item(ip)
	else:
		menu_names = ["General Settings", "Voice Chat", "Stats"]
		menus = [%GeneralSettings, %VoiceSettings, %Stats]
	
	%Exit.visible = Server.is_peer_connected()
	
	menu_page = menu_page
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	hide()

func refresh_gui_scale() -> void:
	gui_scale = get_window().size.y / 360.0

signal gui_scale_changed(value: float)
var gui_scale: float = 1.0 :
	set(v): 
		gui_scale = v
		%IPList.add_theme_font_size_override("font_size", 17 * gui_scale)
		%IPList.add_theme_constant_override("h_separation", 32 * gui_scale)
		%IPList.add_theme_constant_override("v_separation", 8 * gui_scale)
		gui_scale_changed.emit(gui_scale)

#region MenuChanging
var menu_names = []
@onready var menus = []
var menu_page: int = 0 :
	set(v):
		menu_page = wrapi(v, 0, menus.size())
		%Title.text = menu_names[menu_page]
		%Right.text = menu_names[wrapi(menu_page + 1, 0, menus.size())]
		%Left.text = menu_names[wrapi(menu_page - 1, 0, menus.size())]
		if !is_node_ready(): return
		for menu in menus:
			menu.hide()
		menus[menu_page].show()

func _on_change_menu_left_pressed() -> void: menu_page -= 1
func _on_change_menu_right_pressed() -> void: menu_page += 1
#endregion

#region SAVING
func save_settings():
	if loading_settings: return
	var save_file = FileAccess.open("user://settings.json", FileAccess.WRITE)
	var json_string = JSON.stringify({
		"screen_sensitivity": screen_sensitivity,
		"flee": flee,
		"username": username,
		"character": character,
		"skin": skin,
		"points": points,
		"last_ip": last_ip,
		"skip_main_menu": skip_main_menu,
		"voice_volume": voice_volume,
		"mic_volume": mic_volume,
		"voice_chat_active": voice_chat_active,
		"mic_active": mic_active
	})
	save_file.store_string(json_string)

var loading_settings: bool = false
func load_settings():
	if not FileAccess.file_exists("user://settings.json"):
		save_settings()
		return
	loading_settings = true

	var save_file = FileAccess.open("user://settings.json", FileAccess.READ)
	var json = JSON.new()
	var json_string = save_file.get_as_text()
	var parse_result = json.parse(json_string)
	
	if not parse_result == OK:
		loading_settings = false
		save_settings()
		push_warning("JSON Parse Error: ", json.get_error_message(), " in ", json_string, " at line ", json.get_error_line())
		return
	
	var data: Dictionary = json.data
	flee = data.get("flee", false)
	character = data.get("character", 0)
	skin = data.get("skin", 0)
	username = data.get("username", "Player #%d" % randi())
	points = data.get("points", 50)
	last_ip = data.get("last_ip", "")
	screen_sensitivity = data.get("screen_sensitivity", 2.5)
	skip_main_menu = data.get("skip_main_menu", false)
	voice_volume = data.get("voice_volume", 1.0)
	mic_volume = data.get("mic_volume", 1.0)
	voice_chat_active = data.get("voice_chat_active", true)
	mic_active = data.get("mic_active", true)
	
	%Points.text = "Points: %d" % points
	%SensSlider.set_bar_on_value(screen_sensitivity)
	%SkipIntro.button_pressed = skip_main_menu
	%VoiceSlider.set_bar_on_value(voice_volume)
	%MicVolSlider.set_bar_on_value(mic_volume)
	%VoiceActive.button_pressed = voice_chat_active
	%MicOn.button_pressed = mic_active
	
	loading_settings = false
#endregion






#region GeneralSettings
var screen_sensitivity: float = 2.5
var skip_main_menu: bool = false

func sensitivity_value_changed(value: float) -> void:
	screen_sensitivity = value
	save_settings()

func _on_skip_expand_button_mouse_entered() -> void: %SkipLabelUnderline.show()
func _on_skip_expand_button_mouse_exited() -> void: %SkipLabelUnderline.hide()
func _on_skip_expand_button_pressed() -> void:
	%SkipIntro.button_pressed = !%SkipIntro.button_pressed
	skip_main_menu = %SkipIntro.button_pressed
	save_settings()

func exit() -> void:
	if Server.round_started and is_multiplayer_authority():
		Server.player_exited.emit("Force")
		close()
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hide()
	
	get_node("/root/Game").disconnect_multiplayer()
#endregion

#region IPSettings
func _on_ip_selected(index: int) -> void:
	DisplayServer.clipboard_set(%IPList.get_item_text(index))
	%IPList.deselect_all()
#endregion

#region VoiceSettings
signal voice_settings_changed
var voice_chat_active: bool = true
var mic_active: bool = true
var voice_volume: float = 1.0
var mic_volume: float = 1.0
func _on_voice_slider_value_changed(value: float) -> void:
	if value == 0.01 and voice_volume != value:
		%VoiceActive.button_pressed = false
		voice_chat_active = false
	voice_volume = value
	save_settings()
	voice_settings_changed.emit()

func _on_mic_vol_slider_value_changed(value: float) -> void:
	if value == 0.01 and mic_volume != value:
		%MicOn.button_pressed = false
		mic_active = false
	mic_volume = value
	save_settings()
	voice_settings_changed.emit()

func _on_mic_on_expand_mouse_entered() -> void: %MicLabelUnderline.show()
func _on_mic_on_expand_mouse_exited() -> void:  %MicLabelUnderline.hide()
func _on_mic_on_expand_pressed() -> void:
	%MicOn.button_pressed = !%MicOn.button_pressed
	mic_active = %MicOn.button_pressed
	save_settings()
	voice_settings_changed.emit()

func _on_voice_active_expand_mouse_entered() -> void: %VoiceActiveUnderline.show()
func _on_voice_active_expand_mouse_exited() -> void:  %VoiceActiveUnderline.hide()
func _on_voice_active_expand_pressed() -> void:
	%VoiceActive.button_pressed = !%VoiceActive.button_pressed
	voice_chat_active = %VoiceActive.button_pressed
	save_settings()
	voice_settings_changed.emit()
#endregion
