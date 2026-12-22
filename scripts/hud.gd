class_name Hud
extends CanvasLayer

const FULL_HEART := preload("res://sprites/ui/heart/Heart_1.png")
const EMPTY_HEART := preload("res://sprites/ui/heart/Heart_3.png")
const MISSING := Color(0.6, 0.75, 0.8, 0.45)

@onready var death_screen: ChoiceScreen = $DeathScreen
@onready var win_screen: ChoiceScreen = $WinScreen


func set_health(health: int) -> void:
	for i in %Hearts.get_child_count():
		var heart: TextureRect = %Hearts.get_child(i)
		var full := i < health
		if heart.texture == FULL_HEART and not full:
			_pop(heart, 1.7)
		heart.texture = FULL_HEART if full else EMPTY_HEART


func set_pieces(count: int, total: int) -> void:
	%Count.text = "%d/%d" % [count, total]
	for i in %Pieces.get_child_count():
		var piece: TextureRect = %Pieces.get_child(i)
		var found := i < count
		if found and piece.modulate == MISSING:
			_pop(piece, 1.9)
		piece.modulate = Color.WHITE if found else MISSING


func set_prompt(text: String) -> void:
	%Prompt.text = text
	%PromptBox.visible = not text.is_empty()


func _pop(control: Control, size: float) -> void:
	control.pivot_offset = control.size / 2.0
	control.scale = Vector2.ONE * size
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(control, "scale", Vector2.ONE, 0.4)
