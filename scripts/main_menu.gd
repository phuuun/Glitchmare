extends ChoiceScreen


func _ready() -> void:
	chosen.connect(_on_chosen)
	open()


func _on_chosen(play: bool) -> void:
	if play:
		Fade.to("res://scenes/level_1.tscn")
	else:
		get_tree().quit()
