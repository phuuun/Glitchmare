extends CanvasLayer
## Endless background: every Sprite2D child scrolls with the camera, nearer ones faster.

const MIN_ZOOM := 7.0

@export var speeds: Array[float] = [0.06, 0.14, 0.26]
@export var fog: ColorRect


func _process(_delta: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var camera := get_viewport().get_camera_2d()
	var at := camera.get_screen_center_position() if camera else Vector2.ZERO
	var index := 0
	for child in get_children():
		if child is Sprite2D:
			var picture := child as Sprite2D
			# Tall windows need a bigger picture to stay covered from top to bottom.
			var zoom := maxf(MIN_ZOOM, view.y / picture.texture.get_height() * 1.05)
			picture.scale = Vector2.ONE * zoom
			var height := picture.texture.get_height() * zoom
			var spare := maxf(height - view.y, 0.0)
			var down := clampf(0.6 + at.y * speeds[index] / 400.0, 0.0, 1.0)
			picture.region_rect = Rect2(at.x * speeds[index] / zoom * 2.0, 0, view.x / zoom + 1.0, picture.texture.get_height())
			picture.position.y = -spare * down
			index += 1
	if fog:
		(fog.material as ShaderMaterial).set_shader_parameter("camera", at * 0.0004)
