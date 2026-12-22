extends TileMapLayer
## Drops a soft shadow of the ground onto the brick wall behind it, and nowhere else.

const OFFSET := Vector2(16, 22)

@export var wall: TileMapLayer


func _ready() -> void:
	var shadow := Node2D.new()
	shadow.draw.connect(_draw_shadow.bind(shadow))
	wall.add_child(shadow)


func _draw_shadow(shadow: Node2D) -> void:
	var size := Vector2(tile_set.tile_size)
	for cell in get_used_cells():
		var cast := Rect2(position - wall.position + map_to_local(cell) - size / 2 + OFFSET, size)
		var first := wall.local_to_map(cast.position)
		for step: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			if wall.get_cell_source_id(first + step) != -1:
				var brick := Rect2(wall.map_to_local(first + step) - size / 2, size)
				shadow.draw_rect(cast.intersection(brick), Color(0, 0, 0, 0.5))
