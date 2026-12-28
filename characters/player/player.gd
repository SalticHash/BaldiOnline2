extends BaseController

var selecting_cooldown: float = 0.0
var selecting: bool = false :
	set(v):
		selecting = v
		if selecting: selecting_cooldown = 0.5

var lost: bool = false
var cursor_pos: int = 0
const SPEED_RUN: float = 2.4
const SPEED_WALK: float = 1.6
const STAM_LOSS_SPEED: float = 0.1
const STAM_GAIN_SPEED: float = 0.2
var running: bool = false
var inventory: Array[int] = [0, 0, 0, 0, 0]


var faculty_time: float = 0.0
var glove_time: float = 0.0
var stamina: float = 1.0 :
	set(value):
		stamina = clampf(value, 0.0, 2.0)



# Pasto
# Duracion regenerar (descansando): 3.3s
# Duracion regenerar (caminando): 10s
# Uso al correr: 0

# El resto
#Duracion regenerar (descansando): 5s
#Duracion usar (corriendo): 10s
# Uso al caminar: 0



#region SERVER
var boot_time: float = 0.0
var invisibility_potion_time: float = 0.0
var in_chalk: bool = false

var can_be_seen = true
func visibility() -> void:
	in_chalk = $ChalkArea.get_overlapping_areas().size() > 0
	#region Shadow
	var in_shadow: bool = false
	var level = get_node_or_null("/root/Game/World/Map/School")
	var map: GridMap = get_node_or_null("/root/Game/World/Map/School/Floor")
	if !level: in_shadow = false
	else:
		var strength = level.cell_strength.get(map.local_to_map(global_position), 1.0)
		in_shadow = strength <= 0.2
	#endregion
	can_be_seen = !(in_locker or in_chalk or invisibility_potion_time > 0.0 or in_shadow or lost)

func can_interact() -> bool:
	return !lost and !locker

var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	super(delta)
	if is_multiplayer_authority() or multiplayer.get_unique_id() == id:
		$Camera/InteractRay.target_position.z = -100.0 if glove_time > 0.0 else -1.0
	
	if !is_multiplayer_authority(): return
	if lost: return
	if !Server.round_started: stamina = 1.0
	if glove_time > 0.0: glove_time -= delta
	if faculty_time > 0.0: faculty_time -= delta
	if boot_time > 0.0: boot_time -= delta
	if invisibility_potion_time > 0.0: invisibility_potion_time -= delta
	if (!input_dir or locker) and stamina < 1.0:
		stamina += delta * STAM_GAIN_SPEED
	elif running and input_dir:
		stamina -= delta * STAM_LOSS_SPEED
		if guilt_time <= 0.0:
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.RUN
	visibility()
	
	if locker or (jumping_rope and !jumping): return
	var speed = SPEED_RUN if running and stamina > 0.0 else SPEED_WALK
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if teleporting: direction *= 0
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	move_and_modify(boot_time > 0.0, direction)

#region LOCKER
var in_locker: bool = false
var locker_path: NodePath = ^""
var locker: Node3D = null :
	set(v):
		locker = v
		in_locker = locker != null
		if !locker: locker_path = ^""
		else: locker_path = locker.get_path()

func enter_locker(new_locker):
	if !is_multiplayer_authority(): return
	if !new_locker: return
	
	new_locker.play_sound.rpc()
	Server.alert_baldi(78, self, new_locker.global_position)
	locker = new_locker
	entered_locker.rpc()

@rpc("authority","call_local","reliable")
func entered_locker():
	$VoiceChat/Voice.bus = &"Muffled"
	$Collision.disabled = true

@rpc("any_peer","call_local","reliable")
func exit_locker():
	if !is_multiplayer_authority(): return
	locker.play_sound.rpc()
	guilt_time = 1.0
	guilt_reason = GUILT_REASON.LOCKERS
	Server.alert_baldi(78, self, locker.get_node("SP").global_position)
	locker = null
	exited_locker.rpc()

@rpc("authority","call_local","reliable")
func exited_locker():
	$VoiceChat/Voice.bus = &"Master"
	$Collision.disabled = false

func inspected_locker(ilocker):
	if ilocker == locker:
		exit_locker()
#endregion


