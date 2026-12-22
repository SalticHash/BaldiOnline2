extends BaseController

@export var skin: int = 0

const SPEED_SWEEP: float = 8.35
const SPEED_WALK: float = 1.67
#@onready var follower: PathFollow3D = $Follower
var sweep_time: float = 0.0
var sweep_delay: float = SWEEP_DELAY
const SWEEP_DELAY: float = 120.0
const SWEEP_TIME: float = 10.0
@onready var sweep_grid: GridMap = get_node("/root/Game/World/Map/School/Sweep")
@onready var sweep_trigger: Area3D = get_node("/root/Game/World/Map/School/SweepTrigger")
func _ready() -> void:
	if !is_multiplayer_authority(): return
	#follower.reparent(sweep_origin)
	global_position = sweep_trigger.global_position

var input_dir: Vector2 = Vector2.ZERO
var path_dir: float = 1.0
var direction: Vector3 = Vector3.ZERO
var last_direction: Vector3 = Vector3.ZERO
var target_sweep_angle: float = 0.0
var sweeping: bool = false
var current_cell: Vector3i :
	set(v):
		current_cell = v
		if sweep_grid.get_cell_item(v) == 0:
			sweep_grid.set_cell_item(v, 1)
			add_points(1)

var point_loss_fraction: float = 0.0
func _physics_process(delta: float) -> void:
	super(delta)
	if !is_multiplayer_authority(): return
	$PushArea.monitoring = sweeping
	if sweeping:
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
		if sweep_delay < SWEEP_DELAY: sweep_delay += delta
		move()

func move():
	var speed = SPEED_WALK


	direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity = Vector3(direction.x * speed, velocity.y, direction.z * speed)
	if jumping_rope:
		velocity.x = 0
		velocity.z = 0
	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
	elif gum_time > 0.0: velocity *= 0.25
	move_and_slide()
	global_position.y = max(global_position.y, 0.0)

#region SWEEP
const OFFSETS: Array[Vector3i] = [
	Vector3i(0, 0, 1), # Top
	Vector3i(1, 0, 0), # Right
	Vector3i(0, 0, -1), # Bottom
	Vector3i(-1, 0, 0), # left
]

func get_neighbors(cell: Vector3i, prefer: Vector3i, ignore: Vector3i) -> Array[Vector3i]:
	var neighbors: Array[Vector3i] = []
	var ignored: Vector3i = Vector3i.MAX
	for off in OFFSETS:
		var pos: Vector3i = cell + off
		var item = sweep_grid.get_cell_item(pos)
		if item == GridMap.INVALID_CELL_ITEM: continue
		if off == Vector3i(prefer.x, 0, 0) or off == Vector3i(0, 0, prefer.z):
			return [pos]
		if off == ignore:
			ignored = pos
			continue
		neighbors.append(pos)
	if neighbors.size() == 0: neighbors.append(ignored)
	return []

var progress: float = 0.0
const THIRD: float = (1.0/3.0)
func sweep_move(delta: float):
	var p = sweep_grid.map_to_local(current_cell)
	p.y = 0.0
	#global_position += global_position.direction_to(p) * delta * SPEED_SWEEP
	#var rp = clampf(remap(progress, 0.0, 0.33333333, 0.0, 1.0), -1.0, 2.0)
	progress += delta * SPEED_SWEEP
	global_position = global_position.lerp(p, progress)
	if progress >= THIRD:
		progress = max(progress - THIRD, 0.0)
		var last_cell = current_cell
		var i = Vector3(sign(input_dir.x), 0, sign(input_dir.y))
		var a = get_neighbors(
			current_cell,
			i if i else Vector3.ZERO,
			direction * -1
		)
		if a.size() > 0: current_cell = a.pick_random()
		direction = current_cell - last_cell
		if direction: last_direction = direction
		

func start_sweeping():
	sweeping = true
	sweep_time = SWEEP_TIME
	current_cell = sweep_grid.get_meta(&"trigger_tile")
	global_position = sweep_grid.to_global(sweep_grid.map_to_local(current_cell))

func stop_sweeping():
	sweeping = false
	sweep_delay = 0.0

#endregion



#var interactions: Array[StringName] = [&"door", &"item"]
func _process(delta: float) -> void:
	super(delta)
	if multiplayer.get_unique_id() != id:
		$Sprite.visible = !sweeping
		$Riding.visible = sweeping
		return
	
	if sweeping:
		$UI/Stamina/Bar.value = sweep_time
		$UI/Stamina/Bar.max_value = SWEEP_TIME
		sweep_grid.show()
		$TopCamera.global_position = global_position + Vector3(.0, 4.5, .0)
		$TopCamera.make_current()
		$TopCamera/Sprite.show()
		$Sprite.hide()
		target_sweep_angle = atan2(last_direction.x, last_direction.z)
		$TopCamera/Sprite.rotation.z = lerp_angle(
			$TopCamera/Sprite.rotation.z, target_sweep_angle, delta * 20.0
		)
		$UI/Cursor.hide()
	else:
		$UI/Stamina/Bar.value = sweep_delay
		$UI/Stamina/Bar.max_value = SWEEP_DELAY
		sweep_grid.hide()
		$Camera.make_current()
		$Sprite.show()
		$TopCamera/Sprite.hide()
		$UI/Cursor.show()
	
	if OS.has_feature("mobile"):
		%VirtualJoystick.visible = !sweeping
		%Arrows.visible = sweeping

	$UI.show()

@rpc("authority", "call_local", "reliable")
func play_sound(sound):
	$Sounds.get_node(sound).play()
