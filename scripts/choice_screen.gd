class_name ChoiceScreen
extends TextureRect
## Full-screen picture menu with two options, one picture per highlighted option.
## The first option is the left (or top) one.

signal chosen(first: bool)

@export var first_picture: Texture2D
@export var second_picture: Texture2D
@export var start_on_first := true
## Options sit above each other instead of side by side (only matters for the mouse).
@export var vertical := false
## Where a click stops counting as the first option, as a fraction of the screen.
@export var split := 0.5

var _first := true


func open() -> void:
	_select(start_on_first)
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func _select(first: bool) -> void:
	_first = first
	texture = first_picture if first else second_picture


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("menu_previous"):
		_select(true)
	elif event.is_action_pressed("menu_next"):
		_select(false)
	elif event.is_action_pressed("confirm"):
		chosen.emit(_first)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked: Vector2 = event.position / size
		chosen.emit((clicked.y if vertical else clicked.x) < split)
