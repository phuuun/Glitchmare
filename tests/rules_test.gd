extends SceneTree
## Run one scenario:  godot --headless --fixed-fps 60 -s tests/rules_test.gd -- movement
## Run all of them:   tests/run.sh

const L1 := "res://scenes/level_1.tscn"
const L2 := "res://scenes/level_2.tscn"
const MENU := "res://scenes/main_menu.tscn"

var failures := 0


func _initialize() -> void:
	var scenario := OS.get_cmdline_user_args()[0]
	# A script error aborts the scenario, so only an explicit "true" counts as finished.
	check(await call(scenario) == true, "scenario ran to the end")
	print("%s: %s" % [scenario, "PASS" if failures == 0 else "FAIL"])
	quit(mini(failures, 1))


func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("  failed: ", what)


func near(value: float, wanted: float, slack: float, what: String) -> void:
	check(absf(value - wanted) <= slack, "%s is %.1f, wanted %.1f" % [what, value, wanted])


func frames(count: int) -> void:
	for i in count:
		await physics_frame


func open(path: String) -> Node:
	change_scene_to_file(path)
	await frames(3)
	return current_scene


## Waits until Fade has swapped the scene and brightened up again.
func scene_swap() -> void:
	await frames(3)
	while Fade.busy:
		await physics_frame
	await frames(3)


func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await frames(2)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	await frames(2)


## Confirms on a menu, once it has been open long enough to listen.
func choose() -> void:
	await frames(35)
	await press("confirm")


func movement() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	await frames(60)
	check(player.is_on_floor(), "player lands on the ground")
	var ground := player.position.y

	Input.action_press("move_right")
	await frames(25)
	near(player.velocity.x, 500, 1, "walk speed")
	check(player.sprite.animation == "walk", "walk animation")
	Input.action_press("sprint")
	await frames(5)
	near(player.velocity.x, 900, 1, "run speed")
	check(player.sprite.animation == "run", "run animation")
	Input.action_release("sprint")
	Input.action_release("move_right")
	await frames(25)
	check(player.sprite.animation == "idle", "idle animation")

	var top := ground
	Input.action_press("jump")
	for i in 60:
		await physics_frame
		top = minf(top, player.position.y)
	Input.action_release("jump")
	near(ground - top, 287, 20, "jump height")
	return true


## The drawn feet must stay inside the hitbox whichever way the player looks.
func turning() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	var hitbox: CollisionShape2D = player.get_node("CollisionShape2D")
	for action: String in ["move_right", "move_left", "move_right"]:
		Input.action_press(action)
		await frames(5)
		Input.action_release(action)
		await frames(60)
		var sprite := player.sprite
		check(sprite.animation == "idle", "standing still")
		var picture := sprite.sprite_frames.get_frame_texture("idle", 0).get_image()
		var body := picture.get_used_rect()
		var feet := picture.get_region(Rect2i(0, body.end.y - 5, picture.get_width(), 5)).get_used_rect()
		var side := feet.get_center().x + 0.5 * (feet.size.x % 2) - picture.get_width() / 2.0
		var drawn := sprite.to_global(Vector2(-side if sprite.flip_h else side, 0)).x
		near(drawn, hitbox.global_position.x, 5, "feet after " + action)
	return true


func enemies() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	var bontet: Bontet = level.get_node("Enemies").get_child(0)

	player.global_position = bontet.global_position + Vector2(0, -160)
	var bounced := false
	for i in 40:
		await physics_frame
		bounced = bounced or player.velocity.y < -900
	check(bounced, "stomping bounces the player")
	check(not is_instance_valid(bontet), "stomping removes the bontet")
	check(player.health == 3, "stomping costs no heart")

	player.set_physics_process(false)
	player.velocity.y = -1.0  # not falling, so teleporting away never counts as a stomp
	bontet = level.get_node("Enemies").get_child(1)
	for hit in 3:
		check(player.health == 3 - hit, "one heart per hit (hit %d)" % hit)
		player.global_position = bontet.global_position
		await frames(5)
		player.global_position = Vector2(0, -2000)
		await frames(70)
	check(player.health == 0 and player.is_dead, "three hits kill")
	check(not level.hud.death_screen.visible, "death screen waits two seconds")
	await frames(60)
	check(level.hud.death_screen.visible and paused, "death screen opens")
	await choose()
	await frames(5)
	check(current_scene == level and not paused and player.health == 3, "Yes continues from the checkpoint")
	return true


