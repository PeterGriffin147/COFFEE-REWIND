extends Node

const MENU := preload("res://scenes/ui/main_menu.tscn")
const FLAT := preload("res://tests/flat_level_test.gd")
const SLOPE := preload("res://tests/slope_route.gd")
const RETURN := preload("res://tests/full_return.gd")
const ACTIONS := ["move_forward", "move_back", "move_right", "move_left", "jump"]
var shell: Node
var player: Player
var phase: Node
var flat: Node3D
var step := 1
var ticks := 0
var flow_origin := 0
var launch := -1
var driver: Node
var active := true
var deaths := 0
var jumps := 0
var takeoffs := 0
var landings := 0
var foam_landings := 0
var side_landings := 0
var flow_landings := 0
var jump_sounds := 0
var land_sounds := 0
var moving_impacts := 0
var restarts := 0
var capture := OS.get_environment("COFFEE_UI_CAPTURE") == "1"

func button(text: String) -> void:
	for child in shell.stack.get_children():
		if child is Button and child.text == text:
			child.pressed.emit()
			return
	assert(false, text)

var route := FLAT.ROUTE.duplicate()
var outbound := OS.get_environment("OUT_ROUTE")

func _ready() -> void:
	for i in 3:
		if outbound not in ["all",str(i+1)]:
			continue
		var start := route.find(["A2","B3","D1_Foam3"][i])+1
		var end := route.find(["B1","B4","D4_Checkpoint"][i])
		var side := []
		for j in [3,3,4][i]:
			side.append("../OutboundBranches/Side%d_%d" % [i+1,j+1])
		route = route.slice(0,start) + side + route.slice(end)
	shell = MENU.instantiate()
	shell.settings_path = "user://game_loop_test.cfg"
	add_child(shell)
	if capture:
		await screenshot("menu")
		var original := get_window().size
		for layout in [Vector2i(1920,1080), Vector2i(1024,768)]:
			get_window().size = layout
			await get_tree().process_frame
			await get_tree().process_frame
			assert(shell.scroll.size.x <= shell.screen.size.x)
		get_window().size = original
	button("HOW TO PLAY")
	assert(shell.page == "help")
	if capture:
		await screenshot("help")
		if OS.get_environment("COFFEE_UI_ONLY") == "1":
			print("PASS viewport checks")
			get_tree().quit()
			return
	button("BACK")
	button("START GAME")
	phase = shell.phase
	player = phase.player
	flat = shell.world.get_node("FlatLevel")
	var visual: SlimeVisual = player.get_node("VisualRoot/SlimeVisual")
	var jump: AudioStreamPlayer = player.get_node("PlayerSfx/Jump")
	var land: AudioStreamPlayer = player.get_node("PlayerSfx/Land")
	player.jumped.connect(func(_speed: float) -> void:
		var ratio := player.caffeine_meter.get_ratio()
		assert(jump.playing and is_equal_approx(jump.pitch_scale, 0.9 + ratio * 0.3))
		assert(is_equal_approx(jump.volume_db, -10.0 + ratio * 6.0))
		jump_sounds += 1)
	visual.coffee_landed.connect(func(speed: float, low: bool) -> void:
		var pad := player.get_current_coffee_surface()
		var vertical: float = pad.get_flow_velocity().y
		assert(is_equal_approx(speed, vertical - player.before_slide.y))
		assert(land.playing and low == (phase.stage == phase.Stage.RETURN))
		var weight := clampf((speed - 1.0) / 9.0, 0, 1)
		assert(is_equal_approx(land.volume_db, -14.0 + weight * 9.0 - (3.0 if low else 0.0)))
		assert(is_equal_approx(land.pitch_scale, 1.12 - weight * 0.26))
		moving_impacts += int(not is_zero_approx(vertical))
		land_sounds += 1)
	visual.state_changed.connect(func(value: SlimeVisual.State) -> void:
		if value == SlimeVisual.State.JUMP:
			takeoffs += 1
			assert(visual.last_jump_caffeine == player.caffeine_meter.get_caffeine())
		elif value == SlimeVisual.State.LAND:
			landings += 1
			var pad := player.get_current_coffee_surface()
			assert(pad != null and player.is_on_floor())
			assert(is_equal_approx(visual.impact_speed,-player.before_slide.y))
			foam_landings += int(pad is CoffeeFoam)
			side_landings += int(pad.name.begins_with("Side") or (pad.support and pad.support.branch_scale > 0))
			flow_landings += int(pad.has_node("CoffeeMover") and phase.is_outbound()))
	player.jumped.connect(func(_v: float) -> void: jumps += 1)
	player.died.connect(func(_r: String) -> void: deaths += 1)
	player.checkpoint_restarted.connect(func() -> void: restarts += 1)
	phase.stage_changed.connect(_stage)
	var mover: CoffeeMover = shell.world.get_node("SlopeLevel/F_Flow1/CoffeeMover")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	Input.flush_buffered_events()
	await get_tree().process_frame
	assert(shell.page == "pause")
	var paused_time: float = phase.stats.outbound
	var progress := mover.get_progress()
	if capture:
		await screenshot("pause")
	await get_tree().create_timer(0.25).timeout
	assert(phase.stats.outbound == paused_time and mover.get_progress() == progress)
	esc.pressed = false
	Input.parse_input_event(esc)
	button("RESTART CHECKPOINT")
	await player.respawned
	flow_origin = roundi(phase.stats.outbound * 60) + 1

