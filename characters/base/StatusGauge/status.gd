extends Control


var time: float = 0.0
var glove: float = 0.0
var apple: float = 0.0
var praise: float = 0.0

func _ready() -> void:
	for g: Control in $Gauges.get_children():
		var gg: Node2D = g.get_node("Gauge")
		print(g.position)
		gg.global_position = g.global_position + Vector2(80 * gg.global_scale.x, 0.0)

var tur
func _process(delta: float) -> void:
	time -= delta
	glove -= delta
	apple -= delta
	praise -= delta
	if Input.is_key_pressed(KEY_1):
		time = 15.0
	if Input.is_key_pressed(KEY_2):
		glove = 60.0
	if Input.is_key_pressed(KEY_3):
		apple = 15.0
	if Input.is_key_pressed(KEY_4):
		praise = 5.0
	update_gauge("time", time)
	update_gauge("glove", glove)
	update_gauge("apple", apple)
	update_gauge("praise", praise)
	

	for g in $Gauges.get_children():
		#$Gauges.move_child(g, order.find(g))
		var gg = g.get_node("Gauge")
		gg.global_position.x = move_toward(
			gg.global_position.x,
			g.global_position.x if gg.value > 0.0 else g.global_position.x + 80 * gg.global_scale.x,
			delta * 320
		)
		gg.global_position.y = move_toward(
			gg.global_position.y,
			g.global_position.y,
			delta * 320
		)

func update_gauge(gauge: String, value: float) -> void:
	var g: Control = $Gauges.get_node(gauge)
	var gg = g.get_child(0)
		
	var last_value = g.global_position.x + 80 * gg.global_scale.x
	gg.value = value
	var order = $Gauges.get_children()
	order.sort_custom(func(a, b): return a.get_child(0).value < b.get_child(0).value)
	$Gauges.move_child(g, order.find(g))
	if value == gg.max_value and gg.global_position.x == last_value:
		await g.item_rect_changed
		gg.global_position.y = g.global_position.y
