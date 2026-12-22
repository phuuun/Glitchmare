extends AnimatableBody2D

@export var travel := Vector2(0, -300)
@export var speed := 200.0

@onready var _start := position

var _time := 0.0


func _physics_process(delta: float) -> void:
	_time += delta
	position = _start + travel.normalized() * pingpong(_time * speed, travel.length())
