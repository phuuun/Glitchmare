class_name Burst
extends CPUParticles2D
## A one-off puff of square pixels.


static func at(parent: Node, where: Vector2, tint: Color, count := 14, force := 260.0) -> void:
	var burst := Burst.new()
	burst.color = tint
	burst.amount = count
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.lifetime = 0.55
	burst.direction = Vector2.UP
	burst.spread = 85.0
	burst.gravity = Vector2(0, 700)
	burst.initial_velocity_min = force * 0.35
	burst.initial_velocity_max = force
	burst.scale_amount_min = 4.0
	burst.scale_amount_max = 8.0
	burst.z_index = 4
	parent.add_child(burst)
	burst.global_position = where
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
