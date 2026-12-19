extends BaseController

@export var skin: int = 0

const SPEED_SWEEP: float = 8.35
const SPEED_WALK: float = 1.67
@onready var follower: PathFollow3D = $Follower
@onready var sweep_grid: GridMap = get_node("/root/Game/World/Map/School/Sweep")
func _ready() -> void:
	if !is_multiplayer_authority(): return
	#follower.reparent(sweep_origin)

var input_dir: Vector2 = Vector2.ZERO
var path_dir: float = 1.0
var direction: Vector3 = Vector3.ZERO
var last_direction: Vector3 = Vector3.ZERO
var target_sweep_angle: float = 0.0
var sweeping: bool = false
var current_cell: Vector3i
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	super(delta)
	$PushArea.monitoring = sweeping
	if sweeping:sweep_move(delta)
	else: move()

func move():
	var speed = SPEED_WALK


	direction = (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	velocity = Vector3(direction.x * speed, velocity.y, direction.z * speed)
	if jumping_rope:
		velocity.x = 0
		velocity.z = 0
	if override_velocity:
		velocity = override_velocity.velocity * 0.99 + velocity * 0.3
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
		if off == prefer:
			return [pos]
		if off == ignore:
			ignored = pos
			continue
		neighbors.append(pos)
	if neighbors.size() == 0: neighbors.append(ignored)
	return neighbors

func sweep_move(delta: float):
	var p = sweep_grid.map_to_local(current_cell)
	p.y = 0.0
	global_position += global_position.direction_to(p) * delta * SPEED_SWEEP
	if global_position.distance_squared_to(Vector3(p.x, 0.0, p.z)) < 0.4:
		var last_cell = current_cell
		var i = Vector3(input_dir.x, 0, input_dir.y)
		current_cell = get_neighbors(
			current_cell,
			i if i else direction,
			direction * -1
		).pick_random()
		direction = current_cell - last_cell
		last_direction = direction

func start_sweeping():
	sweeping = true
	current_cell = sweep_grid.get_meta(&"trigger_tile")
	global_position = sweep_grid.to_global(sweep_grid.map_to_local(current_cell))

func stop_sweeping():
	sweeping = false

#endregion



#var interactions: Array[StringName] = [&"door", &"item"]
func _process(delta: float) -> void:
	if multiplayer.get_unique_id() != id:
		$Sprite.visible = !sweeping
		$Riding.visible = sweeping
		return
	
	if sweeping:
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
