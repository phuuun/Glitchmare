extends PointLight2D
## A light that breathes like a flame.

@export var amount := 0.15
@export var speed := 6.0

@onready var _base := energy
@onready var _phase := randf() * 100.0


func _process(_delta: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0 * speed + _phase
	energy = _base * (1.0 + amount * (0.6 * sin(t) + 0.4 * sin(t * 2.7)))
