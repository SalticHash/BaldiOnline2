extends Control




func size_changed() -> void:
	await get_tree().process_frame
	for g: Control in $Gauges.get_children():
		var gg: Node2D = g.get_node("Gauge")
		var offset = (160 * Settings.gui_scale) if gg.value <= 0.0 else 0.0
		gg.global_position = g.global_position + Vector2(offset, 0.0)
	scale = Settings.gui_scale * Vector2.ONE

func _ready() -> void:
	Settings.gui_scale_changed.connect(size_changed)
	get_window().size_changed.connect(size_changed)
	size_changed()


func _process(delta: float) -> void:
	for g in $Gauges.get_children():
		#$Gauges.move_child(g, order.find(g))
		var gg = g.get_node("Gauge")
		gg.global_position.x = move_toward(
			gg.global_position.x,
			g.global_position.x if gg.value > 0.0 else g.global_position.x + 80 * gg.global_scale.x,
			delta * 320 * Settings.gui_scale
		)
		gg.global_position.y = move_toward(
			gg.global_position.y,
			g.global_position.y,
			delta * 320 * Settings.gui_scale
		)

func update_gauge(gauge: String, value: float, max_value: float = NAN) -> void:
	var g: Control = $Gauges.get_node(gauge)
	var gg = g.get_child(0)
	if !is_nan(max_value): gg.max_value = max_value
		
	var last_value = g.global_position.x + 80 * gg.global_scale.x
	gg.value = value
	var order = $Gauges.get_children()
	order.sort_custom(func(a, b): return a.get_child(0).value < b.get_child(0).value)
	$Gauges.move_child(g, order.find(g))
	if value == gg.max_value and gg.global_position.x == last_value:
		await g.item_rect_changed
		gg.global_position.y = g.global_position.y
