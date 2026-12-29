extends Node3D


@export var dentention_doors: Array[NodePath] = []

func _ready() -> void:
	if !is_multiplayer_authority(): return
	if name == "Lobby":
		place_lights()
	Server.start_party.connect(start_party)
	Server.start_fog.connect(start_fog)
	$PrincipalOffice/EndParty.timeout.connect(end_party)
	$WorldEnvironment/EndFog.timeout.connect(end_fog)

#region Party
func start_party(time: float) -> void:
	$PrincipalOffice/EndParty.wait_time = time
	$PrincipalOffice/EndParty.start()
	$PrincipalOffice/PrizeItem.show()
	$PrincipalOffice/PrizeItem.item_id = ITEM.get_rare_id()
	update_party.rpc(true)

func end_party() -> void:
	$PrincipalOffice/PrizeItem.hide()
	$PrincipalOffice/PrizeItem.item_id = ITEM.Type.NONE
	update_party.rpc(false)

@rpc("authority", "call_local", "reliable")
func update_party(on: bool):
	$PrincipalOffice/Balloons.visible = on
	$PrincipalOffice/PartyMusic.playing = on
#endregion

#region Fog
func start_fog(time: float) -> void:
	Server.fog = true
	$WorldEnvironment/EndFog.wait_time = time
	$WorldEnvironment/EndFog.start()
	update_fog.rpc(true)

func end_fog() -> void:
	Server.fog = false
	update_fog.rpc(false)

@rpc("authority", "call_local", "reliable")
func update_fog(on: bool):
	$WorldEnvironment/AnimationPlayer.play("on" if on else "off")

#endregion
var turn_off_time: float  = 1.0
func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	for c: BaseController in $FactultyRooms.get_overlapping_bodies():
		c.guilt_time = 1.0
		c.guilt_reason = BaseController.GUILT_REASON.FACULTY
	
	var players: Array[Node] =  get_node("/root/Game/World/Players").get_children()
	var in_office: Array[Node3D] = $PrincipalOffice.get_overlapping_bodies()
	for c: BaseController in players:
		c.in_principal_office = in_office.has(c)
	
	if Server.time_out: turn_off_time -= delta
	if turn_off_time <= 0.0:
		turn_off_time = 1.0
		var cell = floor_cells.pop_back()
		turn_off_light(cell)

func _process(_delta: float) -> void:
	if Server.time_out:
		place_lights()

#region Lights
var lights_setup = false
var light_img: Image
var light_tex: ImageTexture
var min_cell: Vector2i
var floor_cells: Array[Vector3i]
var cell_strength: Dictionary[Vector3i, float]
func place_lights():
	if lights_setup: return
	lights_setup = true
	floor_cells = $Floor.get_used_cells()
	floor_cells.append_array($FloorNoTP.get_used_cells())
	if floor_cells.is_empty(): return
	floor_cells.shuffle()

	var min_x = floor_cells[0].x
	var max_x = min_x
	var min_z = floor_cells[0].z
	var max_z = min_z
	for cell in floor_cells:
		min_x = mini(min_x, cell.x)
		max_x = maxi(max_x, cell.x)
		min_z = mini(min_z, cell.z)
		max_z = maxi(max_z, cell.z)
	
	min_cell = Vector2i(min_x, min_z)
	var width = max_x - min_x + 1
	var height = max_z - min_z + 1
	
	if name == "Lobby":
		light_img = load("res://light2.png").get_image()
		light_tex = ImageTexture.create_from_image(light_img)
	else:
		light_img = Image.create_empty(width, height, false, Image.FORMAT_L8)
		light_img.fill(Color.WHITE)
		light_tex = ImageTexture.create_from_image(light_img)
	#for cell in floor_cells:
	#	set_cell_light(cell, 1.0)
	#light_img.save_png("res://light.png")

	var origin = Vector2(min_cell.x, min_cell.y)
	var size = Vector2(width, height)
	RenderingServer.global_shader_parameter_set("light_map", light_tex)
	RenderingServer.global_shader_parameter_set("map_origin", origin)
	RenderingServer.global_shader_parameter_set("map_size", size)

@rpc("authority", "call_local", "reliable")
func set_cell_light(cell: Vector3i, strength: float):
	var px = cell.x - min_cell.x
	var py = cell.z - min_cell.y
	if px < 0 or px >= light_img.get_width() or py < 0 or py >= light_img.get_height():
		return
	strength = strength * 0.8 + 0.2
	light_img.set_pixel(px, py, Color(strength, strength, strength, 1.0))
	light_tex.update(light_img)

func update_cell_strength(cell: Vector3i, strength: float):
	if !cell_strength.has(cell) or cell_strength[cell] > strength:
		cell_strength[cell] = clampf(strength, 0.0, 1.0)
		set_cell_light.rpc(cell, strength)

func turn_off_light(cell: Vector3i) -> void:
	var frontier = [[cell, 0.0]]
	var explored = {}
	while frontier.size() > 0:
		var info = frontier.pop_back()
		var current_cell: Vector3i = info[0]
		var strength: float = info[1]
		if explored.has(current_cell) or strength >= 1.0:
			continue
		explored[current_cell] = true
 
		update_cell_strength(current_cell, strength)
 
		for n in get_neighbors(current_cell):
			if not explored.has(n):
				frontier.push_front([n, strength + 0.25])
 
	light_tex.update(light_img)

func get_neighbors(cell: Vector3i) -> Array[Vector3i]:
	var p: Vector3 = Vector3(cell) + Vector3(0.5, 0.5, 0.5)

	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var forward := PhysicsRayQueryParameters3D.create(p, p + Vector3.FORWARD, 1)
	var back := PhysicsRayQueryParameters3D.create(p, p + Vector3.BACK, 1)
	var left := PhysicsRayQueryParameters3D.create(p, p + Vector3.LEFT, 1)
	var right := PhysicsRayQueryParameters3D.create(p, p + Vector3.RIGHT, 1)
	
	var cells: Array[Vector3i] = []
	if space_state.intersect_ray(forward) == {}: cells.append(cell + Vector3i.FORWARD)
	if space_state.intersect_ray(back) == {}: cells.append(cell + Vector3i.BACK)
	if space_state.intersect_ray(left) == {}: cells.append(cell + Vector3i.LEFT)
	if space_state.intersect_ray(right) == {}: cells.append(cell + Vector3i.RIGHT)
	return cells
#endregion
