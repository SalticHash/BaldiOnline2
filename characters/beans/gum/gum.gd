extends Area3D

var speed = 3.0
var hit: bool = false
var hit_wall: bool = false
var gum_owner: Node3D = null
func _ready() -> void:
	if !is_multiplayer_authority(): return
	body_entered.connect(on_hit)
	area_entered.connect(on_hit)
	$Disappear.connect("timeout", disappear)


func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	if hit or hit_wall: return
	var direction := (transform.basis * Vector3.FORWARD).normalized()
	position += direction * speed * delta
	for b in $PushArea.has_overlapping_bodies():
		position += b.velocity

func on_hit(body: Node3D) -> void:
	if body == gum_owner: return
	if hit: return
	if body.is_in_group("character"):
		gum_owner.add_points(50)
		hit = true
		body.gum_up()
		splat.rpc(false)
		await $Splat.finished
		queue_free()
	elif !hit_wall:
		if get_tree().get_node_count_in_group("sweep") == 0:
			$Disappear.start()
		hit_wall = true
		splat.rpc()

@rpc("authority", "call_local", "reliable")
func splat(wall: bool = true):
	if !wall: hide()
	$Splat.play()
	$Whosh.stop()

func disappear():
	queue_free()
