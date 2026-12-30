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
	if Engine.is_editor_hint(): return
	Settings.gui_scale_changed.connect(updated)
	updated(Settings.gui_scale)

func updated(v):
	scale = Vector2(v, v)

func _process(delta: float) -> void:
	current_value = move_toward(current_value, value, delta * 1.5 * max_value)
	$Needle.frame = snappedi(remap(current_value, 0.0, max_value, 30, 0), 1)
