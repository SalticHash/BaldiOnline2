extends Control


signal text_changed(new_text: String)
@export var top_text: String = ""
@export var placeholder_text: String = ""

@export_group("Font Config")
@export var font_size: float = 24.0
@export var caret_width: float = 1.5
var text: String = ""

func _ready() -> void:
	Settings.gui_scale_changed.connect(update)
	$TopLabel.text = top_text
	$LineEdit.placeholder_text = placeholder_text
	update()

func update():
	$LineEdit.add_theme_font_size_override("font_size", roundi(font_size * Settings.gui_scale))
	$LineEdit.add_theme_constant_override("caret_width", roundi(caret_width * Settings.gui_scale))

func set_text(new_text: String) -> void:
	text_changed.emit(new_text)
	text = new_text
	if $LineEdit.text != new_text: $LineEdit.text = new_text
