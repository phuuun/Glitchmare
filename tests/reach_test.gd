extends SceneTree
## Searches real player movement (walk, run, jump, ride) from the start of a level and checks that
## every puzzle piece, the boss circle and the portal can be reached. Enemies are ignored.
## godot --headless -s tests/reach_test.gd -- res://scenes/level_1.tscn
## A long level can be searched in three parts at once: "to_middle" (start to a piece about two thirds in),
## "from_middle" (middle piece to the boss circle and portal) and "from_circle" (boss circle to the
## pieces near it). Each part starts at a spot another part proves reachable, so together they cover all.

const PHASES := 6
const STEP := 1.0 / 60.0
const TIME_LIMIT_MS := 40000

var player: Player
var platforms: Array[StaticBody2D] = []
var lifts: Array[Dictionary] = []  # start, travel
var goals: Array[Node2D] = []
var reached := {}
var seen := {}
var queue: Array = []
var pit_y: float


func _initialize() -> void:
	# A script error aborts _search and returns null, so the process never hangs.
	quit(0 if await _search() == true else 1)


func _search() -> bool:
	change_scene_to_file(OS.get_cmdline_user_args()[0])
	while current_scene == null:
		await process_frame
	for i in 2:
		await physics_frame
	var level := current_scene as Level
	player = level.player
	pit_y = level.get_node("DeathPit").global_position.y - 100.0
	goals.assign(level.get_node("Pieces").get_children())
	goals.append(level.get_node("BossArea/MagicCircle"))
	goals.append(level.get_node("Portal"))  # the barrier is absent here, as after the spell
	# Freeze everything except the ground. This also takes triggers and the barrier out of physics.
	for child in level.get_children():
		if child != player:
			child.process_mode = Node.PROCESS_MODE_DISABLED
	player.set_physics_process(false)
	# Static stand-ins for the lifts, so they can be put at any height at once.
	for lift in level.get_node("Platforms").get_children():
		var stand_in := StaticBody2D.new()
		stand_in.add_child(lift.get_node("CollisionShape2D").duplicate())
		root.add_child(stand_in)
		platforms.append(stand_in)
		lifts.append({start = lift._start, travel = lift.travel})
		lift.queue_free()

	var circle: Node2D = level.get_node("BossArea/MagicCircle")
	var half: String = OS.get_cmdline_user_args()[1] if OS.get_cmdline_user_args().size() > 1 else ""
	var near_circle := func(goal: Node2D) -> bool:
		return goal.get_parent().name == "Pieces" and absf(goal.global_position.x - circle.global_position.x) < 1000
	var middle := goals[0]
	for goal in goals:
		if absf(goal.global_position.x - circle.global_position.x * 0.7) < absf(middle.global_position.x - circle.global_position.x * 0.7):
			middle = goal
	var middle_x := middle.global_position.x
	if half == "to_middle":
		goals = goals.filter(func(goal: Node2D) -> bool: return goal.global_position.x <= middle_x)
	elif half == "from_middle":
		goals = goals.filter(func(goal: Node2D) -> bool: return goal.global_position.x > middle_x and not near_circle.call(goal))
		player.position = middle.global_position - Vector2(17, 42)
	elif half == "from_circle":
		goals = goals.filter(near_circle)
		player.position = circle.global_position + Vector2(-17, -75)

	var starts: Array = [player.position]
	var began := Time.get_ticks_msec()
	var phase := 0
	# Platforms are frozen at one phase per round; riders are carried along to the next one.
	var idle_rounds := 0
	var carried := {}
	for p in PHASES:
		carried[p] = starts.duplicate()
	while reached.size() < goals.size() and Time.get_ticks_msec() - began < TIME_LIMIT_MS and idle_rounds < PHASES:
		var known := seen.size()
		_set_phase(phase)
		for i in 4:  # let the platforms arrive and come to rest, or they fling the player
			await physics_frame
		for spot: Vector2 in carried[phase]:
			_drop(spot, phase)
		carried[phase] = []
		_explore(phase, carried, mini(Time.get_ticks_msec() + 4000, began + TIME_LIMIT_MS))
		phase = (phase + 1) % PHASES
		idle_rounds = idle_rounds + 1 if seen.size() == known else 0

	var missing := []
	for goal in goals:
		if not reached.has(goal):
			missing.append("%s %s" % [goal.name, goal.global_position])
	print("%s %s: reached %d of %d in %.0f s (%d spots) %s" % [level.name, half, reached.size(), goals.size(),
			(Time.get_ticks_msec() - began) / 1000.0, seen.size(), missing])
	return missing.is_empty()


