@tool
extends Area3D

@export var front_texture: Texture :
	set(v):
		front_texture = v
		updated()
@export var back_texture: Texture :
	set(v):
		back_texture = v
		updated()

var open: bool = false
var locked: bool = false

func updated():
	if !is_node_ready(): return
	MeshHelper.set_face_albedo($Mesh, front_texture, back_texture)

func _ready() -> void:
	updated()
	if Engine.is_editor_hint(): return
	if !is_multiplayer_authority(): return
	body_entered.connect(_on_body_entered)
	$LockTimer.timeout.connect(_on_lock_timer_timeout)
	$Timer.timeout.connect(_on_timer_timeout)

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	var anim = "lock" if locked else "open" if open else "close"
	$Sprites/Back.play(anim)
	$Sprites/Front.play(anim)
	
	$Solid/Collision.disabled = !locked
	if !is_multiplayer_authority(): return
	if has_overlapping_bodies() and !locked:
		if !open: play_sound.rpc()
		open = true
		$Timer.start()

func _on_timer_timeout() -> void:
	if !is_multiplayer_authority(): return
	open = false

@rpc("authority", "call_local", "reliable")
func play_sound():
	$Sound.play()

@rpc("authority", "call_local", "reliable")
func lock():
	$LockSound.play()
	
	open = false
	locked = true
	$LockTimer.start()
	

func _on_body_entered(body: Node3D) -> void:
	if !is_multiplayer_authority(): return
	if !body.is_in_group("player"): return
	if open: return
	
	Server.alert_baldi(10, body)


func _on_lock_timer_timeout() -> void:
	locked = false
