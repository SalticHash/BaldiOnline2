extends Node3D

const LOOT = [ITEM.Type.APPLE, ITEM.Type.PORTAL_POSTER, ITEM.Type.TELEPORTER, ITEM.Type.INVISIBILITY_POTION]

func _ready() -> void:
	if !is_multiplayer_authority(): return
	$Disappear.timeout.connect(close)
	Server.open_mystery_room.connect(func(time: float): server_open(time))
	$Item.show()
	$Item.item_id = LOOT.pick_random()
	await get_tree().create_timer(1.0).timeout
	for player in get_tree().get_nodes_in_group(&"player"):
		$BlockEntrance.add_collision_exception_with(player)

func server_open(time: float) -> void:
	$Disappear.wait_time = time
	$Disappear.start()
	open.rpc()

@rpc("authority", "call_local", "reliable")
func open() -> void:
	var inst: BaseController = Server.get_id_instance(multiplayer.get_unique_id())
	if inst and inst.type == Server.TYPE.PLAYER: $WallMesh.hide()
	$Wall.position.y = -1

func close():
	$Wall.position.y = 0
	$WallMesh.show()
