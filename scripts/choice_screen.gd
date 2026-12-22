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
## Where the buttons are when pressed down, in pixels of a 1280x720 picture. They glow while picked.
@export var first_button := Rect2()
@export var second_button := Rect2()

## Presses this soon after opening were meant for the game, not for the menu.
const GRACE := 0.5

var _first := true
var _open_for := 0.0


func open() -> void:
	_select(start_on_first)
	_open_for = 0.0
	show()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


func _process(delta: float) -> void:
	_open_for += delta
	if is_visible_in_tree():
		queue_redraw()


## A breathing golden rim and a soft shine around the picked button.
func _draw() -> void:
	var button := first_button if _first else second_button
	if not button.has_area():
		return
	var unit := size / Vector2(1280, 720)
	var pulse := 0.75 + 0.25 * sin(Time.get_ticks_msec() / 220.0)
	button = Rect2(button.position * unit, button.size * unit)
	draw_rect(button.grow(-6.0 * unit.y), Color(1, 0.8, 0.3, 0.22 * pulse))
	for ring in 7:
		var rim := StyleBoxFlat.new()
		rim.draw_center = false
		rim.border_color = Color(1, 0.8, 0.3, pulse if ring == 0 else pulse * 0.42 * (1.0 - ring / 7.0))
		rim.set_border_width_all(ceili(4.0 * unit.y))
		rim.set_corner_radius_all(ceili((10.0 + 4.0 * ring) * unit.y))
		draw_style_box(rim, button.grow(4.0 * (ring + 1) * unit.y))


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
	elif _open_for < GRACE:
		return
	elif event.is_action_pressed("confirm"):
		chosen.emit(_first)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var clicked: Vector2 = event.position / size
		chosen.emit((clicked.y if vertical else clicked.x) < split)
