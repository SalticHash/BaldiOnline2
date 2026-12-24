extends BaseController

@export var skin: int = 0

const SPEED_WALK: float = 1.67
var walking: bool = false
var item: int = -1

func _enter_tree() -> void:
	super()
	$Sprite.skin = skin

func _ready() -> void:
	if !is_multiplayer_authority(): return
	set_item()

func set_item(source: Node = null) -> void:
	var last_item = item
	var lost = randi_range(1, 10)
	item = ITEM.MAX + lost
	if item == last_item:
		item = wrapi(item - lost, 0, 9) + ITEM.MAX + 1
	var spawners = get_tree().get_nodes_in_group(&"lost_item_spawner")
	spawners.shuffle()
	var winner = null
	for spawner in spawners:
		if spawner.item_id != ITEM.Type.NONE: continue
		if spawner == source: continue
		winner = spawner
		break
	if source and source.is_in_group(&"lost_item_spawner"): spawners.erase(source)
	if winner: winner.spawn_lost_item(item)
	else: push_warning("No nodes available for spawning")

var input_dir: Vector2 = Vector2.ZERO
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	var d2 = Server.get_closest(Server.TYPE.PLAYER, global_position)[1]
	if d2 < 1.0 and !$Sounds/yay.playing:
		if !$Cloud.visible: play_sound.rpc("ask")
		$Cloud.show()
	else:
		$Cloud.hide()
	
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity = Vector3(direction.x * SPEED_WALK, velocity.y, direction.z * SPEED_WALK)
	if jumping_rope:
		velocity.x = 0
		velocity.z = 0
	walking = direction != Vector3.ZERO
	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	elif gum_time > 0.0: velocity *= 0.25
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)


var interactions: Array[StringName] = [&"door", &"item"]
func _process(delta: float) -> void:
	super(delta)
	$Sprite.yay = $Sounds/yay.playing
	if !$Sounds/yay.playing: $AnimationPlayer.play("RESET")
	$Sprite.walking = walking
	var anim = "l" + str(item - (ITEM.MAX + 1))
	$Cloud/Item.animation = anim
	if multiplayer.get_unique_id() != id: return
	$UI.show()
	$UI/Slot/Item.animation = anim
	
	var obj = $Camera/InteractRay.get_collider()
	if obj and obj.is_in_group("interact"):
		var interact_id = obj.get_meta(&"interact_id")
		if interact_id in interactions: $UI/Hand.show()
		else: $UI/Hand.hide()

		if Input.is_action_just_pressed("click"):
			match interact_id:
				&"item":
					if obj.ytp:
						match obj.ytp_value:
							0: $YTP0.play()
							1: $YTP0.play()
							2, 3: $YTP2.play()
					elif obj.item_id == item:
						$PickupSound.play()
					elif !obj.lost_spawner:
						$ErrorSound.play()
			interacted.rpc_id(1)
	else: $UI/Hand.hide()

@rpc("any_peer", "call_local", "reliable")
func interacted():
	var obj = $Camera/InteractRay.get_collider()
	if (!obj or !obj.is_in_group("interact")): return
	var interact_id = obj.get_meta(&"interact_id")
	match interact_id:
		&"door": obj.open_door(self)
		&"item":
			if obj.item_id == item or obj.ytp:
				obj.pickup(self)


@rpc("authority", "call_local", "reliable")
func play_sound(sound):
	if sound == "yay":
		$Sounds/ask.stop()
		$AnimationPlayer.play("yay")
	$Sounds.get_node(sound).play()

func got_item(source: Node):
	if !is_multiplayer_authority(): return
	play_sound.rpc("yay")
	add_points(10 if source.is_in_group(&"player") else 100)
	set_item(source)