func high_stomps() -> bool:
	var level: Level = await open(L1)
	level.player.set_physics_process(false)
	for index in 5:
		var bontet: Bontet = level.get_node("Enemies").get_child(0)
		bontet.travel = Vector2.ZERO
		bontet._start = Vector2(0, -6000)
		await frames(3)
		level.player.global_position = bontet.global_position - Vector2(0, 260 + 250 * index)
		level.player.velocity = Vector2.ZERO
		level.player.set_physics_process(true)
		await frames(75)
		check(level.player.health == 3 and not is_instance_valid(bontet), "stomp from height %d" % index)
		level.player.set_physics_process(false)
		level.player.global_position = Vector2(0, -9000)
		await frames(5)
	return true


func lift_jump() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	var lift: Node2D = level.get_node("Platforms").get_child(0)
	for wait: int in [40, 60 * int(lift.travel.length()) / int(lift.speed) + 20]:  # going up, going down
		lift._time = wait / 60.0
		await frames(2)
		player.global_position = lift.global_position + Vector2(-17, -125)
		player.velocity = Vector2.ZERO
		await frames(12)
		check(player.is_on_floor(), "standing on the lift")
		Input.action_press("jump")
		await frames(2)
		near(player.velocity.y, -1500, 140, "lift jump speed")
		Input.action_release("jump")
		await frames(5)
	return true


func clicks_and_music() -> bool:
	for path: String in [L1, L2]:
		var level: Level = await open(path)
		check(level.get_node("Music").stream.loop, "music loops")
		check(level.get_node("Ambience").stream.loop and level.get_node("Ambience").playing, "the ambience plays and loops")
	for case: Array in [[Vector2(960, 685), true], [Vector2(960, 830), false]]:
		check(await _click(load(MENU).instantiate(), case[0]) == case[1], "menu click at %s" % case[0])
	for case: Array in [[Vector2(800, 925), true], [Vector2(925, 925), false], [Vector2(1200, 925), false]]:
		var hud: Hud = load("res://scenes/hud.tscn").instantiate()
		check(await _click(hud.get_node("WinScreen"), case[0]) == case[1], "win screen click at %s" % case[0])
	return true


## Sends a real click to a menu (position as on a 1920x1080 screen) and returns whether it picked the first option.
func _click(screen: ChoiceScreen, position: Vector2) -> bool:
	var scene: Node = screen.owner if screen.owner else screen
	root.add_child(scene)
	screen.open()
	await frames(35)
	if screen.chosen.has_connections():  # the main menu would really quit or start the game
		screen.chosen.disconnect(screen._on_chosen)
	var picked: Array[bool] = []
	screen.chosen.connect(func(first: bool) -> void: picked.append(first))
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = position / Vector2(1920, 1080) * screen.size  # headless windows are square
	screen._input(event)
	check(picked.size() == 1, "one click makes one choice")
	scene.queue_free()
	return picked[0]


func pit() -> bool:
	for path: String in [L1, L2]:
		var level: Level = await open(path)
		var player := level.player
		await frames(60)
		var ground := player.global_position
		level.collect_piece()
		for fall in 3:
			player.global_position = level.get_node("DeathPit").global_position + Vector2(0, -150)
			await frames(20)
			check(player.health == 2 - fall, "fall %d costs one heart" % (fall + 1))
			if fall < 2:
				check(not player.is_dead and player.global_position.distance_to(ground) < 5, "a fall leads back to the last ground")
			await frames(70)
		check(player.is_dead, "the third fall kills in " + path)
		await frames(60)
		check(level.hud.death_screen.visible, "death screen opens")
		await choose()
		await frames(5)
		check(current_scene == level and not paused and not player.is_dead, "Yes continues the same run")
		check(player.health == 3 and level.pieces == 1, "with full hearts and the pieces kept")
		await frames(40)
		check(player.is_on_floor() and player.global_position.distance_to(ground) < 5, "at the checkpoint")
		player.die()
		await frames(130)
		await press("menu_next")
		await choose()
		await scene_swap()
		check(current_scene.scene_file_path == MENU, "No returns to the menu")
	return true


