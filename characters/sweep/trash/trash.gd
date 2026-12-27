extends Area3D

var sprite: StringName = &"bsoda"
var sweep: bool = false
var broom: bool = false
var health = 1.0
var prize = []

func _ready() -> void:
	$AnimationPlayer.play("fall")
	if !is_multiplayer_authority(): return
	$Sprite.animation = sprite

func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	if health <= 0.0: return
	broom = false
	sweep = false
	for area: Area3D in get_overlapping_areas():
		if area.is_in_group("sweep_area"):
			sweep = true
			var p = area.get_parent()
			if !prize.has(p): prize.append(p)
		if area.is_in_group("broom_area"):
			broom = true
			var p = area.get_parent()
			if !prize.has(p): prize.append(p)
	
	if sweep: health -= delta * 4.0
	elif broom: health -= delta
	if health <= 0.0:
		queue_free()
		for p in prize:
			p.add_points(roundi(50.0 / float(prize.size())))
			p.cleaned.rpc_id(p.id)

const floor_anims = [&"soda", &"soda_diet", &"rope", &"cables"]
func _process(_delta: float) -> void:

	var inst = Server.get_id_instance(multiplayer.get_unique_id())
	if inst and (inst.type == Server.TYPE.BALDI or inst.type == Server.TYPE.PRINCIPAL):
		hide()
		return
	if $Sprite.animation in floor_anims:
		$Floor.animation = $Sprite.animation
		if !$AnimationPlayer.is_playing():
			$Floor.show()
			$Sprite.hide()
		$Floor.transparency = min(1.0 - health, 1.0)
	else: $Sprite.transparency = min(1.0 - health, 1.0)
	
