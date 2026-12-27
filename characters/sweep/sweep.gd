extends BaseController

@export var skin: int = 0

const SPEED_SWEEP: float = 8.35
const SPEED_WALK: float = 1.67
var sweep_time: float = 0.0
var sweep_delay: float = 0.0
const SWEEP_DELAY: float = 120.0
const SWEEP_TIME: float = 60.0
@onready var sweep_grid: GridMap = get_node("/root/Game/World/Map/School/Sweep")
@onready var sweep_trigger: Area3D = get_node("/root/Game/World/Map/School/SweepTrigger")

var input_dir: Vector2 = Vector2.ZERO
var path_dir: float = 1.0
var direction: Vector3 = Vector3.LEFT
var last_direction: Vector3 = Vector3.ZERO
var target_sweep_angle: float = 0.0
var sweeping: bool = false
var current_cell: Vector3i :
	set(v):
		current_cell = v
		var item = sweep_grid.get_cell_item(v)
		if item == 0:
			sweep_grid.set_cell_item(v, 1)
			painted_tile.rpc_id(id, v)
			add_points(1)

func _ready() -> void:
	# Not necessary in theory
	rotation.y = sweep_trigger.rotation.y

var point_loss_fraction: float = 0.0
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	$PushArea.monitoring = sweeping
	$PushArea.monitorable = sweeping
	$BroomArea.monitorable = brushing
	if sweeping and !pushed_by_bsoda:
		if sweep_time > 0.0:
			sweep_time -= delta
			point_loss_fraction = 0.0
		else:
			point_loss_fraction += delta * 10.0
			if point_loss_fraction > 1.0:
				add_points(-floori(point_loss_fraction))
				point_loss_fraction -= floorf(point_loss_fraction)
		sweep_move(delta)
	else:
		if sweep_delay < SWEEP_DELAY and !sweeping: sweep_delay += delta
		move()

func move():
	var speed = SPEED_WALK
	# TODO Make BSODA work
	if pushed_by_bsoda and !$BSodaDeactivate.has_overlapping_areas():
		pushed_by_bsoda = false
		var d: float = INF
		var ccell: Vector3i = Vector3i.MAX
		for cell in sweep_grid.get_used_cells():
			var p = sweep_grid.map_to_local(cell)
			var _d = p.distance_squared_to(global_position)
			if _d < d:
				d = _d
				ccell = cell
		if ccell != Vector3i.MAX:
			current_cell = ccell
			last_cell = current_cell
		return
	direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity = Vector3(direction.x * speed, velocity.y, direction.z * speed)
	if jumping_rope:
		velocity.x = 0
		velocity.z = 0
	move_and_modify()

#region SWEEP
const OFFSETS: Array[Vector3i] = [
	Vector3i(0, 0, 1), # Top
	Vector3i(1, 0, 0), # Right
	Vector3i(0, 0, -1), # Bottom
	Vector3i(-1, 0, 0), # left
]

func get_neighbors(cell: Vector3i, test_offsets: Array[Vector3i]) -> Vector3i:
	for off: Vector3i in test_offsets:
		if absi(off.x) + absi(off.z) == 2:
			continue
		var pos: Vector3i = cell + off
		var item = sweep_grid.get_cell_item(pos)
		if item == GridMap.INVALID_CELL_ITEM: continue
		return pos

	return Vector3i.MAX

var progress: float = 0.0
const THIRD: float = (1.0/3.0)
var last_cell: Vector3i
var pushed_by_bsoda: bool = false
func sweep_move(delta: float):
	if pushed_by_bsoda: return
	if $BSodaDeactivate.has_overlapping_areas():
		pushed_by_bsoda = true
		return
	var i = Vector3(sign(input_dir.x), 0, sign(input_dir.y))

	if progress >= THIRD:
		progress = max(progress - THIRD, 0.0)
		var a = get_neighbors(
			current_cell,
			[
				i,
				Vector3i(i.x, 0, 0) if absf(direction.z) == 1 else Vector3i(0, 0, i.z),
				Vector3i(0, 0, i.z) if absf(direction.z) != 0 else Vector3i(i.x, 0, 0)
			]
		)
		if a != Vector3i.MAX and a != current_cell:
			last_cell = current_cell
			current_cell = a
			direction = current_cell - last_cell
			velocity = SPEED_SWEEP * direction
		else:
			velocity = Vector3.ZERO
	
	progress += delta * SPEED_SWEEP * (1.0 if gum_time <= 0.0 else 0.25)
	var tp = sweep_grid.map_to_local(current_cell)
	global_position = global_position.lerp(tp, progress)
	global_position.y = 0.0


