@tool
extends Node2D

var current_value: float = 0.0
@export_range(0.0, 1.0) var value: float = 0.0 :
	set(v):
		value = clampf(v, 0.0, 1.0)
@export var icon: StringName = &"time" :
	set(v):
		icon = v
		if !is_node_ready(): return
		$Icon.animation = icon

func _ready() -> void:
	$Icon.animation = icon
func _process(delta: float) -> void:
	current_value = move_toward(current_value, value, delta * 1.5)
	$Needle.frame = snappedi(remap(current_value, 0.0, 1.0, 30, 0), 1)
