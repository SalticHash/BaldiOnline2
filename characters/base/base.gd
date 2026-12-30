extends CharacterBody3D
class_name BaseController
@export var type: Server.TYPE = Server.TYPE.NONE

#region HELPERS
func is_server() -> bool:
	return Server.is_server()

func is_owner() -> bool:
	return Server.is_peer_connected() and id == multiplayer.get_unique_id()
#endregion

var override_velocity: Node3D = null
var id: int = 0
var username: String = ""

@onready var camera: Camera3D = $Camera
func _enter_tree() -> void:
	$InputSync.set_multiplayer_authority(id)
	$PeerSync.set_multiplayer_authority(id)
	$InputSync.set_visibility_for(1, true)
	$OwnerSync.set_visibility_for(id, true)
	$Jumprope/RopeSync.set_visibility_for(id, true)
	$NameLabel.text = username
	if get_node_or_null("UI"): get_node("UI").hide()

var next_movement_modifier_id: int = 0
var next_combine_modifier_id: int = 0
var movement_modifiers: Dictionary[int, float] = {}
var combine_modifiers: Dictionary[int, Variant] = {}
func _physics_process(delta: float) -> void:
	if !is_server(): return
	if Input.is_action_just_pressed("activate_surprise_event"):
		Server.queue_event.rpc(BaldiTV.AnnouncementType.EVENT, "Mariah")
	update_detention_state(delta)
	jump_physics(delta)
	gum_process(delta)

#region MOVE LOGIC
func move_and_modify(ignore_combine: bool = false, direction: Vector3 = Vector3.ZERO) -> bool:
	var modifier = movement_modifiers.values().reduce(func(accum, n): return n * accum, 1.0)
	velocity *= modifier
	var carry = combine_modifiers.values().reduce(func(accum, n): return accum + n.get("velocity"), Vector3.ZERO)
	if ignore_combine:
		var out_direction = carry.normalized()
		var d = direction.dot(out_direction)
		if d <= 0.0: d = 0.1
		velocity = velocity + carry * d
	else: velocity += carry
	var v: bool = move_and_slide()
	global_position.y = jump_y
	return v

func add_movement_modifier(modifier: float) -> int:
	var mid = next_movement_modifier_id
	next_movement_modifier_id += 1
	movement_modifiers[mid] = modifier
	return mid

func remove_movement_modifier(mid: int) -> int:
	if movement_modifiers.has(mid): movement_modifiers.erase(mid)
	return -1

func add_combine_modifier(modifier: Variant) -> int:
	var mid = next_combine_modifier_id
	next_combine_modifier_id += 1
	combine_modifiers[mid] = modifier
	return mid

func remove_combine_modifier(mid: int) -> int:
	if combine_modifiers.has(mid): combine_modifiers.erase(mid)
	return -1

#endregion

func _process(delta: float) -> void:
	$GumWad.visible = gum_time > 0.0
	if !is_owner(): return
	update_rope()
	update_points(delta)
	update_detention()
	update_gum()

#region JUMP_LOGIC
var jumping_rope: bool = false # Synced with owner
var jump_count = 0 # Synced with owner
var playtime_inst = null
var jumping = false
var jump_rope_award: int = 25
var jump_velocity = 0.0
var jump_y = 0.0
func jump_physics(delta): # Auth
	jump_y = clampf(jump_y + jump_velocity * delta, 0.0, 1.0)
	if jumping:
		jump_velocity -= 2.0 * delta
		if jump_y <= 0.0 and jump_velocity < 0:
			jumping = false
	else:
		jump_velocity = 0.0
		jump_y = 0.0

func update_rope(): # Owner
	$Jumprope/Label.text = "%d/5" % jump_count
	$Jumprope.visible = jumping_rope

@rpc("any_peer", "call_local", "reliable")
func jump(): # Invoked by owner, run in auth
	if !is_server(): return
	if !jumping_rope: return
	if jumping: return
	jumping = true
	jump_velocity = 1.0

func count_jump(): # Connected to frame_changed in auth
	if !is_server(): return
	if jumping:
		jump_count += 1
		playtime_inst.play_sound.rpc(str(jump_count))
		if jump_count == 5: finish_jumping_rope()
	else:
		jump_count = 0
		playtime_inst.play_sound.rpc("oops")
		jump_rope_award -= 5
		if is_in_group(&"player"):
			Server.alert_baldi(10, self)

@rpc("authority", "call_local", "reliable")
func jump_rope(): # Invoked by auth, run in owner
	$Jumprope/Rope/AnimationPlayer.play("rope")

@rpc("authority", "call_local", "reliable")
func finish_jump_rope(): # Invoked by auth, run in owner
	$Jumprope/Rope/AnimationPlayer.play("RESET")

func start_jumping_rope(inst): # Called by auth
	playtime_inst = inst
	jumping_rope = true
	$Jumprope/Rope/AnimationPlayer.play("rope")
	jump_rope.rpc_id(id)
	jump_count = 0
	jump_rope_award = 25

func finish_jumping_rope(): # Called by auth
	if jump_rope_award > 0:
		add_points(jump_rope_award)
		jump_rope_award = 0
	playtime_inst.finished()
	jumping_rope = false
	jump_count = 0
	$Jumprope/Rope/AnimationPlayer.play("RESET")
	finish_jump_rope.rpc_id(id)
	playtime_inst = null

#endregion

