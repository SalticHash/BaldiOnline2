@tool
extends Node3D

@export var sprite: Texture :
	set(v):
		sprite = v
		if !is_node_ready(): return
		$Sprite.texture = sprite

func _ready() -> void:
	$Sprite.texture = sprite