func _physics_process(_delta: float) -> void:
	ticks += 1
	if not active or not player or player.recovering():
		return
	for action in ACTIONS:
		Input.action_release(action)
	if player.death_count > 0 or ticks > 9000:
		print("FAIL flat ",step," ",player.position," ",player.last_death_reason)
		get_tree().quit(1)
		return
	if step == route.size():
		var aim := Vector3(77,player.position.y,0)
		_steer(aim - player.position)
		if player.position.distance_to(aim) < 0.15 and (roundi(phase.stats.outbound * 60) - flow_origin) % 720 == 0:
			active = false
			driver = SLOPE.new()
			driver.external_main = shell.world
			driver.external_run = true
			add_child(driver)
			move_child(driver, 0)
		return
	var source := flat.get_node(route[step - 1]) as CoffeePuddle
	var target := flat.get_node(route[step]) as CoffeePuddle
	var diff := target.global_position - player.position
	if target.name == "D4_Checkpoint" and source.name == "D3_Foam3":
		diff.z += 0.5

	if launch >= 0:
		if ticks > launch + 2 and player.is_on_floor():
			var pad := player.get_current_coffee_surface()
			if pad != target:
				print("MISS flat ",step," ",player.position," ",pad)
				get_tree().quit(1)
				return
			print("FLAT ",step," ",pad.name," ",ticks)
			if pad.name == "C1_Foam5":
				_pause_on_foam(pad)
			step += 1
			launch = -1
			return
		_steer(diff)
		return
	if not player.is_on_floor():
		return
	var base := source.global_position
	var direction := (target.global_position - base).slide(Vector3.UP).normalized()
	var edge := 0.0
	while source.distance_to_edge_global(base + direction * (edge + 0.04)) == 0 and edge < 8:
		edge += 0.04
	var goal := base + direction * maxf(0, edge - 0.38)
	var travel := (goal - player.position).slide(Vector3.UP)
	var required := 95.0
	if source is CoffeeFoam:
		required = minf(required, 25.0 * maxf(0.4, minf(source.dissolve_duration * 0.68, 3.8)))
		goal = source.global_position
		travel = (goal-player.position).slide(Vector3.UP)
		if source.name == "E2_Foam2":
			required = 28.0
		if source.name in ["D3_Foam3","Side3_2"]:
			required = 50.0
		if player.caffeine_meter.get_caffeine() >= required - (3.8 if source.name in ["D1_Foam3", "D3_Foam3", "Side3_2"] else 5.0):
			travel = direction
		else:
			_steer(travel)
			return
	if source is CoffeeFoam and player.caffeine_meter.get_caffeine() < required:
		_steer(travel)
		return
	if player.caffeine_meter.get_caffeine() >= required and (travel.length()<0.20 or source is CoffeeFoam):
		print("TAKEOFF ",step," ",player.position," ",player.caffeine_meter.get_caffeine())
		launch = ticks
		Input.action_press("jump")
		_steer(diff)
	else:
		_steer(travel)

func _steer(diff: Vector3) -> void:
	diff.y = 0
	if diff.length() < maxf(0.05, player.get_active_speed() ** 2 / (30.0 if not player.is_on_floor() else 60.0)):
		return
	var direction := diff.normalized()
	Input.action_press("move_forward" if direction.x > 0 else "move_back", absf(direction.x))
	Input.action_press("move_right" if direction.z > 0 else "move_left", absf(direction.z))

