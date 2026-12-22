class_name Fade
extends CanvasLayer
## Fade.to(scene) darkens the screen, swaps the scene, and brightens it again.

static var busy := false

var _curtain := ColorRect.new()


static func to(scene: String) -> void:
	if busy:
		return
	busy = true
	var fade := Fade.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(fade)
	fade._run(scene)


func _run(scene: String) -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_curtain.color = Color(0.02, 0.03, 0.05, 0.0)
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_curtain)

	get_tree().paused = true
	await create_tween().tween_property(_curtain, "color:a", 1.0, 0.25).finished
	get_tree().change_scene_to_file(scene)
	await get_tree().scene_changed
	get_tree().paused = false
	busy = false
	await create_tween().tween_property(_curtain, "color:a", 0.0, 0.35).finished
	queue_free()
