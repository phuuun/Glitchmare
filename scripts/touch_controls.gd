class_name TouchControls
extends CanvasLayer
## Left thumb: a stick that appears where it lands; push it further to run, pull it down to look down.
## Right thumb: jump, anywhere on the right half. The spell prompt itself can be tapped.

const REACH := 130.0
const RUN_FROM := 0.95
const WALK_AGAIN := 0.7

var _stick := -1  # the finger on the stick
var _origin := Vector2.ZERO
var _tilt := Vector2.ZERO
var _fingers := {}  # finger -> the button it holds
var _held := {}

@onready var _face: Control = $Face
@onready var _level := owner as Level


func _ready() -> void:
	_face.draw.connect(_draw_face)
	Device.changed.connect(_refresh)
	_refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_UNPAUSED:
		_refresh()
	elif what == NOTIFICATION_EXIT_TREE:
		_let_go()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag and event.index == _stick:
		_move_stick(event.position)


func _touch(finger: int, spot: Vector2) -> void:
	var prompt: Control = _level.hud.get_node("%PromptBox")
	if spot.distance_to(_pause_spot()) < 120.0:
		_hold(finger, "pause")
	elif prompt.visible and prompt.get_global_rect().grow(40.0).has_point(spot):
		_hold(finger, "cast")
	elif spot.x > _face.size.x / 2.0:
		_hold(finger, "jump")
	elif _stick < 0:
		_stick = finger
		_origin = spot
		_move_stick(spot)


func _release(finger: int) -> void:
	if finger == _stick:
		_stick = -1
		_tilt = Vector2.ZERO
		for action: String in ["move_left", "move_right", "sprint", "look_down"]:
			_send(action, false)
	elif _fingers.has(finger):
		var action: String = _fingers[finger]
		_fingers.erase(finger)
		_send(action, action in _fingers.values())
	_face.queue_redraw()


func _hold(finger: int, action: String) -> void:
	_send(action, false)  # a second finger on the same button counts as a new press
	_fingers[finger] = action
	_send(action, true)
	_face.queue_redraw()


func _move_stick(spot: Vector2) -> void:
	# The stick trails a thumb that slides too far, so turning around stays quick.
	_origin = spot + (_origin - spot).limit_length(REACH * 1.25)
	_tilt = (spot - _origin) / REACH
	var sideways := absf(_tilt.x)
	_send("move_left", _tilt.x < -0.25)
	_send("move_right", _tilt.x > 0.25)
	_send("sprint", sideways > (WALK_AGAIN if _held.has("sprint") else RUN_FROM))
	_send("look_down", _tilt.y > 0.7 and sideways < 0.25)
	_face.queue_redraw()


func _send(action: String, pressed: bool) -> void:
	if _held.has(action) == pressed:
		return
	if pressed:
		_held[action] = true
	else:
		_held.erase(action)
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	Input.parse_input_event(event)


func _let_go() -> void:
	_stick = -1
	_tilt = Vector2.ZERO
	_fingers.clear()
	for action: String in _held.keys():
		_send(action, false)


func _refresh() -> void:
	if not is_node_ready():
		return
	visible = Device.kind == Device.Kind.TOUCH and can_process()
	_let_go()
	_face.queue_redraw()


func _pause_spot() -> Vector2:
	return Vector2(_face.size.x - 110.0, 100.0)


func _draw_face() -> void:
	var base := _origin if _stick >= 0 else Vector2(270.0, _face.size.y - 240.0)
	_disc(base, REACH, 0.16)
	_disc(base + _tilt.limit_length(1.0) * REACH, 62.0, 0.5 if _held.has("sprint") else 0.32)
	var jump := Vector2(_face.size.x - 230.0, _face.size.y - 220.0)
	_disc(jump, 120.0, 0.45 if _held.has("jump") else 0.22)
	_blocks(jump, 14.0, ["...#...", "..###..", ".#####.", "#######", "..###..", "..###.."])
	_disc(_pause_spot(), 62.0, 0.22)
	_blocks(_pause_spot(), 10.0, ["##.##", "##.##", "##.##", "##.##", "##.##"])


## A round button with stepped edges, like the rest of the art.
func _disc(center: Vector2, radius: float, strength: float) -> void:
	var step := 8.0
	var rows := int(radius / step)
	for row in range(-rows, rows):
		var y := (row + 0.5) * step
		var half := snappedf(sqrt(radius * radius - y * y), step)
		_face.draw_rect(Rect2(center.x - half, center.y + row * step, half * 2.0, step), Color(0.75, 0.95, 1.0, strength))


func _blocks(center: Vector2, size: float, rows: Array) -> void:
	var corner := center - Vector2(rows[0].length(), rows.size()) * size / 2.0
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				_face.draw_rect(Rect2(corner + Vector2(x, y) * size, Vector2(size, size)), Color(1, 1, 1, 0.75))