func _platform_offset(index: int, phase: int) -> Vector2:
	return lifts[index].travel * phase / (PHASES - 1)


func _set_phase(phase: int) -> void:
	for i in platforms.size():
		platforms[i].position = lifts[i].start + _platform_offset(i, phase)


func _drop(spot: Vector2, phase: int) -> void:
	player.position = spot
	player.velocity = Vector2.ZERO
	_simulate(0.0, 0.0, 0, 0.0, -1, phase)


func _explore(phase: int, carried: Dictionary, deadline: int) -> void:
	while not queue.is_empty() and reached.size() < goals.size() and Time.get_ticks_msec() < deadline:
		var best := 0
		for i in range(1, queue.size()):
			if queue[i][0] < queue[best][0]:
				best = i
		var spot: Vector2 = queue[best][1]
		queue[best] = queue[-1]
		queue.pop_back()
		for direction: float in [1.0, -1.0]:
			for speed: float in [500.0, 900.0]:
				for hold: int in [6, 14, 24, 60]:
					for after: float in [0.0, -direction]:
						for jump_at: int in [0, 20, -1]:  # from standstill, with a run-up, never
							if jump_at < 0 and (after != 0.0 or speed > 500.0 and hold < 24):
								continue
							player.position = spot
							player.velocity = Vector2.ZERO
							_simulate(speed, direction, hold + maxi(jump_at, 0), after, jump_at, phase)
	# Everything found standing on a platform rides to the other phases; the rest just waits.
	for key: Vector3i in seen.keys():
		if key.z != phase or seen[key][1]:
			continue
		seen[key][1] = true
		var spot: Vector2 = seen[key][0]
		var rider := -1
		for i in platforms.size():
			var gap: Vector2 = spot + Vector2(17, 69) - platforms[i].position
			if absf(gap.x) < 70 and absf(gap.y + 52) < 12:
				rider = i
		for other in PHASES:
			if other != phase and not seen.has(_key(spot, other)):
				carried[other].append(spot if rider < 0 else spot + _platform_offset(rider, other) - _platform_offset(rider, phase) + Vector2(0, -2))


func _key(spot: Vector2, phase: int) -> Vector3i:
	# Far from any lift the phase makes no difference, so explore such spots only once.
	var near_lift := lifts.any(func(lift: Dictionary) -> bool: return absf(lift.start.x - spot.x) < 700)
	return Vector3i(roundi(spot.x / 40.0), roundi(spot.y / 20.0), phase if near_lift else -1)


func _simulate(speed: float, direction: float, hold: int, after: float, jump_at: int, phase: int) -> void:
	var axis := 0.0
	for frame in 130:
		player.velocity.y += player.gravity * STEP
		if frame == jump_at:
			if frame > 0 and not player.is_on_floor():
				return
			player.velocity.y = player.jump_velocity
		axis = Player.ramp(axis, direction if frame < hold else after, player.acceleration * STEP)
		player.velocity.x = axis * speed
		player.move_and_slide()
		if player.position.y > pit_y:
			return
		var body := player.position + Vector2(17, 42)
		for goal in goals:
			if not reached.has(goal) and absf(goal.global_position.x - body.x) < 45 and absf(goal.global_position.y - body.y) < 48:
				reached[goal] = true
		if player.is_on_floor() and (frame > jump_at + 2 if jump_at >= 0 else frame > 2 and frame >= hold and axis == after):
			break
	if not player.is_on_floor():
		return
	var key := _key(player.position, phase)
	if seen.has(key):
		return
	seen[key] = [player.position, false]
	var closest := INF
	for goal in goals:
		if not reached.has(goal):
			closest = minf(closest, goal.global_position.distance_to(player.position))
	queue.append([closest, player.position])