@rpc("any_peer", "call_local", "reliable")
func interacted():
	if !is_multiplayer_authority(): return
	if teleporting: return
	var obj: Node3D = $Camera/InteractRay.get_collider()
	if obj and obj.is_in_group("number_balloon"):
		var dir2balloon = global_position.direction_to(obj.global_position)
		var dist2 = global_position.distance_squared_to(obj.global_position)
		var dir = global_basis * Vector3.FORWARD
		if dir.dot(dir2balloon) < 0.0 or dist2 < 0.0025:
			var ignored_balloon = obj
			$Camera/InteractRay.add_exception(ignored_balloon)
			$Camera/InteractRay.force_raycast_update()
			obj = $Camera/InteractRay.get_collider()
			$Camera/InteractRay.remove_exception(ignored_balloon)
		
		
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	match interact_id:
		&"door": obj.open_door(self)
		&"storage_locker": obj.toggle_locker(self)
		&"blue_locker": enter_locker(obj)
		&"alarm_clock": obj.wind()
		&"item": obj.pickup(self)
		&"notebook": obj.pickup(self)
		&"number_balloon": grab()
		&"math_machine": give_balloon()
		&"water_fountain": drink_water()
		&"button": obj.press(multiplayer.get_remote_sender_id())
var balloon: Node3D = null
func grab():
	if !is_multiplayer_authority(): return
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if interact_id != &"number_balloon": return
	
	var new_balloon = obj
	if new_balloon.player: return
	if balloon:
		balloon.release(new_balloon.position)
	balloon = new_balloon
	if !balloon: return
	balloon.grab(self)

func give_balloon():
	if !is_multiplayer_authority(): return
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if interact_id != &"math_machine": return
	
	obj.solve(balloon)

func drink_water():
	if !is_multiplayer_authority(): return
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if interact_id != &"water_fountain": return
	
	if stamina < 1.0: stamina = 1.0
	play_sound.rpc("slurp")

@onready var bsoda = preload("res://bsoda/bsoda.tscn")
@onready var diet = preload("res://bsoda/diet.tscn")
@onready var banana = preload("res://banana/banana.tscn")
@onready var alarm_clock = preload("res://alarm_clock/alarm_clock.tscn")
@onready var spray_cloud = preload("res://spray_cloud/spray_cloud.tscn")
@onready var chalk_cloud = preload("res://chalk_cloud/chalk_cloud.tscn")
@onready var hook = preload("res://hook/hook.tscn")

