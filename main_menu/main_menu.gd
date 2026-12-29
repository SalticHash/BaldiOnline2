extends Control


func _ready() -> void:
	if Settings.entering_main_manually:
		Settings.entering_main_manually = false
		$Backdrop.hide()
		$Fade.hide()
		return
	if Settings.skip_main_menu:
		get_tree().change_scene_to_file.call_deferred("res://multiplayer/multiplayer.tscn")
		return
	await get_tree().create_timer(0.5).timeout
	$AnimationPlayer.play("intro")

var entering: bool = false
func _on_play_pressed() -> void:
	if entering: return
	entering = true
	get_tree().change_scene_to_file("res://multiplayer/multiplayer.tscn")

var exiting = false
func _on_close_pressed() -> void:
	if exiting: return
	exiting = true
	$Exit.play()
	await $Exit.finished
	get_tree().quit()
