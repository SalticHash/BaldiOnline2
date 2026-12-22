extends Node3D

@export var dentention_doors: Array[NodePath] = []

func _physics_process(_delta: float) -> void:
	for c: BaseController in $FactultyRooms.get_overlapping_bodies():
		c.guilt_time = 1.0
		c.guilt_reason = BaseController.GUILT_REASON.FACULTY
	
	var players: Array[Node] =  get_node("/root/Game/World/Players").get_children()
	var in_office: Array[Node3D] = $PrincipalOffice.get_overlapping_bodies()
	for c: BaseController in players:
		c.in_principal_office = in_office.has(c)
