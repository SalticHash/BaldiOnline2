extends BaseController

var slapping: bool = false
var apple: float = 0.5
var praise_time: float = 0.0



var countdown: float = 0.0
var count: int = 10
var start_countdown: bool = false
var finished_countdown: bool = false

func _ready() -> void:
	finished_countdown = true
	start_countdown = true
	Server.countdown_finished = true
	reset_delay()
	
	if true: return
	$Sprite.play("wave")
	await get_tree().create_timer(1.0).timeout
	$"Intro/1".play()
	if !is_multiplayer_authority(): return

	await $"Intro/1".finished
	await get_tree().create_timer(1.0).timeout
	start_countdown = true

func _process(delta: float) -> void:
	animate()
	if multiplayer.get_unique_id() != id: return
	owner_logic()
	super(delta)


func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	super(delta)
	server_logic(delta)

func _on_eat_sound_timeout() -> void:
	$EatSound.play()

#region PEER_REPLICATION
@rpc("authority", "call_local", "reliable")
func check_locker():
	$InspectLockerSound.play()
	$Sprite.play("talk")

@rpc("authority", "call_local", "reliable")
func slap_effect(reset: bool = false):
	if reset and !($Sprite.animation == &"slap" or $Sprite.animation == &"ruler"):
		$Sprite.play(&"ruler")
		return
	$Sprite.play(&"slap")
	$SlapSound.play()

@rpc("authority", "call_local", "reliable")
func get_apple():
	$Sprite.animation = &"apple"
	$ThankAppleSound.play()

@rpc("authority", "call_local", "reliable")
func praise_effect(num: int):
	$PraiseSounds.get_child(num).play()
	$Sprite.play(&"talk")

@rpc("authority", "call_local", "reliable")
func count_effect(current_count) -> void:
	$Countdown.get_child(current_count).play()
	if current_count != 0: $Sprite.play(&"count")

func animate():
	if praise_time > 0.0:
		if $Sprite.animation != &"talk": $Sprite.play(&"talk")
	elif apple > 0.0:
		if apple <= 10.0:
			if $EatSound/Timer.is_stopped(): $EatSound/Timer.start()
			if $Sprite.animation != &"apple": $Sprite.play(&"apple")
		else: $Sprite.animation = &"apple"
	else:
		if $Sprite.animation != &"ruler" and $Sprite.animation != &"slap":
			$Sprite.play(&"ruler")
		$EatSound/Timer.stop()

#endregion

#region SERVER
@export var speed_curve: Curve
@export var slap_curve: Curve

# Removed base 0.1
var anger: float = 0.0 :
	set(v): anger = clampf(v, 0.0, 50.0)


var bar_value: float = 0.0
var last_delay: float = 0.0
var delay_timer: float = 0.0
func get_delay():
	return slap_curve.sample(anger)
func reset_delay() -> void:
	var v = get_delay()
	delay_timer = v
	last_delay = v

var move_speed: float = 0.0
var slap_distance: float = 0.0
var next_slap_distance: float = 0.0
var slap_total: float = 0.0

func server_logic(delta) -> void:
	if start_countdown and !finished_countdown:
		countdown -= delta
		if countdown <= 0.0:
			if count == -1:
				finished_countdown = true
				Server.countdown_finished = true
				slap_effect.rpc(true)
			else:
				# Ready or not, here I come
				if count == 0: countdown = 2.96
				# Regular number count
				else: countdown = 2.0
				
				count_effect.rpc(count)
				count -= 1
		return
	if !start_countdown: return
	
	if Server.time_out: anger += delta * 0.1 # Each second increases by 0.1
	
	if apple > 0.0: apple -= delta
	if praise_time > 0.0: praise_time -= delta
	if locker or apple > 0.0 or praise_time > 0.0:
		stun()
		return
	
	catch_player()
	
	if !jumping_rope: move(delta)
	else: velocity = Vector3(0, velocity.y, 0)
	
	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)

