class_name GameCamera
extends Camera2D
## Shows where the player is heading: further ahead at speed, and downwards during a fall.
## Small hops leave the height alone, so the picture stays calm.

## How many seconds of running to look ahead.
const LEAD := 0.34
const PEEK := 270.0
const HOP := 190.0

@export var wide_zoom := 1.4
@export var close_zoom := 1.95

var _shake := 0.0
var _close := false
var _lead := 0.0
var _down := 0.0
var _floor_y := 0.0
var _peek_time := 0.0

@onready var _player := get_parent() as Player


func _ready() -> void:
	zoom = Vector2.ONE * wide_zoom
	top_level = true
	snap()


func _physics_process(delta: float) -> void:
	var feet := _player.global_position
	var falling := maxf(_player.velocity.y, 0.0)
	var grounded := _player.is_on_floor()
	# Follow the floor, not every hop; give in when the player leaves that band.
	_floor_y = feet.y if grounded else clampf(_floor_y, feet.y, feet.y + HOP)

	var peeking := grounded and _player.controls_enabled and absf(_player.velocity.x) < 10.0 and Input.is_action_pressed("look_down")
	_peek_time = _peek_time + delta if peeking else 0.0
	var down := PEEK if _peek_time > 0.2 else clampf((falling - 500.0) * 0.28, 0.0, 330.0)

	_lead = lerpf(_lead, _player.velocity.x * LEAD, _ease(3.5, delta))
	_down = lerpf(_down, down, _ease(7.0, delta))
	var x := lerpf(global_position.x, feet.x + 17.0 + _lead, _ease(14.0, delta))
	var y := lerpf(global_position.y, _floor_y - 50.0 + _down, _ease(18.0 if falling > 500.0 else 6.0, delta))
	global_position = Vector2(x, y)

	zoom = zoom.lerp(Vector2.ONE * (close_zoom if _close else wide_zoom), _ease(2.0, delta))
	_shake = move_toward(_shake, 0.0, delta * 2.2)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * _shake * 26.0


## Jumps straight to the player, for when they were moved.
func snap() -> void:
	_lead = 0.0
	_down = 0.0
	_floor_y = _player.global_position.y
	global_position = _player.global_position + Vector2(17, -50)


func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)


func focus(close: bool) -> void:
	_close = close


static func _ease(speed: float, delta: float) -> float:
	return 1.0 - exp(-speed * delta)
