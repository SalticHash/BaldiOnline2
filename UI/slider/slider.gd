extends Control

@onready var bar_tex: AtlasTexture = preload("res://UI/bar.tres")
@onready var bar_dither_tex: AtlasTexture = preload("res://UI/bar_dither.tres")
@export var min_value: float = 0.0
@export var max_value: float = 1.0

signal value_changed(value: float)
var bar: int = 0 :
	set(v):
		bar = clampi(v, 0, 10)
		value = remap(floorf(bar), 0, 10, min_value, max_value)
		value_changed.emit(value)
		if is_node_ready(): fill_bars(bar)
		#print(value)

var value: float = 0.0

func set_bar_on_value(new_value: float):
	bar = snappedi(remap(new_value, min_value, max_value, 0, 10), 1)

func fill_bars(bar_fill: int) -> void:
	for c: int in range(10):
		var b = $Bars.get_child(c)
		b.texture = bar_tex if (c + 1) <= bar_fill else bar_dither_tex
	
func _on_less_pressed() -> void:
	bar -= 1

func _on_more_pressed() -> void:
	bar += 1
