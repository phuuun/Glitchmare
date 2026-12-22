extends TileMapLayer
## Turns flat ground into blocks: darker copies are stacked behind it, each a little further away.
## The engine scales every layer around the middle of the screen, which gives real perspective.

const LAYERS := 9
const FARTHEST := 0.9

@export var lifts: Node2D

var _lift_copies: Array[Dictionary] = []


func _ready() -> void:
	var ambient: Color = owner.ambient
	for i in LAYERS:
		var distance := float(i + 1) / LAYERS
		var layer := CanvasLayer.new()
		layer.layer = -1 - i
		layer.follow_viewport_enabled = true
		layer.follow_viewport_scale = lerpf(1.0, FARTHEST, distance)

		var dimmer := CanvasModulate.new()
		dimmer.color = ambient * lerpf(0.8, 0.4, distance)
		dimmer.color.a = 1.0
		layer.add_child(dimmer)

		var copy := TileMapLayer.new()
		copy.tile_set = tile_set
		copy.tile_map_data = tile_map_data
		copy.position = position
		copy.collision_enabled = false
		copy.occlusion_enabled = false
		layer.add_child(copy)

		if lifts:
			for lift in lifts.get_children():
				var picture := lift.get_node("Sprite").duplicate() as Sprite2D
				layer.add_child(picture)
				_lift_copies.append({lift = lift, picture = picture})
		add_child(layer)


func _process(_delta: float) -> void:
	for pair in _lift_copies:
		pair.picture.position = pair.lift.position
