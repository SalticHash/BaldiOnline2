extends Control


func _ready() -> void:
	Settings.gui_scale_changed.connect(size_changed)
	get_window().size_changed.connect(size_changed)
	size_changed()

func size_changed() -> void:
	var window_size = get_window().size
	anchor_bottom = 0.0
	anchor_left = 0.0
	anchor_right = 0.0
	anchor_top = 0.0
	size = window_size / Settings.gui_scale
	position = Vector2.ZERO
	scale = Settings.gui_scale * Vector2.ONE
