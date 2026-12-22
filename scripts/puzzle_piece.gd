extends Area2D

const COLLECT_SOUND := preload("res://audio/sfx/PUZZLE.mp3")


func _on_body_entered(_body: Node2D) -> void:
	var level := owner as Level
	level.play_sfx(COLLECT_SOUND)
	level.collect_piece()
	queue_free()