func catch_player():
	for player in $Area.get_overlapping_bodies():
		if player.lost: continue
		var apple_slot = player.has_item(ITEM.Type.APPLE)
		if apple_slot == -1:
			player.lose(self)
			continue
		player.set_item(apple_slot, ITEM.Type.NONE)
		apple = 15.0
		get_apple.rpc()
		break

func stun():
	reset_delay()
	velocity.x = 0
	velocity.z = 0
	move_and_slide()



const base_speed: float = 5.0
func move(delta: float):
	bar_value = 1.0 - (delay_timer / last_delay)
	var speed = speed_curve.sample(anger) + base_speed
	
	delay_timer -= delta
	if delay_timer <= 0.0:
		if slapping:
			slap()
			reset_delay()
	else:
		next_slap_distance += speed * delta

	if slap_distance > 0.0:
		var step: float = move_speed * delta
		if slap_total + step > slap_distance:
			step = maxf(0.0, slap_distance - slap_total)
			slap_distance = 0.0
		else:
			slap_total += step
		var direction := (transform.basis * Vector3.FORWARD).normalized()
		velocity.x = direction.x * move_speed / 10.0
		velocity.z = direction.z * move_speed / 10.0
	else:
		velocity.x = 0.0
		velocity.z = 0.0

var movement_portion: float :
	get(): return maxf(0.1, anger / (anger + 50.0))
func slap() -> void:
	slap_total = 0.0
	slap_distance = next_slap_distance
	next_slap_distance = 0.0
	move_speed = slap_distance / (get_delay() * movement_portion)
	slap_effect.rpc()

var locker: Node3D = null
func inspect_locker(new_locker):
	if !is_multiplayer_authority(): return
	if locker: return
	if !new_locker: return
	locker = new_locker
	$InspectLockerTimer.start()
	check_locker.rpc()
	await $InspectLockerTimer.timeout
	get_tree().call_group(&"player", &"inspected_locker", locker)
	locker = null
	slap_effect.rpc(true)


func anger_baldi(value: float, count_during_countdown: bool = true) -> void:
	if !count_during_countdown and !finished_countdown: return
	anger += value

func praise(activity: StringName):
	if !is_multiplayer_authority(): return
	if !finished_countdown: return
	match activity:
		&"math":
			praise_effect.rpc(randi_range(0, 5))
			praise_time += 5.0

@rpc("any_peer", "call_local", "reliable")
func interacted():
	if !is_multiplayer_authority(): return
	var obj = $Camera/InteractRay.get_collider()
	if !obj or !obj.is_in_group("interact") or obj.get_meta(&"interact_id") != &"blue_locker": return
	inspect_locker(obj)

#endregion

#region OWNER


func owner_logic():
	if !start_countdown or finished_countdown:
		$UI/Dark.hide()
	else:
		$UI/Dark.show()
	$UI/Stamina/Bar.value = bar_value
	$UI/Status.update_gauge("apple", apple)
	$UI/Status.update_gauge("praise", praise_time)

	if Server.time_out:
		$UI/Stamina/Anger.text = ("%d" % roundi(anger))
	else:
		$UI/Stamina/Anger.text = ("%.1f" % anger)
	$UI.show()
	
	var obj = $Camera/InteractRay.get_collider()
	if  apple <= 0.0 and praise_time <= 0.0 and obj and obj.is_in_group("interact") and obj.get_meta(&"interact_id") == &"blue_locker":
		$UI/Hand.show()
		if Input.is_action_just_pressed(&"click"):
			interacted.rpc_id(1)
	else: $UI/Hand.hide()


@onready var player_hightlight = preload("res://characters/baldi/player_highlight.tscn")
@rpc("authority", "call_local", "reliable")
func spawn_highlight(player_position: Vector3, loudness: float):
	# Is not baldi owner
	if Server.anti_hearing_active: return
	if multiplayer.get_unique_id() != id:
		push_error("Spawn highlight invoked for non baldi owner")
		return
	
	
	var inst = player_hightlight.instantiate()
	inst.loudness = loudness
	$Highlights.add_child(inst)
	inst.global_position = player_position


#endregion
