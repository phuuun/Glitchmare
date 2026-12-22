class_name Level
extends Node2D

const TOTAL_PIECES := 9
const MAIN_MENU := "res://scenes/main_menu.tscn"

## Leave empty on the last level.
@export_file("*.tscn") var next_level := ""

## How dark the world is where no light reaches.
@export var ambient := Color(0.5, 0.58, 0.72)

@onready var hud: Hud = $HUD
@onready var player: Player = $Player

var pieces := 0

## Where the player comes back after dying: the last lantern, or the start.
@onready var checkpoint := player.global_position
@onready var _last_health := player.health


func _ready() -> void:
	player.health_changed.connect(_on_health_changed)
	player.died.connect(_show_screen.bind(hud.death_screen))
	hud.death_screen.chosen.connect(_on_death_choice)
	hud.win_screen.chosen.connect(_on_win_choice)
	hud.set_pieces(pieces, TOTAL_PIECES)


func _on_health_changed(health: int) -> void:
	hud.set_health(health)
	var hurt := health < _last_health
	_last_health = health
	if not hurt:
		return
	player.camera.shake(0.8)
	var look: ShaderMaterial = $Screen/Look.material
	create_tween().tween_method(func(value: float) -> void: look.set_shader_parameter("glitch", value), 1.0, 0.0, 0.45)


func collect_piece() -> void:
	pieces = mini(pieces + 1, TOTAL_PIECES)
	hud.set_pieces(pieces, TOTAL_PIECES)


func has_all_pieces() -> bool:
	return pieces >= TOTAL_PIECES


## Wobble varies the pitch a little, so repeated sounds do not drill.
func play_sfx(stream: AudioStream, wobble := 0.0, volume := 1.0) -> void:
	var sfx := AudioStreamPlayer.new()
	sfx.stream = stream
	sfx.pitch_scale = randf_range(1.0 - wobble, 1.0 + wobble)
	sfx.volume_linear = volume
	sfx.finished.connect(sfx.queue_free)
	add_child(sfx)
	sfx.play()


func _show_screen(screen: ChoiceScreen) -> void:
	get_tree().paused = true
	screen.open()


func _go_to(scene: String) -> void:
	Fade.to(scene)


func _on_death_pit_body_entered(body: Node2D) -> void:
	(body as Player).fall_out()


func _on_portal_body_entered(body: Node2D) -> void:
	if not (body as Player).is_dead:
		_show_screen(hud.win_screen)


func _on_death_choice(first: bool) -> void:
	if not first:
		_go_to(MAIN_MENU)
		return
	hud.death_screen.hide()
	get_tree().paused = false
	player.revive(checkpoint)


func _on_win_choice(quit: bool) -> void:
	_go_to(MAIN_MENU if quit or next_level.is_empty() else next_level)
