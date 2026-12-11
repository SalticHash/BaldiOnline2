extends Control


func _ready() -> void:
	Settings.gui_scale_changed.connect(size_changed)
	get_window().size_changed.connect(size_changed)
	size_changed()

func size_changed() -> void:
	var window_size = get_window().size
	size = window_size / Settings.gui_scale
	scale = Settings.gui_scale * Vector2.ONE
