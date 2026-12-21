@tool
extends Node2D

@export var max_value: float = 1.0
var current_value: float = 0.0
@export var value: float = 0.0 :
	set(v):
		value = clampf(v, 0.0, max_value)
@export var icon: StringName = &"time" :
	set(v):
		icon = v
		if !is_node_ready(): return
		$Icon.animation = icon

func _ready() -> void:
	$Icon.animation = icon
func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		scale = Vector2(2.0, 2.0)
	else:
		scale = Settings.gui_scale * Vector2(2.0, 2.0)
		print(scale)
	current_value = move_toward(current_value, value, delta * 1.5 * max_value)
	$Needle.frame = snappedi(remap(current_value, 0.0, max_value, 30, 0), 1)
