class_name GameCamera
extends Camera2D
## Looks ahead of the player, and shakes on request.

const LOOK_AHEAD := 110.0

@export var wide_zoom := 1.6
@export var close_zoom := 1.95

var _shake := 0.0
var _close := false


func _ready() -> void:
	zoom = Vector2.ONE * wide_zoom


func _physics_process(delta: float) -> void:
	var player := get_parent() as Player
	var ahead := clampf(player.velocity.x / player.walk_speed, -1.4, 1.4) * LOOK_AHEAD
	position = position.lerp(Vector2(ahead, -40.0), 1.0 - exp(-2.5 * delta))
	zoom = zoom.lerp(Vector2.ONE * (close_zoom if _close else wide_zoom), 1.0 - exp(-2.0 * delta))
	_shake = move_toward(_shake, 0.0, delta * 2.2)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * _shake * 26.0


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func focus(close: bool) -> void:
	_close = close
