extends Control


func _ready() -> void:
	Settings.gui_scale_changed.connect(size_changed)
	size_changed(Settings.gui_scale)

func size_changed(v: float) -> void:
	var window_size = get_window().size
	anchor_bottom = 0.0
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	size = window_size / v
	position = Vector2.ZERO
	scale = v * Vector2.ONE
