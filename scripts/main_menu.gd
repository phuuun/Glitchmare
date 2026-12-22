extends ChoiceScreen


func _ready() -> void:
	chosen.connect(_on_chosen)
	open()
	Device.changed.connect(_show_controls)
	_show_controls()


func _on_chosen(play: bool) -> void:
	if play:
		Fade.to("res://scenes/level_1.tscn")
	elif OS.has_feature("web"):  # a web page cannot close itself
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		get_tree().quit()


func _show_controls() -> void:
	$Controls.text = Device.pick(
			"A/D move    Shift run    Space jump    S look down    Enter cast    Esc pause",
			"Stick move    X run    A jump    Down look down    Y cast    Start pause",
			"Left thumb moves, push further to run    Right thumb jumps")