func _stage(stage: int) -> void:
	if stage == phase.Stage.RETURN:
		for pad in phase.branches.destinations:
			assert(pad.support.home == phase.branches.destinations[pad])
			assert(not pad.has_node("CoffeeMover") or not pad.get_node("CoffeeMover").active)
		for item in phase.branches.beans.values():
			assert(not item.visible and not item.monitoring)
		if driver:
			driver.set_physics_process(false)
		var replay := RETURN.new()
		replay.external_main = shell.world
		replay.external_run = true
		add_child(replay)
		move_child(replay, 0)
	elif stage == phase.Stage.COMPLETED:
		_finish()

func _finish() -> void:
	await get_tree().create_timer(1.35).timeout
	assert(shell.page == "results")
	var out_count := 5 if outbound == "all" else int(not outbound.is_empty())
	var back_count := 5 if OS.get_environment("BEAN_ROUTE") == "all" else 0
	var total := out_count + back_count
	var message := "OUTBOUND BEANS: %d/5    RETURN BEANS: %d/5\nTOTAL BEANS: %d/10" % [out_count,back_count,total]
	if total == 10:
		message += "\nALL GOLDEN BEANS COLLECTED!"
	assert(shell.stack.get_node("Results/Beans").text == message)
	assert(phase.stats.beans.size() == total)
	if capture:
		await screenshot("results")
	if OS.get_environment("BEAN_CAPTURE") == "1":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		assert(img.save_png("res://docs/out_results.png") == OK)
	var stats: RefCounted = phase.stats
	var finish_position := player.position
	player.die("completion lock test")
	player.restart_checkpoint()
	player.respawn()
	print("LOCK ",player.position == finish_position," deaths=",stats.deaths," R=",stats.restarts," frozen=",stats.frozen)
	assert(player.position == finish_position and stats.deaths == 0 and stats.restarts == 1 and stats.frozen)
	assert(stats.jumps == jumps and stats.deaths == deaths and stats.restarts == restarts and restarts == 1)
	print("VISUAL jumps=",takeoffs," land=",landings," foam=",foam_landings," branches=",side_landings," flow=",flow_landings)
	assert(takeoffs == jumps and landings == jumps and foam_landings > 0 and flow_landings > 0)
	print("SFX jumps=", jump_sounds, " landings=", land_sounds, " moving_y=", moving_impacts)
	assert(jump_sounds == jumps and land_sounds == landings and moving_impacts > 0)
	assert(total != 10 or side_landings > 0)
	print("RESULT ",stats.outbound," ",stats.returning," jumps=",jumps," deaths=",deaths," restarts=",restarts)
	button("PLAY AGAIN")
	assert(shell.phase.is_outbound() and shell.phase.player.gravity == 18.0)
	var fresh := shell.world.get_node("FlatLevel/D4_Checkpoint") as CoffeePuddle
	assert(is_equal_approx(fresh._liquid.scale.y,fresh.thickness))
	assert(fresh.model_instance.transform.is_equal_approx(fresh.visuals.pose(fresh.name,fresh.model_instance.mesh,fresh.size)))
	assert(shell.phase.platforms.get_child_count() == 0 and not get_tree().paused)
	assert(shell.phase.stats.beans.is_empty() and shell.phase.get_node("Overlay/Beans").text == "GOLDEN BEANS: 0/10")
	assert(shell.phase.stats.jumps == 0 and shell.phase.stats.outbound == 0)
	assert(shell.phase.player.caffeine_meter.get_caffeine() == 0 and shell.phase.player.velocity.is_zero_approx())
	assert(shell.world.get_node("SlopeLevel/F_Flow1/CoffeeMover").active)
	assert(phase.stage_name() == "COMPLETED" and stats.frozen)
	_verify_exit_and_settings()
	await _verify_return_exit()
	await preload("res://tests/sfx_output.gd").verify_silence(get_tree())
	print("PASS complete run and replay")
	get_tree().quit()


func _verify_exit_and_settings() -> void:
	shell.pause_run()
	button("SETTINGS")
	for child in shell.stack.get_children():
		if child is HSlider and child.max_value < 0.01:
			child.value = 0.0042
	var saved := ConfigFile.new()
	assert(saved.load(shell.settings_path) == OK and is_equal_approx(saved.get_value("input", "sensitivity"), 0.0042))
	assert(is_equal_approx(shell.phase.player.camera_pivot.mouse_sensitivity, 0.0042))
	button("BACK")
	button("MAIN MENU")
	assert(shell.page == "confirm")
	button("CANCEL")
	button("MAIN MENU")
	button("MAIN MENU")
	assert(shell.page == "menu" and not shell.world and not get_tree().paused)
	var reloaded := MENU.instantiate()
	reloaded.settings_path = shell.settings_path
	add_child(reloaded)
	assert(is_equal_approx(reloaded.sensitivity, 0.0042))
	reloaded.queue_free()

