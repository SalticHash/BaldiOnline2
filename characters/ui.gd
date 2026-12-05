extends Control

var GUI_SCALE = 2.0
func _ready() -> void:
	get_window().size_changed.connect(size_changed)

func size_changed() -> void:
	var window_size = get_window().size
	size = window_size / GUI_SCALE
	scale = GUI_SCALE * Vector2.ONE