func reach_squared() -> float:
	var v = (-$Camera/InteractRay.target_position.z + 1.0)
	return v * v

func prepare_exit_server() -> void:
	$OwnerSync.set_visibility_for(id, false)
	$ServerSync.public_visibility = false
	$Jumprope/RopeSync.set_visibility_for(id, false)

@rpc("authority","call_local", "reliable")
func prepare_exit_client() -> void:
	$InputSync.set_visibility_for(1, false)
	$PeerSync.public_visibility = false

#region POINTS
var points: int = 0 :
	set(v):
		var last_points = points
		points = v
		if !Server.is_server(): return
		Server.set_points(id, points)
		var change = points - last_points
		add_points_owner.rpc_id.call_deferred(id, change)
		save_points.rpc_id.call_deferred(id, points)
		
func add_points(amount: int):
	if !is_server():
		push_error("Add points is a server function")
		return
	points += amount

@rpc("authority", "call_local", "reliable")
func save_points(point: int) -> void:
	Settings.points = point
	Settings.save_settings()

var queued_points: int = 0
var current_points: float = 0.0
var last_queued_points: int = 0
var target_points: int = 0
@rpc("authority", "call_local", "reliable")
func add_points_owner(amount: int):
	if amount == 0: return
	queued_points += amount
	if queued_points >= 0:
		$Points/Increment.text = "+%d" % queued_points
		$Points/Increment/Animation.stop()
		$Points/Increment/Animation.advance(0.0)
		$Points/Increment/Animation.play("apply_positive")
	else:
		$Points/Bell.play()
		$Points/Increment.text = "-%d" % abs(queued_points)
		$Points/Increment/Animation.stop()
		$Points/Increment/Animation.advance(0.0)
		$Points/Increment/Animation.play("apply_negative")

func increment_reached(_anim_name: StringName) -> void:
	if queued_points > 0: $Points/Bell.play()
	target_points += queued_points
	last_queued_points = queued_points
	queued_points = 0

var screen_delay: float = 0.0
func update_points(delta) -> void:
	$Points.scale = Settings.gui_scale * Vector2.ONE
	current_points = move_toward(current_points, target_points, abs(last_queued_points) * delta * 10.0)
	$Points/Screen/Points.text = str(floori(current_points))
	if int(current_points) != target_points: screen_delay = 0.5
	elif screen_delay > 0.0: screen_delay -= delta
	var in_lobby_store = has_node("/root/Game/World/Map/Lobby") and global_position.z < -1.0
	if $Points/Increment/Animation.is_playing() or screen_delay > 0.0 or in_lobby_store:
		$Points/Screen.position.y = move_toward($Points/Screen.position.y, 0.0, delta * 128.0 )
	else:
		$Points/Screen.position.y = move_toward($Points/Screen.position.y, 64.0, delta * 128.0 )
#endregion

#region DETENTION
enum GUILT_REASON {
	NONE,
	TIME_OUT,
	ESCAPE,
	FACULTY,
	RUN,
	LOCKERS,
	DRINK,
	BULLY,
	WALLS,
	EAT
}

@onready var principal_detention_node: Node3D = get_node_or_null("/root/Game/World/Map/School/PrincipalOffice/PrincipalDetentionPos")
@onready var principal_detention_pos: Vector3 = principal_detention_node.global_position if principal_detention_node else Vector3.ZERO
@onready var detention_node: Node3D = get_node_or_null("/root/Game/World/Map/School/PrincipalOffice/DetentionPos")
@onready var detention_pos: Vector3 = detention_node.global_position if detention_node else Vector3.ZERO 
var in_principal_office: bool = false
var detention_time: float = 0.0
var detention_duration: int = 10
var real_detention_duration: float = 0.0
var sentenced: bool = false
var guilt_time: float = 0.0
var guilt_reason: GUILT_REASON = GUILT_REASON.NONE
func go_to_detention() -> void:
	sentenced = false
	global_position = detention_pos
	in_principal_office = true
	got_detention.rpc_id(id)
	if detention_duration < 60: detention_duration += 5
	else: detention_duration = 99
	real_detention_duration = float(detention_duration) / 1.25
	detention_time = real_detention_duration
	if type == Server.TYPE.PLAYER:
		Server.alert_baldi(95, self, detention_pos)

@rpc("authority", "call_local", "reliable")
func got_detention():
	rotation = detention_node.rotation

func update_detention():
	$Status.update_gauge("time", detention_time, real_detention_duration)

func update_detention_state(delta: float) -> void:
	if in_principal_office:
		guilt_time = 0.0
		guilt_reason = GUILT_REASON.NONE
	if detention_time > 0.0:
		detention_time -= delta
		if !in_principal_office:
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.ESCAPE
	if Server.time_out:
		guilt_time = 1.0
		guilt_reason = GUILT_REASON.TIME_OUT
	if guilt_time > 0.0: guilt_time -= delta
#endregion

#region GUM
var gum_time = 0.0
var gum_modifier_id: int = -1
func gum_up():
	remove_movement_modifier(gum_modifier_id)
	gum_modifier_id = add_movement_modifier(0.25)
	gum_time = 10.0

func gum_process(delta):
	if gum_time > 0.0: gum_time -= delta
	else: gum_modifier_id = remove_movement_modifier(gum_modifier_id)

func update_gum():
	$Gum.visible = gum_time > 0.0
	$Status.update_gauge("gum", gum_time)
#endregion
