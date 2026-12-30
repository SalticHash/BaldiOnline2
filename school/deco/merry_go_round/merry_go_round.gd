extends Area3D

@export var dir = 1.0
var velocities: Dictionary[BaseController, Dictionary]
var spin: Vector3 = Vector3.ZERO
func _physics_process(delta: float) -> void:
	var current_speed = 1.0
	$MerryGoRound.rotation.y += current_speed * delta
	spin.y = current_speed
	for vel in velocities.values():
		vel["velocity"] = Vector3.ZERO
	for body: BaseController in get_overlapping_bodies():

		var vector: Vector3 = body.global_position - global_position;
		var q = Quaternion.from_euler(Vector3(0.0, deg_to_rad(spin.y), 0.0))
		var vector2: Vector3 = q * vector;
		#  Mathf.Lerp(minDistanceMultiplier, maxDistanceMultiplier, num / collider.radius)
		# Strange accelerator, would be (distance / radius)
		var rd = (vector2 - vector) / delta;
		if velocities.has(body):
			velocities[body]["velocity"] = rd
			continue
		var vel = {"velocity": rd, "id": -1}
		vel["id"] = body.add_combine_modifier(vel)
		velocities[body] = vel
		print(body.velocity)
