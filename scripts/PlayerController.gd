class_name Player
extends CharacterBody2D

signal health_changed(health: int)
signal died

const MAX_HEALTH := 3
## Distance from the player's origin down to the soles of the feet.
const FEET_OFFSET := 69.0
## Seconds a jump still counts after leaving a ledge, or before touching the ground.
const JUMP_GRACE := 0.12
## Pictures in which a foot comes down.
const STEPS := {"walk": [1, 3, 5, 7], "run": [3, 8]}

const JUMP_SOUND := preload("res://audio/sfx/jump.wav")
const LAND_SOUND := preload("res://audio/sfx/land.wav")
const STEP_SOUND := preload("res://audio/sfx/step.wav")
const HURT_SOUND := preload("res://audio/sfx/hurt.wav")
const DIE_SOUND := preload("res://audio/sfx/die.wav")

@export var walk_speed := 500.0
@export var run_speed := 900.0
@export var jump_velocity := -1500.0
@export var gravity := 3924.0
## How fast movement ramps up and down: 3 means full speed after a third of a second.
@export var acceleration := 3.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var camera: GameCamera = $Camera2D
@onready var _hitbox: CollisionShape2D = $CollisionShape2D
@onready var _level := get_parent() as Level
@onready var _sprite_scale := sprite.scale

var health := MAX_HEALTH
var is_dead := false
var controls_enabled := true
var _invincible := false
var _axis := 0.0
var _since_floor := 0.0
var _since_press := 1.0

## The last place on solid ground with room on both sides. Falls lead back here.
@onready var safe_spot := global_position


func _ready() -> void:
	sprite.frame_changed.connect(_step)


func _physics_process(delta: float) -> void:
	velocity.y += gravity * delta
	var direction := 0.0

	if controls_enabled and not is_dead:
		_since_floor = 0.0 if is_on_floor() else _since_floor + delta
		_since_press = 0.0 if Input.is_action_just_pressed("jump") else _since_press + delta
		if _since_press <= JUMP_GRACE and _since_floor <= JUMP_GRACE:
			_since_press = 1.0
			_since_floor = 1.0
			velocity.y = jump_velocity
			_squash(Vector2(0.82, 1.18))
			_dust(6)
			_level.play_sfx(JUMP_SOUND, 0.06)

		direction = Input.get_axis("move_left", "move_right")
		if direction != 0.0:
			sprite.flip_h = direction < 0.0
			# The body is drawn beside the picture's middle, so mirroring has to happen around the hitbox.
			sprite.position.x = 2.0 * _hitbox.position.x if sprite.flip_h else 0.0
	else:
		_axis = 0.0

	_axis = ramp(_axis, direction, acceleration * delta)
	velocity.x = _axis * (run_speed if Input.is_action_pressed("sprint") else walk_speed)
	var was_airborne := not is_on_floor()
	var fall_speed := velocity.y
	move_and_slide()
	if was_airborne and is_on_floor() and fall_speed > 500.0:
		_squash(Vector2(1.2, 0.8))
		_dust(10)
		_level.play_sfx(LAND_SOUND, 0.08, clampf(fall_speed / 1900.0, 0.35, 1.0))
		var ground := get_last_slide_collision().get_collider() as MovingPlatform
		if ground:
			ground.dip()
		if fall_speed > 1900.0:
			camera.shake(0.35)
	if not is_dead:
		_animate()
		if is_on_floor() and _on_solid_ground():
			safe_spot = global_position


## Eases towards the wanted direction, but turns around without sliding first.
static func ramp(axis: float, direction: float, step: float) -> float:
	return move_toward(0.0 if axis * direction < 0.0 else axis, direction, step)


func _animate() -> void:
	if not is_on_floor():
		sprite.play("jump")
	elif absf(velocity.x) < 10.0:
		sprite.play("idle")
	elif absf(velocity.x) <= walk_speed:
		sprite.play("walk", 1.7)
	else:
		sprite.play("run", 3.0)


func _step() -> void:
	if is_on_floor() and sprite.frame in STEPS.get(sprite.animation, []):
		_level.play_sfx(STEP_SOUND, 0.12)


## Stretches the picture for a moment; the feet stay where they are.
func _squash(shape: Vector2) -> void:
	sprite.scale = _sprite_scale * shape
	sprite.position.y = FEET_OFFSET * (1.0 - shape.y)
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(sprite, "scale", _sprite_scale, 0.22)
	tween.tween_property(sprite, "position:y", 0.0, 0.22)


func _dust(count: int) -> void:
	Burst.at(get_parent(), global_position + Vector2(17, FEET_OFFSET), Color(0.75, 0.85, 0.8, 0.55), count, 170.0)


func _on_solid_ground() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is TileMapLayer:
			return [-60.0, 60.0].all(func(side: float) -> bool: return test_move(global_transform.translated(Vector2(side, 0)), Vector2(0, 12)))
	return false


func bounce(speed: float) -> void:
	velocity.y = -speed
	_since_floor = 1.0


func heal() -> void:
	health = MAX_HEALTH
	health_changed.emit(health)


## Falling out of the level costs a heart, not the whole run.
func fall_out() -> void:
	if is_dead:
		return
	take_damage()
	if is_dead:
		set_physics_process(false)
	else:
		_move_to(safe_spot)


func revive(spot: Vector2) -> void:
	Input.action_release("jump")  # the A button that picked "Yes" is no jump
	is_dead = false
	set_physics_process(true)
	heal()
	_move_to(spot)
	_protect()


func _move_to(spot: Vector2) -> void:
	global_position = spot
	velocity = Vector2.ZERO
	_axis = 0.0
	safe_spot = spot
	camera.snap()
	Burst.at(get_parent(), spot + Vector2(17, 30), Color(0.6, 0.9, 1.0), 20, 320.0)


func take_damage() -> void:
	if _invincible or is_dead:
		return
	health -= 1
	health_changed.emit(health)
	if health <= 0:
		die()
	else:
		_level.play_sfx(HURT_SOUND, 0.04)
		_protect()


## A second of blinking in which nothing hurts.
func _protect() -> void:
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
	_level.play_sfx(DIE_SOUND)
	velocity = Vector2.ZERO
	sprite.play("die")
	await get_tree().create_timer(2.0, false).timeout
	died.emit()
