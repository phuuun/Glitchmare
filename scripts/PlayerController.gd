class_name Player
extends CharacterBody2D

signal health_changed(health: int)
signal died

const MAX_HEALTH := 3
## Distance from the player's origin down to the soles of the feet.
const FEET_OFFSET := 69.0

@export var walk_speed := 500.0
@export var run_speed := 900.0
@export var jump_velocity := -1500.0
@export var gravity := 3924.0
## How fast movement ramps up and down: 3 means full speed after a third of a second.
@export var acceleration := 3.0

@onready var sprite: AnimatedSprite2D = $Sprite

var health := MAX_HEALTH
var is_dead := false
var controls_enabled := true
var _invincible := false
var _axis := 0.0


func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	var direction := 0.0

	if controls_enabled and not is_dead:
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = jump_velocity

		direction = Input.get_axis("move_left", "move_right")
		if direction != 0.0:
			sprite.flip_h = direction < 0.0
	else:
		_axis = 0.0

	_axis = ramp(_axis, direction, acceleration * delta)
	velocity.x = _axis * (run_speed if Input.is_action_pressed("sprint") else walk_speed)
	move_and_slide()
	if not is_dead:
		_animate()


## Eases towards the wanted direction, but turns around without sliding first.
static func ramp(axis: float, direction: float, step: float) -> float:
	return move_toward(0.0 if axis * direction < 0.0 else axis, direction, step)


func _animate() -> void:
	if not is_on_floor():
		sprite.play("jump")
	elif absf(velocity.x) < 10.0:
		sprite.play("idle")
	elif absf(velocity.x) <= walk_speed:
		sprite.play("walk")
	else:
		sprite.play("run")


func bounce(speed: float) -> void:
	velocity.y = -speed


func take_damage() -> void:
	if _invincible or is_dead:
		return
	health -= 1
	health_changed.emit(health)
	if health <= 0:
		die()
		return

	_invincible = true
	var flash := create_tween().set_loops(5)
	flash.tween_callback(sprite.set_modulate.bind(Color.RED))
	flash.tween_interval(0.1)
	flash.tween_callback(sprite.set_modulate.bind(Color.WHITE))
	flash.tween_interval(0.1)
	await flash.finished
	_invincible = false


func die() -> void:
	if is_dead:
		return
	is_dead = true
	velocity = Vector2.ZERO
	sprite.play("die")
	await get_tree().create_timer(2.0, false).timeout
	died.emit()
