extends Node
## Knows what the player is holding right now, so hints and touch controls can follow along.

signal changed

enum Kind { KEYBOARD, PAD, TOUCH }

const TURN := "Turn your phone sideways to play"

var kind := Kind.KEYBOARD
var _turn := Label.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	if OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile"):
		kind = Kind.TOUCH
	if OS.has_feature("web"):
		AudioServer.set_bus_volume_db(0, -3.0)  # browsers play without the limiter
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_turn.text = TURN
	_turn.theme = preload("res://scenes/theme.tres")
	_turn.add_theme_font_size_override("font_size", 90)
	_turn.add_theme_stylebox_override("normal", _black())
	_turn.autowrap_mode = TextServer.AUTOWRAP_WORD
	_turn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_turn.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_turn)
	get_viewport().size_changed.connect(_check_turned)
	_check_turned()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_use(Kind.TOUCH)
	elif event is InputEventKey:
		_use(Kind.KEYBOARD)
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.5:
		_use(Kind.PAD)


## The text for the device in use.
func pick(keyboard: String, pad: String, touch: String) -> String:
	return [keyboard, pad, touch][kind]


func _use(new_kind: Kind) -> void:
	if kind != new_kind:
		kind = new_kind
		_check_turned()
		changed.emit()


func _check_turned() -> void:
	var size := get_viewport().get_visible_rect().size
	_turn.visible = kind == Kind.TOUCH and size.y > size.x


func _black() -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.02, 0.03, 0.05)
	box.set_content_margin_all(120)
	return box