func start_sweeping():
	sweeping = true
	sweep_time = SWEEP_TIME
	for cell in sweep_grid.get_used_cells_by_item(1):
		sweep_grid.set_cell_item(cell, 0)
	clear_map.rpc_id(id)
	current_cell = sweep_grid.get_meta(&"trigger_tile")
	last_cell = current_cell
	global_position = sweep_grid.to_global(sweep_grid.map_to_local(current_cell))

func stop_sweeping():
	sweeping = false
	sweep_delay = 0.0

#endregion


var brushing: bool = false
#var interactions: Array[StringName] = [&"door", &"item"]
func _process(delta: float) -> void:
	var anim = $Sprite/AnimationPlayer
	if brushing and !sweeping:
		if anim.current_animation != "sweep": anim.play("sweep")
	else: anim.play("idle")
	
	super(delta)
	if multiplayer.get_unique_id() != id:
		$Sprite.visible = !sweeping
		$Riding.visible = sweeping
		return
	
	interact()
	if sweeping:
		rotation.y = sweep_trigger.rotation.y
		$UI/Stamina/Bar.value = sweep_time
		$UI/Stamina/Bar.max_value = SWEEP_TIME
		sweep_grid.show()
		$TopCamera.global_position = global_position + Vector3(.0, 4.5, .0)
		$TopCamera.make_current()
		$TopCamera/Sprite.show()
		$Sprite.hide()
		target_sweep_angle = atan2(direction.x, direction.z)
		$TopCamera/Sprite.rotation.z = lerp_angle(
			$TopCamera/Sprite.rotation.z, target_sweep_angle, delta * 20.0
		)
		$UI/Cursor.hide()
		$UI/Time.hide()
		if sweep_time <= 0.0: $UI/Over.show()
		else: $UI/Over.hide()
		$UI/Sweep.hide()
	else:
		$UI/Over.hide()
		if sweep_delay >= SWEEP_DELAY: $UI/Time.show()
		else: $UI/Time.hide()
		$UI/Stamina/Bar.value = sweep_delay
		$UI/Stamina/Bar.max_value = SWEEP_DELAY
		sweep_grid.hide()
		$Camera.make_current()
		$Sprite.show()
		$TopCamera/Sprite.hide()
		$UI/Cursor.show()
		$UI/Sweep.show()


	$UI.show()


var interactions = [&"gum"]
func interact() -> void:
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	if !interact_id \
		or interact_id not in interactions:
		$UI/Hand.hide()

		return
	$UI/Hand.show()
	
	if !Input.is_action_just_pressed("click"): return
	match interact_id:
		&"gum": cleaned()
	interacted.rpc_id(1)



@rpc("any_peer", "call_local", "reliable")
func interacted():
	if !is_multiplayer_authority(): return
	var obj: Node3D = $Camera/InteractRay.get_collider()
	var interact_id = obj.get_meta(&"interact_id", null) if obj and obj.is_in_group("interact") else null
	match interact_id:
		&"gum":
			obj.disappear()
			add_points(25)
		
@rpc("authority", "call_local", "reliable")
func cleaned():
	$Cleaned.play()

@rpc("authority", "call_local", "reliable")
func painted_tile(v: Vector3):
	sweep_grid.set_cell_item(v, 1)

@rpc("authority", "call_local", "reliable")
func clear_map():
	for cell in sweep_grid.get_used_cells_by_item(1):
		sweep_grid.set_cell_item(cell, 0)
@rpc("authority", "call_local", "reliable")
func play_sound(sound):
	$Sounds.get_node(sound).play()
