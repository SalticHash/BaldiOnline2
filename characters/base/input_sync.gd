extends MultiplayerSynchronizer
class_name BaseInputSync

@onready var player: BaseController = get_parent()

func _ready() -> void:
	if !is_multiplayer_authority():
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	await player.ready
	player.camera.make_current()
	if OS.has_feature("mobile"):
		%Touch.show()
		%TouchArea.gui_input.connect(_touch_input)
	
	%Points.show()
	%Points/Increment/Animation.animation_finished.connect(player.increment_reached)
	
const SENS_MULTIPLIER = 0.00115191730375644
func _unhandled_input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("click"):
		player.jump.rpc_id(1)
	
	if event is InputEventKey and event.is_pressed() and !event.is_echo():
		match event.keycode:
			KEY_F11:
				if get_window().mode == Window.MODE_WINDOWED:
					get_window().mode = Window.MODE_FULLSCREEN
				else:
					get_window().mode = Window.MODE_WINDOWED
			KEY_F10:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED \
				if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE\
				else Input.MOUSE_MODE_VISIBLE
	
	if event is InputEventMouseMotion and !OS.has_feature("mobile"):
		var mouse_motion = 0.0
		mouse_motion = -event.screen_relative.x
		player.rotate_y(mouse_motion * Settings.screen_sensitivity * SENS_MULTIPLIER)


var last_touch_idx: int = -1
var last_touch_epoch: int = 0 
func _touch_input(event: InputEvent) -> void:
	if (player.type == Server.TYPE.PLAYER and player.selecting) or Settings.visible: return
	if event is InputEventScreenTouch:
		if event.is_pressed():
			last_touch_idx = event.index
			last_touch_epoch = Time.get_ticks_msec()
			
		elif event.index == last_touch_idx:
			var delta = Time.get_ticks_msec() - last_touch_epoch
			if delta > 350:
				last_touch_idx = -1
				return
			Input.action_press("click")
			Input.action_release("click")
			player.jump.rpc_id(1)
	if event is InputEventScreenDrag:
		var touch_motion = 0.0
		touch_motion = -event.screen_relative.x 
		player.rotate_y(touch_motion * Settings.screen_sensitivity * SENS_MULTIPLIER)
		
