extends Area2D

const COLLECT_SOUND := preload("res://audio/sfx/PUZZLE.mp3")


@onready var _phase := position.x * 0.01


func _process(_delta: float) -> void:
	$Sprite.position.y = sin(Time.get_ticks_msec() / 400.0 + _phase) * 7.0


func _on_body_entered(_body: Node2D) -> void:
	var level := owner as Level
	level.play_sfx(COLLECT_SOUND)
	level.collect_piece()
	Burst.at(level, global_position, Color(1.0, 0.82, 0.35), 22, 420.0)
	queue_free()