## Every lantern must stand on ground, light up, heal and become the place to come back to.
func lanterns() -> bool:
	for path: String in [L1, L2]:
		var level: Level = await open(path)
		var player := level.player
		level.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED
		for lantern in level.get_node("Decor").get_children():
			if not lantern.name.begins_with("Lantern"):
				continue
			player.global_position = lantern.global_position + Vector2(-17, -70)
			player.velocity = Vector2.ZERO
			player.health = 1
			await frames(40)
			check(lantern.lit and player.health == 3, "%s in %s lights and heals" % [lantern.name, path])
			check(absf(level.checkpoint.x + 17 - lantern.global_position.x) < 5, "%s is the checkpoint" % lantern.name)
			check(player.is_on_floor() and absf(player.global_position.y - level.checkpoint.y) < 12, "%s stands on ground" % lantern.name)
	return true


func jump_grace() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	await frames(60)
	var ground := player.global_position
	# A press shortly before landing still jumps; one long before does not.
	for case: Array in [[30.0, true], [260.0, false]]:
		player.global_position = ground - Vector2(0, case[0])
		player.velocity = Vector2.ZERO
		await frames(2)
		player._since_floor = 1.0  # as after a real jump
		await press("jump")
		var jumped := false
		for i in 40:
			await physics_frame
			jumped = jumped or player.velocity.y < -900
		check(jumped == case[1], "press %d px above the ground" % case[0])
		await frames(50)
	# Walking off the left edge of the level: a slightly late press still jumps, only once.
	for case: Array in [[2, true], [14, false]]:
		player.global_position = Vector2(-1190, ground.y)
		player.velocity = Vector2.ZERO
		await frames(5)
		Input.action_press("move_left")
		while player.is_on_floor():
			await physics_frame
		await frames(case[0])
		var event := InputEventAction.new()
		event.action = "jump"
		event.pressed = true
		Input.parse_input_event(event)
		await frames(3)
		check((player.velocity.y < -900) == case[1], "press %d frames after the edge" % case[0])
		Input.action_release("jump")
		Input.action_release("move_left")
	return true


## The player stays on screen in a long fall and sees at least a second ahead at full speed.
func camera_view() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	var half := Vector2(960, 540)
	await frames(60)
	player.global_position.x = -1100
	Input.action_press("move_right")
	Input.action_press("sprint")
	await frames(70)
	var center := player.camera.get_screen_center_position()
	check((center.x + half.x / player.camera.zoom.x - player.global_position.x - 17) / player.velocity.x > 1.0, "a second of warning")
	Input.action_release("move_right")
	Input.action_release("sprint")
	await frames(40)
	var calm := player.camera.global_position.y
	Input.action_press("look_down")
	await frames(60)
	check(player.camera.global_position.y > calm + 200, "holding S looks down")
	Input.action_release("look_down")
	level.get_node("DeathPit").process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = Vector2(3300, -2600)
	player.velocity = Vector2.ZERO
	player.camera.snap()
	for i in 45:
		await physics_frame
		center = player.camera.get_screen_center_position()
		if center.y + half.y / player.camera.zoom.y - player.global_position.y - 69 < 200:
			check(false, "the ground below stays in view, frame %d" % i)
			break
	return true


func win_screen() -> bool:
	for quit_first: bool in [true, false]:
		var level: Level = await open(L1)
		level._show_screen(level.hud.win_screen)
		await press("menu_previous")
		if not quit_first:
			await press("menu_next")
		await choose()
		await scene_swap()
		check(current_scene.scene_file_path == (MENU if quit_first else L2), "left is Quit, right is Next")
	return true


## Every move makes its own sound, and standing still makes none.
func sounds() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	var heard := []
	level.child_entered_tree.connect(func(node: Node) -> void:
		if node is AudioStreamPlayer:
			heard.append(node.stream.resource_path.get_file().get_basename()))
	await frames(90)
	heard.clear()
	await frames(60)
	check(heard.is_empty(), "silence while standing: %s" % [heard])
	Input.action_press("move_right")
	await frames(60)
	check(heard.count("step") in [2, 3], "walking steps: %s" % [heard])
	heard.clear()
	Input.action_press("sprint")
	await frames(24)
	Input.action_release("sprint")
	Input.action_release("move_right")
	await frames(30)
	heard.clear()
	await press("jump")
	await frames(70)
	check(heard == ["jump", "land"], "a jump: %s" % [heard])
	heard.clear()
	player.take_damage()
	await frames(80)
	player.health = 1
	player.take_damage()
	await frames(5)
	check(heard == ["hurt", "die"], "one hit, then death: %s" % [heard])
	return true


