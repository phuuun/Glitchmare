class_name Hud
extends CanvasLayer

const FULL_HEART := preload("res://sprites/ui/heart/Heart_1.png")
const EMPTY_HEART := preload("res://sprites/ui/heart/Heart_3.png")

@onready var death_screen: ChoiceScreen = $DeathScreen
@onready var win_screen: ChoiceScreen = $WinScreen


func set_health(health: int) -> void:
	for i in $Hearts.get_child_count():
		$Hearts.get_child(i).texture = FULL_HEART if i < health else EMPTY_HEART


func set_pieces(count: int, total: int) -> void:
	$Pieces.text = "Puzzle Pieces\n%d / %d" % [count, total]


func set_prompt(text: String) -> void:
	$Prompt.text = text