var student_award: int = 100
var teleporting: bool = false
@rpc("any_peer", "call_local", "reliable")
func use_item(cursor):
	if !is_multiplayer_authority(): return
	if teleporting: return
	var item = inventory[cursor]
	var c = $Camera/InteractRay.get_collider()
	var interact_id = c.get_meta(&"interact_id") if c and c.is_in_group("interact") else null
	match item:
		ITEM.Type.NONE: return
		ITEM.Type.BSODA, ITEM.Type.DIET:
			var b = (bsoda if item == ITEM.Type.BSODA else diet).instantiate()
			b.rotation = $Camera.global_rotation
			var off = $Camera.global_basis * Vector3.FORWARD * 0.2
			b.position = global_position + off
			get_parent().get_parent().get_node("Instances").add_child(b, true)
			play_sound.rpc("bsoda")
			inventory[cursor] = ITEM.Type.NONE
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.DRINK
			Server.add_trash(global_position, &"bsoda" if item == ITEM.Type.BSODA else &"diet")
			return
		ITEM.Type.HOOK_1, ITEM.Type.HOOK_2, ITEM.Type.HOOK_3, ITEM.Type.HOOK_4, ITEM.Type.HOOK_5:
			if item == ITEM.Type.HOOK_1: inventory[cursor] = ITEM.Type.NONE
			if item == ITEM.Type.HOOK_2: inventory[cursor] = ITEM.Type.HOOK_1
			if item == ITEM.Type.HOOK_3: inventory[cursor] = ITEM.Type.HOOK_2
			if item == ITEM.Type.HOOK_4: inventory[cursor] = ITEM.Type.HOOK_3
			if item == ITEM.Type.HOOK_5: inventory[cursor] = ITEM.Type.HOOK_4
			var b = hook.instantiate()
			play_sound.rpc("hook")
			b.player = self
			b.rotation = $Camera.global_rotation
			b.position = global_position
			
			get_parent().get_parent().get_node("Instances").add_child(b, true)
		ITEM.Type.BANANA:
			var b = banana.instantiate()
			b.rotation = $Camera.global_rotation
			b.position = global_position
			b.velocity = global_basis * Vector3.FORWARD + velocity
			
			get_parent().get_parent().get_node("Instances").add_child(b, true)
			play_sound.rpc("banana")
			inventory[cursor] = ITEM.Type.NONE
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.EAT
			return
		ITEM.Type.ALARM_CLOCK:
			var cl = alarm_clock.instantiate()
			cl.position = global_position
			get_parent().get_parent().get_node("Instances")\
				.call_deferred("add_child", cl, true)
			inventory[cursor] = ITEM.Type.NONE
			return
		ITEM.Type.WD40:
			var wd = spray_cloud.instantiate()
			wd.position = global_position
			get_parent().get_parent().get_node("Instances")\
				.call_deferred("add_child", wd, true)
			inventory[cursor] = ITEM.Type.NONE
			play_sound.rpc("spray")
			Server.add_trash(global_position, &"wd40")
			return
		ITEM.Type.CHALK_ERASER:
			var chalk = chalk_cloud.instantiate()
			chalk.position = global_position
			get_parent().get_parent().get_node("Instances")\
				.call_deferred("add_child", chalk, true)
			inventory[cursor] = ITEM.Type.NONE
			play_sound.rpc("chalk")
			Server.add_trash(global_position, &"eraser")
			return
		ITEM.Type.ZESTY:
			play_sound.rpc("zesty")
			stamina = 2.0
			inventory[cursor] = ITEM.Type.NONE
			Server.add_trash(global_position, &"zesty")
			return
		ITEM.Type.LOCK:
			if interact_id != &"swingdoor" or c.locked:
				$InvalidUse.play()
				return
			inventory[cursor] = ITEM.Type.NONE
			c.lock.rpc()
			return
		ITEM.Type.PORTAL_POSTER:
			if interact_id != &"tile" or !c.can_poster:
				$InvalidUse.play()
				return
			inventory[cursor] = ITEM.Type.NONE
			c.open_portal()
			play_sound.rpc("poster")
			return
		ITEM.Type.KEYS:
			if interact_id != &"door" or !c.locked:
				$InvalidUse.play()
				return
			inventory[cursor] = ITEM.Type.NONE
			c.unlock()
			return
		ITEM.Type.WHISTLE:
			inventory[cursor] = ITEM.Type.NONE
			play_sound.rpc("whistle")
			get_tree().call_group(&"principal", &"call_whistle", global_position)
			return
		ITEM.Type.GLOVE:
			inventory[cursor] = ITEM.Type.NONE
			play_sound.rpc("glove")
			glove_time = 60.0
			return
		ITEM.Type.FACULTY_NAME_TAG:
			inventory[cursor] = ITEM.Type.NONE
			faculty_time = 30.0
		ITEM.Type.INVISIBILITY_POTION:
			inventory[cursor] = ITEM.Type.NONE
			play_sound.rpc("drink_elixir")
			invisibility_potion_time = 30.0
			Server.add_trash(global_position, &"potion")
		ITEM.Type.TECHNO_BOOTS:
			inventory[cursor] = ITEM.Type.NONE
			boot_time = 60.0
		ITEM.Type.ANTI_HEARING_TAPE:
			if interact_id != &"tape_player" or !c.open:
				$InvalidUse.play()
				return
			inventory[cursor] = ITEM.Type.NONE
			c.anti_hearing()
		ITEM.Type.QUARTER:
			if !interact_id:
				$InvalidUse.play()
				return
			if interact_id == &"payphone":
				inventory[cursor] = ITEM.Type.NONE
				c.anti_hearing()
				return
			if interact_id == &"vending_machine" and c.uses > 0:
				inventory[cursor] = c.get_item_id()
				c.use()
				return
		ITEM.Type.TELEPORTER:
			inventory[cursor] = 0
			teleporting = true
			var t = 0.2
			var tp_c = randi_range(12, 16)
			while (tp_c > 0):
				tp_c -= 1
				teleport()
				await get_tree().create_timer(t).timeout
				t *= 1.1
			teleporting = false
			return
		ITEM.Type.SCISSORS:
			if gum_time > 0.0:
				gum_time = 0.0
				inventory[cursor] = ITEM.Type.NONE
				play_sound.rpc("scissors")
			elif interact_id == &"1st_prize" and c.cut_time <= 0.0:
				c.cut()
				Server.add_trash(c.global_position, &"cables")
				inventory[cursor] = ITEM.Type.NONE
				play_sound.rpc("scissors")
			elif interact_id == &"playtime" and (c.play_cooldown >= 0.0 or c.playing):
				play_sound.rpc("scissors")
				Server.add_trash(c.global_position, &"rope")
				c.cut_rope()
				inventory[cursor] = ITEM.Type.NONE
			else:
				$InvalidUse.play()
				return
		_:
			if !ITEM.is_lost_id(item): return
			if interact_id == &"student" and c.item == item:
				play_sound.rpc("quarter")
				add_points(student_award)
				if student_award < 200: student_award += 25
				c.got_item(self)
				inventory[cursor] = ITEM.Type.NONE
			elif interact_id == &"tape_player" and c.open and item == ITEM.Type.LOST_TAPE:
				c.funtime()
				inventory[cursor] = ITEM.Type.NONE
				return
			else:
				$InvalidUse.play()
				