## Ghosts, bosses and platforms move, and a boss has burned away before it is removed.
func animations() -> bool:
	for path: String in [L1, L2]:
		var level: Level = await open(path)
		var boss: AnimatedSprite2D = level.get_node("BossArea/Boss")
		var moving := [boss, level.get_node("Enemies").get_child(0).sprite, level.get_node("Platforms").get_child(0).get_node("Sprite")]
		var before := moving.map(func(sprite: AnimatedSprite2D) -> int: return sprite.frame)
		await frames(40)
		for i in moving.size():
			check(moving[i].is_playing() and moving[i].frame != before[i], "%s moves in %s" % [moving[i].get_path(), path])
		boss.play("die")
		await frames(178)  # boss_area.gd removes the boss after three seconds
		var picture := boss.sprite_frames.get_frame_texture("die", boss.frame).get_image()
		check(picture.is_invisible(), "the boss has burned away in " + path)
	var lift: MovingPlatform = current_scene.get_node("Platforms").get_child(0)
	var player: Player = current_scene.player
	player.global_position = lift.global_position + Vector2(-17, -320)
	player.velocity = Vector2.ZERO
	var deepest := 0.0
	for i in 60:
		await physics_frame
		deepest = maxf(deepest, lift.get_node("Sprite").position.y)
	check(deepest > 3.0, "the platform gives way under a landing")
	return true


## Every action works from a controller, and the hints follow the device in use.
func controller() -> bool:
	var level: Level = await open(L1)
	await frames(60)
	for case: Array in [["jump", JOY_BUTTON_A], ["sprint", JOY_BUTTON_X], ["cast", JOY_BUTTON_Y], ["pause", JOY_BUTTON_START],
			["confirm", JOY_BUTTON_A], ["look_down", JOY_BUTTON_DPAD_DOWN], ["move_left", JOY_BUTTON_DPAD_LEFT]]:
		var event := InputEventJoypadButton.new()
		event.button_index = case[1]
		event.pressed = true
		check(event.is_action_pressed(case[0]), "%s on the controller" % case[0])
	var stick := InputEventJoypadMotion.new()
	stick.axis = JOY_AXIS_LEFT_X
	stick.axis_value = 1.0
	Input.parse_input_event(stick)
	await frames(30)
	near(level.player.velocity.x, 500, 5, "speed with the stick")
	var device := root.get_node("Device")  # autoloads do not exist yet when this script is compiled
	check(device.kind == device.Kind.PAD and device.pick("k", "p", "t") == "p", "the controller is noticed")
	check(not level.get_node("TouchControls").visible, "no touch controls with a controller")
	stick = stick.duplicate()
	stick.axis_value = 0.0
	Input.parse_input_event(stick)
	await frames(2)
	# Pressing A in the instant the death screen opens must not pick anything.
	level._show_screen(level.hud.death_screen)
	await press("confirm")
	check(level.hud.death_screen.visible, "an early press picks nothing")
	await choose()
	check(not level.hud.death_screen.visible, "a later one does")
	return true


