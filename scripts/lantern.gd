extends Sprite2D
## A checkpoint. Standing next to it lights it, and lighting it for the first time refills the hearts.

const LIGHT_SOUND := preload("res://audio/sfx/lantern.wav")
const UNLIT := Color(0.45, 0.5, 0.65)

var lit := false

@onready var _light: PointLight2D = $Light
@onready var _level := owner as Level


func _ready() -> void:
	modulate = UNLIT
	_light.base *= 0.35


func _physics_process(_delta: float) -> void:
	var player := _level.player
	var gap := player.global_position + Vector2(17, 26) - global_position
	if absf(gap.x) > 90.0 or absf(gap.y) > 60.0 or player.is_dead or not player.is_on_floor():
		return
	_level.checkpoint = global_position + Vector2(-17, -34)
	if not lit:
		lit = true
		modulate = Color.WHITE
		_light.base /= 0.35
		player.heal()
		_level.play_sfx(LIGHT_SOUND)
		Burst.at(_level, global_position + Vector2(0, -20), Color(1, 0.75, 0.35), 22, 340.0)