func lose(b):
	if !is_multiplayer_authority(): return
	if lost: return
	lost = true
	got_by_baldi.rpc(b.get_path())
	remove_from_group(&"player")
	add_points(-points)
	await get_tree().create_timer(3.0).timeout
	if get_tree().get_node_count_in_group(&"player") == 0:
		Server.player_exited.emit("Lost")

func has_item(item: ITEM.Type) -> int:
	if !is_multiplayer_authority():
		push_error("Cant check as is not authority")
		return false
	return inventory.find(item)

func set_item(slot: int, item: ITEM.Type) -> void:
	if !is_multiplayer_authority():
		push_error("Cant set as is not authority")
		return
	inventory[slot] = item
#endregion

#region OWNER
@rpc("authority", "call_local", "reliable")
func baldi_heard():
	$UI/Baldicator/AnimationPlayer.stop()
	$UI/Baldicator/AnimationPlayer.play(&"popup")

func color_hud(modulate: Color) -> void:
	for slot in $UI/Inventory.get_children():
		slot.self_modulate = modulate
	for gauge in $Status/Gauges.get_children():
		gauge.get_node("Gauge/StatusGaugeBase").self_modulate = modulate
		gauge.get_node("Gauge/Needle").self_modulate = modulate
	$UI/Stamina/Bar/FG.self_modulate = modulate

var current_hud_color: float = 1.0
func _process(delta: float) -> void:
	super(delta)
	if multiplayer.get_unique_id() != id:
		var inst = Server.get_id_instance(multiplayer.get_unique_id())
		if !inst: return
		var is_faculty_hidden = inst.type == Server.TYPE.FIRST_PRIZE or inst.type == Server.TYPE.PLAYTIME or inst.type == Server.TYPE.BEANS
		if faculty_time > 0.0:
			$Camera/Hand3D/Hand.hide()
			$Camera/Hand3D/Tag.show()
		else:
			$Camera/Hand3D/Hand.show()
			$Camera/Hand3D/Tag.hide()
		if is_faculty_hidden and faculty_time > 0.0:
			$Sprite.hide()
			$Camera/Hand3D.hide()
		else:
			$Sprite.visible = can_be_seen
			$Camera/Hand3D.visible = can_be_seen
		return
	var target_color = Color.DIM_GRAY.r if !can_be_seen else Color.WHITE.r
	current_hud_color = move_toward(current_hud_color, target_color, delta * 2.0)
	color_hud(Color(current_hud_color, current_hud_color, current_hud_color, 1.0))
	if !Server.round_started:
		$UI/Stamina.hide()
		$UI/Notebooks.hide()
	else:
		$UI/Stamina.show()
		$UI/Notebooks.show()
	if selecting:
		$Touch/VirtualJoystick.hide()
		$UI.hide()
		return
	else:
		$Touch/VirtualJoystick.show()
		$UI.show()
	if lost:
		get_node("/root/Game/World/Skybox").hide()
		var s = $Camera/Darkness.mesh.size.x
		var l = 0.5
		if s <= l:
			$UI/Darkness.show()
			$Lose.stop()
			return
		s = clampf(s - (delta * 80 / 2.0), l, 80.5)
		$Camera/Darkness.mesh.size = Vector3(s, 80.5, s)
		return
	
	$UI.show()
	$Camera/Darkness.show()
	$Camera/Hand3D.hide()
	$Camera/Darkness.global_position = $Camera.global_position
	$UI/Notebooks/Amount.text = str(Server.notebooks) + "/" + str(Server.level_notebooks)
	
	$UI/Stamina/Bar.value = stamina
	
	$Status.update_gauge("glove", glove_time)
	$Status.update_gauge("faculty", faculty_time)
	$Status.update_gauge("boots", boot_time)
	$Status.update_gauge("potion", invisibility_potion_time)
	
	if in_locker:
		current_hud_color = Color.DIM_GRAY.r
		get_node(locker_path).get_node("Camera").make_current()
		$UI/Hand.hide()
		$UI/Cursor.hide()
		$UI/LockerOverlay.show()
		if Input.is_action_just_pressed("click"):
			exit_locker.rpc_id(1)
		return
	else:
		$UI/Cursor.show()
		$UI/LockerOverlay.hide()
		$Camera.make_current()
	
	$Camera.rotation.y = PI if Input.is_action_pressed("flip") else 0.0


	
	# Update inventory
	update_inventory()
	
	if !selecting and selecting_cooldown > 0.0: selecting_cooldown -= delta
	
	interact()
	if Input.is_action_just_pressed("use"):
		use_item.rpc_id(1, cursor_pos)

