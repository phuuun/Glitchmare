class_name MovingPlatform
extends AnimatableBody2D

@export var travel := Vector2(0, -300)
@export var speed := 200.0

@onready var _start := position
@onready var _sprite: AnimatedSprite2D = $Sprite

var _time := 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	position = _start + travel.normalized() * pingpong(_time * speed, travel.length())


## Gives way a little under someone landing. Only the picture moves.
func dip() -> void:
	$Crumbs.restart()
	var tween := create_tween()
	tween.tween_property(_sprite, "position:y", 7.0, 0.07)
	tween.tween_property(_sprite, "position:y", 0.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
