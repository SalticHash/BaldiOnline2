extends Node3D

const PARTY_LOOT = [ITEM.Type.APPLE, ITEM.Type.PORTAL_POSTER, ITEM.Type.TELEPORTER, ITEM.Type.INVISIBILITY_POTION]

@export var dentention_doors: Array[NodePath] = []

func _ready() -> void:
	if !is_multiplayer_authority(): return
	Server.start_party.connect(start_party)
	Server.start_fog.connect(start_fog)
	$PrincipalOffice/EndParty.timeout.connect(end_party)
	$WorldEnvironment/EndFog.timeout.connect(end_fog)

#region Party
func start_party(time: float) -> void:
	$PrincipalOffice/EndParty.wait_time = time
	$PrincipalOffice/EndParty.start()
	$PrincipalOffice/PrizeItem.show()
	$PrincipalOffice/PrizeItem.item_id = PARTY_LOOT.pick_random()
	update_party.rpc(true)

func end_party() -> void:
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

func _physics_process(_delta: float) -> void:
	for c: BaseController in $FactultyRooms.get_overlapping_bodies():
		c.guilt_time = 1.0
		c.guilt_reason = BaseController.GUILT_REASON.FACULTY
	
	var players: Array[Node] =  get_node("/root/Game/World/Players").get_children()
	var in_office: Array[Node3D] = $PrincipalOffice.get_overlapping_bodies()
	for c: BaseController in players:
		c.in_principal_office = in_office.has(c)
