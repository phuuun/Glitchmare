extends Node2D

@export var die_sound: AudioStream

const FIRE_SOUND := preload("res://audio/sfx/API.mp3")

@onready var boss: AnimatedSprite2D = $Boss
@onready var fire: AnimatedSprite2D = $Fire
@onready var spell_bubble: AnimatedSprite2D = $SpellBubble
@onready var barrier: StaticBody2D = $Barrier
@onready var level := owner as Level

var _player: Player
var _defeated := false


func _process(_delta: float) -> void:
	if _player == null or _defeated:
		return
	if not level.has_all_pieces():
		level.hud.set_prompt("Need All Puzzle Pieces\n%d/%d" % [level.pieces, Level.TOTAL_PIECES])
		return
	level.hud.set_prompt(Device.pick("Press ENTER to", "Press Y to", "Tap here to") + "\nCast Spell")
	if Input.is_action_just_pressed("cast") and not _player.is_dead:
		_cast_spell(_player)


func _cast_spell(player: Player) -> void:
	_defeated = true
	level.hud.set_prompt("")
	player.controls_enabled = false

	spell_bubble.show()
	await _wait(2.0)
	spell_bubble.hide()

	fire.show()
	player.camera.shake(0.7)
	level.play_sfx(FIRE_SOUND)
	await _wait(0.5)

	boss.play("die")
	player.camera.shake(1.0)
	level.play_sfx(die_sound)
	await _wait(1.0)

	barrier.queue_free()
	player.controls_enabled = true
	await _wait(2.0)

	fire.hide()
	boss.queue_free()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _on_magic_circle_body_entered(body: Node2D) -> void:
	_player = body as Player
	_player.camera.focus(true)


func _on_magic_circle_body_exited(body: Node2D) -> void:
	(body as Player).camera.focus(false)
	_player = null
	level.hud.set_prompt("")
