extends CanvasLayer
## Escape opens and closes this.


func _ready() -> void:
	hide()
	%Resume.pressed.connect(_toggle)
	%Restart.pressed.connect(func() -> void: Fade.to(owner.scene_file_path))
	%Menu.pressed.connect(func() -> void: Fade.to(Level.MAIN_MENU))


func _unhandled_input(event: InputEvent) -> void:
	# While another screen has paused the game, there is nothing to pause.
	if not Fade.busy and event.is_action_pressed("pause") and (visible or not get_tree().paused):
		_toggle()


func _toggle() -> void:
	visible = not visible
	get_tree().paused = visible
	if visible:
		%Resume.grab_focus()
