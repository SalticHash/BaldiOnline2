@tool
extends GridMap

var undo_redo: UndoRedo
func _ready() -> void:
	if !Engine.is_editor_hint(): return
	clear()
	var editor_interface = Engine.get_singleton("EditorInterface")
	var editor_undo_redo: EditorUndoRedoManager = editor_interface.get_editor_undo_redo()
	var his_id = editor_undo_redo.get_object_history_id(self)
	undo_redo = editor_undo_redo.get_history_undo_redo(his_id)
	undo_redo.version_changed.connect(version_changed)

func version_changed() -> void:
	if get_used_cells().size() == 0: return
	undo_redo.get_current_action()
	match undo_redo.get_current_action_name():
		"GridMap Paint", "GridMap Fill Selection": update()

func update() -> void:
	for cell in get_used_cells(): cell_update(cell)
	undo_redo.undo()

func cell_update(pos: Vector3i) -> void:
	var item: int = get_cell_item(pos)
	if item == INVALID_CELL_ITEM: return
	var rot = get_cell_item_rotation(pos)
	var cell = mesh_library.get_item_name(item)
	if cell == "Eraser": erase_cell(pos, rot)
	else: paint_cell(cell, pos, rot)
	
func get_cell_item_rotation(pos: Vector3i) -> int:
	match get_cell_item_orientation(pos):
		0: return 0
		22: return 1
		10: return 2
		16: return 3
		-1:
			push_warning("Querying orientation of empty cell at %s" % str(pos))
			return -1
		_:
			push_warning("Using invalid rotation, please reset rotation to use the GridMap.")
			return -1

func world_position(grid_position: Vector3i) -> Vector3:
	return Vector3(grid_position) + Vector3(0.5, 0.0, 0.5)

func get_cells(pos: Vector3i, rot: int = -1) -> Array[Node3D]:
	var radians = rot * -PI/2.0
	var cells: Array[Node3D] = []
	for node: Node3D in get_children():
		if !node.position.is_equal_approx(world_position(pos)): continue
		if rot != -1 and !is_equal_approx(node.rotation.y, radians): continue
		cells.append(node)
	return cells


func get_rot_offset(rot: int = -1) -> Vector3i:
	match rot:
		0: return Vector3i(0, 0, -1)
		1: return Vector3i(1, 0, 0)
		2: return Vector3i(0, 0, 1)
		3: return Vector3i(-1, 0, 0)
		_: return Vector3i.ZERO

func get_wall(grid_pos: Vector3i, rot: int) -> Node3D:
	var pos1 = world_position(grid_pos)
	var pos2 = world_position(grid_pos + get_rot_offset(rot))
	
	var rad1 = wrapf(rot * -PI/2.0, 0.0, TAU)
	var rad2 = wrapf((rot + 2) * -PI/2.0, 0.0, TAU)
	for node: Node3D in get_children():
		var pos = node.position
		var rad = wrapf(node.rotation.y, 0.0, TAU)
		if pos.is_equal_approx(pos1):
			if !is_equal_approx(rad, rad1): continue
		elif pos.is_equal_approx(pos2):
			if !is_equal_approx(rad, rad2): continue
		else: continue
		return node
	return null
@onready var tile: PackedScene = preload("res://school/tiles/wall/wall.tscn")
@onready var window: PackedScene = preload("res://window/window.tscn")
@onready var swingdoor: PackedScene = preload("res://school/objects/swingdoor/swingdoor.tscn")
@onready var door: PackedScene = preload("res://school/objects/door/door.tscn")
@onready var wooden_door: PackedScene = preload("res://school/objects/wooden_door/wooden_door.tscn")
func paint_cell(cell: String, pos: Vector3i, rot: int):
	if rot == -1: return
	var mesh: Mesh = mesh_library.get_item_mesh(mesh_library.find_item_by_name(cell))
	var tex: Texture = mesh.surface_get_material(0).get_shader_parameter("albedo")
	var type: StringName = cell
	if cell != "SwingDoor" and cell != "Door" and cell != "Window" and cell != "WoodenDoor":
		type = &"Wall"
	
	var cell_node = get_wall(pos, rot)
	if cell_node:
		if type == &"Wall":
			var rad = wrapf(rot * -PI/2.0, 0.0, TAU)
			var cell_rot = wrapf(cell_node.rotation.y, 0.0, TAU)
			if rad_to_deg(abs(cell_rot - rad)) < 1.0:
				cell_node.front_texture = tex
				print("Changed material to %s at %s front face" % [cell, str(pos)])
			else:
				cell_node.back_texture = tex
				print("Changed material to %s at %s back face" % [cell, str(pos)])
			return
		if type != cell_node.get_meta(&"cell_type", &""): cell_node.queue_free()
		else: return

	
	var inst: PackedScene
	match type:
		&"Wall": inst = tile
		&"Door": inst = door
		&"SwingDoor": inst = swingdoor
		&"Window": inst = window
		&"WoodenDoor": inst = wooden_door
	var node: Node3D = inst.instantiate()
	add_child(node, true)
	if type == &"Wall": node.front_texture = tex
	node.position = world_position(pos)
	node.owner = get_tree().edited_scene_root
	node.rotation.y = rot * -PI/2.0

	print("Painted %s at %s with %s degrees" % [cell, str(pos), str(rot * 90)])
	
	
	

func erase_cell(pos: Vector3i, rot: int):
	if rot == -1: return
	if Input.is_key_pressed(KEY_E):
		for node in get_cells(pos):
			node.queue_free()
		return
	var cell_node = get_wall(pos, rot)
	if !cell_node: return
	cell_node.queue_free()
	print("Erased at %s with %s degrees" % [str(pos), str(rot * 90)])
