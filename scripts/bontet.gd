class_name Bontet
extends Area2D

@export var travel := Vector2(150, 0)
@export var speed := 100.0
@export var bounce_speed := 1200.0

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var _start := position

const STOMP_SOUND := preload("res://audio/sfx/KEGENCET.mp3")

var is_squashed := false
var _time := 0.0


func _ready() -> void:
	sprite.frame = randi() % 16  # so a group does not move in step


func _physics_process(delta: float) -> void:
	if is_squashed:
		return
	_time += delta
	var previous_x := position.x
	position = _start + travel.normalized() * pingpong(_time * speed, travel.length())
	if position.x != previous_x:
		sprite.flip_h = position.x < previous_x

	for body in get_overlapping_bodies():
		if body is Player:
			_touch(body)


func _touch(player: Player) -> void:
	if player.is_dead or is_squashed:
		return
	# Overlaps are reported about two frames late, so judge by where the feet were back then.
	var fallen := maxf(player.velocity.y, 0.0) * get_physics_process_delta_time() * 2.0
	if player.global_position.y + Player.FEET_OFFSET - fallen > global_position.y:
		player.take_damage()
	elif player.velocity.y >= 0.0:
		_squash(player)


func _squash(player: Player) -> void:
	is_squashed = true
	sprite.play("squash")
	player.bounce(bounce_speed)
	player.camera.shake(0.4)
	Burst.at(owner, global_position, Color(0.95, 0.95, 1.0), 18, 380.0)
	$Glow.hide()
	(owner as Level).play_sfx(STOMP_SOUND)
	await get_tree().create_timer(0.3, false).timeout
	queue_free()