func teleport() -> void:
	var g: GridMap = get_node("/root/Game/World/Map").get_child(0).get_node("Floor")
	var floor_cells: Array[Vector3i] = g.get_used_cells().filter(func(v): return v.y == 0)
	var cell: Vector3i = floor_cells.pick_random()
	var p: Vector3 = Vector3(cell) + Vector3(0.5, 0.0, 0.5)
	global_position = p
	play_sound.rpc("teleport", p)

var hovered_balloon: Node3D = null
var interactions = [&"door", &"storage_locker", &"blue_locker", &"alarm_clock", &"item", &"notebook", &"number_balloon", &"math_machine", &"water_fountain", &"button"]
func interact() -> void:
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if !interact_id \
		or interact_id not in interactions \
		or !can_interact():
		$UI/Hand.hide()
		
		if hovered_balloon:
			hovered_balloon.hovered = false
			hovered_balloon = null
		return
	$UI/Hand.show()
	if interact_id == &"number_balloon":
		if hovered_balloon and hovered_balloon != obj:
			hovered_balloon.hovered = false
			hovered_balloon = null
		hovered_balloon = obj
		hovered_balloon.hovered = true
	elif hovered_balloon:
		hovered_balloon.hovered = false
		hovered_balloon = null
	if !Input.is_action_just_pressed("click") or selecting_cooldown > 0.0: return
	interacted.rpc_id(1)
	match interact_id:
		&"item":
			var empty = obj.item_id == 0 and inventory[cursor_pos] == 0
			if obj.ytp:
				match obj.ytp_value:
					0: $YTP0.play()
					1: $YTP0.play()
					2, 3: $YTP2.play()
			elif !((obj.lost_spawner and obj.item_id == 0) or (obj.storage_slot and empty)):
				$PickupSound.play()
		&"notebook":
			$NotebookPickupSound.play()
			$UI/Notebooks/Notebook.stop()
			$UI/Notebooks/Notebook.play("turn")


func update_inventory():
	$UI/InventoryText/Text.text = ITEM.item_name[inventory[cursor_pos]]
	for i in range(inventory.size()):
		var slot = $UI/Inventory.get_child(i)
		
		var bg: ColorRect = slot.get_node("BG")
		bg.color = Color.RED if cursor_pos == i else Color.WHITE
		
		var anim: AnimatedSprite2D = slot.get_node("Item")
		var it = inventory[i]
		anim.animation = ITEM.Type.keys()[it]
	
	if !can_interact(): return
	if Input.is_action_just_pressed("scroll_up"): cursor_pos -= 1
	if Input.is_action_just_pressed("scroll_down"): cursor_pos += 1
	if Input.is_action_just_pressed("slot_1"): cursor_pos = 0
	if Input.is_action_just_pressed("slot_2"): cursor_pos = 1
	if Input.is_action_just_pressed("slot_3"): cursor_pos = 2
	if Input.is_action_just_pressed("slot_4"): cursor_pos = 3
	if Input.is_action_just_pressed("slot_5"): cursor_pos = 4
	cursor_pos = wrapi(cursor_pos, 0, inventory.size())


@rpc("authority", "call_local", "reliable")
func got_by_baldi(path):
	if multiplayer.get_unique_id() != id:
		$Particles.restart()
		$Kill.play()
		return
	$VoiceChat.stop()
	$Lose.play()
	
	# Hide baldi and duplicate it's sprite
	var baldi = get_node(path)
	if baldi.global_position != global_position:
		look_at(baldi.global_position)
	rotation.x = 0.0
	rotation.z = 0.0
	$Camera.global_position.y += 0.2
	$Camera.rotation.y = 0.0 #Remove flip
	baldi.hide()
	
	# Decoy sprite
	var p = baldi.get_node("Sprite").global_position
	var d = baldi.get_node("Sprite").duplicate()
	add_child(d)
	d.play("ruler")
	d.top_level = true
	d.global_position = p


#endregion

#region PEER


@rpc("authority", "call_local", "reliable")
func play_sound(sound: String, p: Vector3 = Vector3.INF):
	if p != Vector3.INF:
		var s: AudioStreamPlayer3D = $Sounds.get_node(sound).duplicate()
		s.top_level = true
		s.finished.connect(func(): s.queue_free())
		s.name = "_temp_%s_%d" % [sound, randi()]
		$Sounds.add_child(s)
		s.global_position = p
		s.play()
		return
	$Sounds.get_node(sound).play()
#endregion