func _finger(level: Level, index: int, spot: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = spot
	event.pressed = pressed
	root.get_node("Device")._input(event)
	level.get_node("TouchControls")._input(event)


func _slide(level: Level, index: int, spot: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = spot
	level.get_node("TouchControls")._input(event)


## Two thumbs: walk, run, turn, look down, jump while running, cast and pause.
func touch() -> bool:
	var level: Level = await open(L1)
	var player := level.player
	var controls: CanvasLayer = level.get_node("TouchControls")
	var size := (controls.get_node("Face") as Control).size
	check(not controls.visible, "no touch controls before the first touch")
	await frames(60)
	var thumb := Vector2(300, size.y - 300)
	_finger(level, 0, thumb, true)
	check(controls.visible, "a touch shows the controls")
	_slide(level, 0, thumb + Vector2(70, 0))
	await frames(30)
	near(player.velocity.x, 500, 5, "walking speed")
	_slide(level, 0, thumb + Vector2(140, 0))
	await frames(8)
	near(player.velocity.x, 900, 5, "running speed")
	_finger(level, 1, Vector2(size.x - 200, size.y - 200), true)
	await frames(3)
	check(player.velocity.y < -1000 and player.velocity.x > 800, "jumping while running")
	_finger(level, 1, Vector2(size.x - 200, size.y - 200), false)
	_slide(level, 0, thumb + Vector2(-60, 0))
	await frames(10)
	check(player.velocity.x < 0, "turning around")
	_finger(level, 0, thumb, false)
	await frames(60)
	near(player.velocity.x, 0, 1, "speed after letting go")
	_finger(level, 0, thumb, true)
	_slide(level, 0, thumb + Vector2(0, 120))
	await frames(3)
	check(Input.is_action_pressed("look_down") and not Input.is_action_pressed("move_right"), "pulling down looks down")
	level.hud.set_prompt("Tap here")
	await frames(3)
	var prompt: Control = level.hud.get_node("%PromptBox")
	_finger(level, 2, prompt.get_global_rect().get_center(), true)
	await frames(2)
	check(Input.is_action_pressed("cast") and not Input.is_action_pressed("jump"), "the prompt casts")
	_finger(level, 3, Vector2(size.x - 110, 100), true)
	await frames(3)
	check(paused and not controls.visible, "the pause button pauses")
	check(not ["look_down", "cast", "pause", "jump"].any(func(action: String) -> bool: return Input.is_action_pressed(action)), "pausing lets go of everything")
	return true


func pausing() -> bool:
	var level: Level = await open(L1)
	var menu: CanvasLayer = level.get_node("PauseMenu")
	await press("pause")
	check(paused and menu.visible, "Escape pauses")
	await press("pause")
	check(not paused and not menu.visible, "Escape again resumes")
	level._show_screen(level.hud.win_screen)
	await press("pause")
	check(paused and not menu.visible, "no pause menu on top of the win screen")
	paused = false
	level.hud.win_screen.hide()
	await press("pause")
	menu.get_node("%Menu").pressed.emit()
	await press("pause")
	await scene_swap()
	check(current_scene.scene_file_path == MENU and not paused, "the pause menu leads to the main menu")
	return true


func full_game() -> bool:
	await open(MENU)
	await choose()
	await scene_swap()
	for path: String in [L1, L2]:
		var level := current_scene as Level
		check(level != null and level.scene_file_path == path, "reached " + path)
		await _beat(level)
	check(current_scene.scene_file_path == MENU, "the final win screen returns to the menu")
	return true


func _beat(level: Level) -> void:
	var player := level.player
	var circle: Node2D = level.get_node("BossArea/MagicCircle")
	var prompt: Label = level.hud.get_node("%Prompt")
	level.get_node("Enemies").process_mode = Node.PROCESS_MODE_DISABLED

	player.global_position = circle.global_position + Vector2(0, -60)
	await frames(20)
	check(prompt.text.begins_with("Need All"), "prompt asks for pieces")
	await press("cast")
	check(player.controls_enabled, "no spell without all pieces")

	player.set_physics_process(false)
	for piece in level.get_node("Pieces").get_children():
		player.global_position = piece.global_position
		await frames(4)
	check(level.pieces == 9, "nine pieces collected")
	player.set_physics_process(true)

	player.global_position = circle.global_position + Vector2(0, -60)
	await frames(20)
	Input.action_press("move_right")
	await frames(60)
	Input.action_release("move_right")
	await frames(25)
	var barrier_x: float = level.get_node("BossArea/Barrier").global_position.x
	check(player.global_position.x < barrier_x, "the barrier blocks the way")

	player.global_position = circle.global_position + Vector2(0, -60)
	await frames(20)
	check(prompt.text.begins_with("Press ENTER"), "prompt offers the spell")
	await press("cast")
	check(not player.controls_enabled, "casting freezes the player")
	await frames(240)
	check(player.controls_enabled and not level.has_node("BossArea/Barrier"), "the spell opens the barrier")
	await frames(120)
	check(not level.has_node("BossArea/Boss"), "the boss is gone")

	# reach_test.gd covers getting here; this only checks what the portal does.
	player.global_position = level.get_node("Portal").global_position + Vector2(-120, -60)
	Input.action_press("move_right")
	for i in 60:
		await physics_frame
		if paused:
			break
	Input.action_release("move_right")
	check(level.hud.win_screen.visible, "walking into the portal wins")
	await choose()
	await scene_swap()
