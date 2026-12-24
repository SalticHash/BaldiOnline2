extends BaseController

const SPEED_RUN: float = 2.5
const SPEED_WALK: float = .5
const STAM_LOSS_SPEED: float = 0.1
const STAM_GAIN_SPEED: float = 0.2
var running: bool = false
var charging_gum: bool = false

var is_sprinting: bool = false
var is_charging: bool = false
var charge_gum: float = 0.0
var stamina: float = 1.0 :
	set(value):
		stamina = clampf(value, 0.0, 2.0)

var shoot_delay: float = 0.0
const CHARGE_TIME: float = 2.10
const SHOOT_DELAY: float = 15.0

#region SERVER

var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	is_sprinting = false
	if !input_dir and stamina < 1.0:
		stamina += delta * STAM_GAIN_SPEED
	elif running and input_dir:
		is_sprinting = true
		stamina -= delta * STAM_LOSS_SPEED
		if guilt_time <= 0.0:
			guilt_time = 1.0
			guilt_reason = GUILT_REASON.RUN
	
	if shoot_delay > 0.0: shoot_delay -= delta
	if charging_gum and shoot_delay <= 0.0:
		is_charging = true
		charge_gum += delta / CHARGE_TIME
		if charge_gum > 1.0:
			shoot_delay = SHOOT_DELAY
			charge_gum = 0.0
			shoot_gum()
	else:
		is_charging = false
		charge_gum = 0.0
			
	if jumping_rope and !jumping: return
	var speed = SPEED_RUN if running and stamina > 0.0 else SPEED_WALK
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed

	if override_velocity:
		var overrided_vel = override_velocity.velocity * 0.99 + velocity * 0.3
		velocity = overrided_vel
	elif gum_time > 0.0: velocity *= 0.25
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)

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
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	match interact_id:
		&"door": obj.open_door(self)
		&"water_fountain": drink_water()



func drink_water():
	if !is_multiplayer_authority(): return
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if interact_id != &"water_fountain": return
	
	if stamina < 1.0: stamina = 1.0
	play_sound.rpc("slurp")

@onready var gum = preload("res://characters/beans/gum/gum.tscn")

func shoot_gum():
	if !is_multiplayer_authority(): return
	add_points(5)
	var b = gum.instantiate()
	get_parent().get_parent().get_node("Instances").add_child(b, true)
	b.rotation = rotation
	b.position = global_position
	b.gum_owner = self
	guilt_time = 1.0
	guilt_reason = GUILT_REASON.EAT
	shoot_effect.rpc()

#endregion

#region OWNER


func _process(delta: float) -> void:
	super(delta)
	if !is_charging: $Blow.stop()
	if $Sprite.animation == "spit" and $Sprite.is_playing(): pass
	elif is_charging:
		if $Sprite.animation != "chew": $Sprite.play("chew")
		if !$Blow.playing: $Blow.play()
	elif is_sprinting:
		if $Sprite.animation != "sprint": $Sprite.play("sprint")
	else:
		if $Sprite.animation != "idle" or !$Sprite.is_playing(): $Sprite.play("idle")
	if multiplayer.get_unique_id() != id: return
	
	$UI.show()
	$UI/Stamina/Bar.value = stamina
	$Status.update_gauge("gum_cooldown", shoot_delay)
	interact()

var hovered_balloon: Node3D = null
var interactions = [&"door", &"water_fountain"]
func interact() -> void:
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if !interact_id \
		or interact_id not in interactions:
		$UI/Hand.hide()
		
		return
	$UI/Hand.show()
	
	if !Input.is_action_just_pressed("click"): return
	interacted.rpc_id(1)


#endregion

#region PEER


@rpc("authority", "call_local", "reliable")
func shoot_effect():
	$Sprite.play("spit")
	$Spit.play()


@rpc("authority", "call_local", "reliable")
func play_sound(sound: String):
	$Sounds.get_node(sound).play()
#endregion