func screenshot(key: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var result := get_viewport().get_texture().get_image().save_png("res://docs/ui_" + key + ".png")
	assert(result == OK)


func _pause_on_foam(foam: CoffeeFoam) -> void:
	var before := foam.get_remaining_time()
	var time: float = phase.stats.outbound
	shell.pause_run()
	await get_tree().create_timer(0.15).timeout
	assert(before == foam.get_remaining_time() and time == phase.stats.outbound)
	button("RESUME")

func _verify_return_exit() -> void:
	button("START GAME")
	var game: Node = shell.phase
	assert(game.branches.beans.size() == 5)
	for item in game.branches.beans.values():
		assert(item.visible and item.monitoring)
	var first: Area3D = game.branches.get_node("Side1_3/GoldenBean")
	game.player.position = first.global_position + Vector3.UP*0.4
	for frame in 5:
		await get_tree().physics_frame
	assert(first.overlaps_body(game.player) and not game.player.is_on_floor() and game.stats.beans.is_empty())
	for frame in 50:
		await get_tree().physics_frame
	assert(game.stats.beans.has(&"out_bend") and not first.visible)
	game.player.die("outbound reward")
	await game.player.recovery_finished
	game.player.restart_checkpoint()
	await game.player.recovery_finished
	assert(game.stats.beans.size() == 1 and not first.visible and not first.monitoring)
	game.player.clear_motion()
	game.player.position = game.checkpoint.position
	for i in 240:
		await get_tree().physics_frame
		if game.stage_name() == "RETURN":
			break
	assert(game.stage_name() == "RETURN")
	for item in game.branches.beans.values():
		assert(not item.visible and not item.monitoring)
	var hud: Label = game.get_node("Overlay/Beans")
	assert(hud.visible and hud.text == "GOLDEN BEANS: 1/10")
	assert(game.platforms.beans.size() == 5)
	for item in game.platforms.beans.values():
		assert(item.visible and item.monitoring)
	var bean: Area3D = game.platforms.get_node("H_Start/GoldenBean")
	for attempt in 2:
		game.player.clear_motion()
		game.player.position = bean.global_position + Vector3.UP * 0.4
		for frame in 5:
			await get_tree().physics_frame
		if attempt == 0:
			assert(bean.overlaps_body(game.player) and not game.player.is_on_floor() and game.stats.beans.size() == 1)
		for frame in 50:
			await get_tree().physics_frame
		assert(game.player.is_on_coffee() and not bean.visible and not bean.monitoring)
		assert(game.stats.beans.size() == 2 and hud.text == "GOLDEN BEANS: 2/10")
	var pad: CoffeePuddle = game.platforms.get_node("D4_Checkpoint").coffee
	var pose := pad.model_instance.transform
	var ring := pad.get_outline()
	var depth := pad._liquid.scale.y
	shell.pause_run()
	await get_tree().create_timer(0.15).timeout
	button("RESUME")
	assert(pad.model_instance.transform == pose and pad.get_outline() == ring)
	game.player.position = game.platforms.get_node("A0_Spawn").home + Vector3.UP * 3
	for i in 5:
		await get_tree().physics_frame
	assert(game.stage_name() == "RETURN" and not game.player.is_on_floor())
	game.player.die("return menu test")
	await game.player.recovery_finished
	assert(game.stats.deaths == 2 and game.stats.restarts == 1)
	game.player.restart_checkpoint()
	await game.player.recovery_finished
	assert(game.stats.deaths == 2 and game.stats.restarts == 2)
	assert(game.stats.beans.size() == 2 and hud.text == "GOLDEN BEANS: 2/10" and not bean.visible)
	print("PASS bean replay, air, repeat, pause, death and restart")
	assert(pad.model_instance.transform == pose and pad.get_outline() == ring and depth == pad._liquid.scale.y)
	assert(is_equal_approx(depth, pad.visuals.drop_depth * pad.visuals.return_depth_multiplier))
	shell.pause_run()
	button("MAIN MENU")
	button("MAIN MENU")
	assert(shell.page == "menu" and not shell.world and not get_tree().paused)
